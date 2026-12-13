/**
 * DictDb：预置词库的落盘 + 打开 + 版本校验 + 失败自愈，全工程唯一持有 RdbStore 的模块（手册 §6.5 / §7.1）。
 *
 * 落盘流程（首次启动或版本不一致时）：
 *   rawfile/ecdict.db --getRawFdSync--> 按 offset/length 在 TaskPool 线程循环读（4MB 缓冲）
 *   --> 写 ecdict.db.<pid>.tmp --> 校验长度 == RawFileDescriptor.length --> 原子 rename --> getRdbStore 只读打开。
 *
 * 统一准备路径 prepareOnce：落盘/复用 → 长度校验 → 只读打开 → 读 user_version 与 meta.schema_version（不一致即抛）。
 * 外层至多一次自愈：db_prepare_failed → 关句柄 → deleteRdbStore + 清掉目标文件与自己的 .tmp → 重跑 prepareOnce；
 * 自愈仍失败才置 FAILED，不存在无限重试。原 checkSchema 的嵌套重试已并入这条统一路径。
 *
 * 进程模型：临时名带 pid；rename 前目标已存在则丢弃自己的临时文件；启动时清理残留 .tmp（见 cleanupTmpFiles 的 60 秒年龄保护）；
 * 两侧都只读打开，多进程并发读安全。
 */
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { taskpool, process } from '@kit.ArkTS';
import fs from '@ohos.file.fs';
import { DictDbState, MetaRow, ProvisionMode } from '../model/DictTypes';
import { formatError, logInfo, logError } from '../common/Logger';

/** 库文件名（落盘后与 StoreConfig.name 一致） */
const DB_NAME = 'ecdict.db';
/** rawfile 内的库文件路径 */
const RAW_NAME = 'ecdict.db';
/** 预置库版本（与 meta.schema_version、PRAGMA user_version 三方一致才可用） */
const SCHEMA_VERSION = 1;
/** 残留临时文件清理的年龄阈值（ms）：避免误删另一进程正在写入的 tmp */
const STALE_TMP_MIN_AGE_MS = 60 * 1000;

/**
 * TaskPool 线程执行：把 HAP 内 rawfile 按 [offset, offset+length) 循环读出，写到临时文件。
 * 注意 fd 指向整个 HAP，必须按 offset/length 读，不能整文件拷贝。
 *
 * @returns 实际拷贝的字节数（调用方校验 == length）
 */
@Concurrent
function copyRawFileToTmp(fd: number, offset: number, length: number, tmpPath: string): number {
  // @Concurrent 内不能引用模块级常量，缓冲大小在函数内声明（4MB）
  const BUF = 4 * 1024 * 1024;
  const file = fs.openSync(tmpPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
  const buf = new ArrayBuffer(BUF);
  let copied = 0;
  try {
    while (copied < length) {
      const remain = length - copied;
      const toRead = remain < BUF ? remain : BUF;
      // offset 是 HAP 内的绝对位置；length 是本次要读的字节数
      const n = fs.readSync(fd, buf, { offset: offset + copied, length: toRead });
      if (n <= 0) {
        break;
      }
      // 顺序写当前 filePointer，只写本次读到的 n 字节
      fs.writeSync(file.fd, buf, { length: n });
      copied += n;
    }
  } finally {
    fs.closeSync(file);
  }
  return copied;
}

/**
 * 词库单例：状态机 + 最小只读查询入口。
 * getRdbStore 不支持多线程并发调用，所有请求经本单例串行使用同一个 RdbStore。
 */
export class DictDb {
  private static instance?: DictDb;

  static getInstance(): DictDb {
    if (!DictDb.instance) {
      DictDb.instance = new DictDb();
    }
    return DictDb.instance;
  }

  private state: DictDbState = DictDbState.NOT_READY;
  private store?: relationalStore.RdbStore;
  private inFlight?: Promise<void>;
  private listeners: Array<(state: DictDbState) => void> = [];

  // —— 探针观测数据（自检页直接读取） ——
  /** 落盘目录绝对路径（context.databaseDir/rdb） */
  dbDir: string = '';
  /** 库文件绝对路径 */
  dbFilePath: string = '';
  /** rawfile 声明的字节数 */
  rawFileLength: number = -1;
  /** 落盘后实际文件字节数 */
  provisionedSize: number = -1;
  /** 落盘耗时（含读 fd 元数据、TaskPool 拷贝、rename） */
  provisionMs: number = -1;
  /** getRdbStore 耗时 */
  openMs: number = -1;
  /** 本轮落盘方式：copy（首次拷贝）/ reuse（目标已存在直接用） */
  provisionMode: ProvisionMode = '';
  /** PRAGMA user_version 实测值 */
  userVersion: number = -1;
  /** meta 表内容（版本校验用，自检页展示） */
  metaRows: MetaRow[] = [];
  /** 最后一次失败的描述 */
  lastError: string = '';

  private constructor() {
  }

  getState(): DictDbState {
    return this.state;
  }

  /** 页面订阅状态变化（幂等注册，回调在状态切换时同步触发） */
  subscribe(listener: (state: DictDbState) => void): void {
    if (!this.listeners.includes(listener)) {
      this.listeners.push(listener);
    }
  }

  unsubscribe(listener: (state: DictDbState) => void): void {
    const i = this.listeners.indexOf(listener);
    if (i >= 0) {
      this.listeners.splice(i, 1);
    }
  }

  /** 就绪后返回 RdbStore；未就绪返回 undefined，调用方先等 ensureReady */
  getStore(): relationalStore.RdbStore | undefined {
    return this.store;
  }

  /**
   * 最小只读查询入口（供 DictRepository 与自检页使用）。
   * 结果集由调用方负责 close。
   */
  async query(sql: string, bindArgs?: Array<relationalStore.ValueType>): Promise<relationalStore.ResultSet> {
    if (this.state !== DictDbState.READY || !this.store) {
      throw new Error(`DictDb 未就绪，无法查询：state=${this.state}`);
    }
    return this.store.querySql(sql, bindArgs);
  }

  /**
   * 确保词库就绪（幂等；并发调用共享同一个 in-flight Promise）。
   * 必须在异步上下文调用（如 aboutToAppear 里 fire-and-forget），不要在生命周期回调里同步等它。
   */
  ensureReady(context: common.Context): Promise<void> {
    if (this.state === DictDbState.READY) {
      return Promise.resolve();
    }
    if (this.inFlight) {
      return this.inFlight;
    }
    this.inFlight = this.prepare(context).finally(() => {
      this.inFlight = undefined;
    });
    return this.inFlight;
  }

  private setState(state: DictDbState): void {
    this.state = state;
    for (const l of this.listeners) {
      l(state);
    }
  }

  /**
   * 完整准备流程：目录确认 → 清残 .tmp → prepareOnce →（失败时）至多一次自愈 → 重跑 prepareOnce。
   * 自愈失败不再重试，直接 FAILED（下次冷启动会重新走一遍同样的流程）。
   */
  private async prepare(context: common.Context): Promise<void> {
    this.setState(DictDbState.PREPARING);
    this.lastError = '';
    const dir = context.databaseDir + '/rdb';
    try {
      this.ensureDir(dir);
      this.cleanupTmpFiles(dir);
      await this.prepareOnce(context, dir);
      this.setState(DictDbState.READY);
      logInfo(`db_ready user_version=${this.userVersion} meta_rows=${this.metaRows.length}`);
    } catch (firstErr) {
      const reason = formatError(firstErr);
      this.lastError = reason;
      logError(`db_prepare_failed ${reason}`);
      // Linux 语义下（见 teardown 注释）此时清文件对另一进程的已打开句柄是安全的。
      logInfo(`db_selfheal_begin reason=${reason}`);
      try {
        await this.teardown(context);
        await this.prepareOnce(context, dir);
        this.setState(DictDbState.READY);
        logInfo(`db_selfheal_ok`);
        logInfo(`db_ready user_version=${this.userVersion} meta_rows=${this.metaRows.length}`);
      } catch (secondErr) {
        const reason2 = formatError(secondErr);
        this.lastError = reason2;
        // 自愈后仍失败：关掉可能已打开的只读句柄，避免停在 FAILED 时句柄泄漏
        const stale = this.store;
        this.store = undefined;
        if (stale) {
          try {
            await stale.close();
          } catch (e) {
            logError(`db_stale_close_failed ${formatError(e)}`);
          }
        }
        this.setState(DictDbState.FAILED);
        logError(`db_prepare_failed stage=selfheal（自愈后仍失败，停止重试） ${reason2}`);
      }
    }
  }

  /** 创建落盘目录（databaseDir/rdb） */
  private ensureDir(dir: string): void {
    if (!fs.accessSync(dir)) {
      fs.mkdirSync(dir, true);
    }
    this.dbDir = dir;
    this.dbFilePath = dir + '/' + DB_NAME;
  }

  /**
   * 单次准备：落盘/复用 → 校验长度 → 只读打开 → 读 user_version 与 meta.schema_version（不一致则抛出）。
   * 长度校验对 copy 与 reuse 两条路都执行：磁盘上的旧文件即使存在，长度也可能与当前包的 rawfile 不符
   * （真实场景：旧版本装过的库文件与新包 schema_version 相同但内容长度不同）。
   */
  private async prepareOnce(context: common.Context, dir: string): Promise<void> {
    // 1. 落盘（目标已存在则直接复用）+ 计时
    const t0 = Date.now();
    await this.provision(context, dir);
    this.provisionMs = Date.now() - t0;

    // 2. 校验落盘文件长度与 rawfile 声明一致（copy / reuse 都查）
    const st = fs.statSync(this.dbFilePath);
    this.provisionedSize = st.size;
    if (this.provisionedSize !== this.rawFileLength) {
      throw new Error(`落盘文件长度不一致：file=${this.provisionedSize} raw=${this.rawFileLength}`);
    }
    logInfo(`db_provision_ms=${this.provisionMs} mode=${this.provisionMode} size=${this.provisionedSize} path=${this.dbFilePath}`);

    // 3. 只读打开 + 计时
    const t1 = Date.now();
    this.store = await this.openStore(context);
    this.openMs = Date.now() - t1;
    logInfo(`db_open_ms=${this.openMs} isReadOnly=true`);

    // 4. 版本校验：PRAGMA user_version 与 meta.schema_version 都必须等于 SCHEMA_VERSION，不一致抛出交外层自愈
    this.userVersion = await this.readUserVersion();
    this.metaRows = await this.readMetaTable();
    const schemaVersionStr = this.metaRows.find(r => r.key === 'schema_version')?.value ?? '';
    const schemaVersion = parseInt(schemaVersionStr, 10);
    if (this.userVersion !== SCHEMA_VERSION || schemaVersion !== SCHEMA_VERSION) {
      throw new Error(`版本不一致：user_version=${this.userVersion} meta.schema_version=${schemaVersionStr}`);
    }
  }

  /**
   * 落盘：目标已存在 → 直接用（reuse）；否则 getRawFdSync → TaskPool 拷贝 → 原子 rename。
   */
  private async provision(context: common.Context, dir: string): Promise<void> {
    // rawFd 只是元数据（fd/offset/length），主线程同步取开销可忽略；取完统一在末尾关闭
    const rawFd = context.resourceManager.getRawFdSync(RAW_NAME);
    this.rawFileLength = rawFd.length;

    if (fs.accessSync(this.dbFilePath)) {
      this.provisionMode = 'reuse';
      context.resourceManager.closeRawFdSync(RAW_NAME);
      return;
    }

    this.provisionMode = 'copy';
    const tmpPath = `${dir}/${DB_NAME}.${process.pid}.tmp`;
    try {
      const copied = await taskpool.execute(copyRawFileToTmp, rawFd.fd, rawFd.offset, rawFd.length, tmpPath) as number;
      if (copied !== rawFd.length) {
        throw new Error(`拷贝不完整：copied=${copied} expect=${rawFd.length}`);
      }
      // rename 前复查目标（另一进程可能刚好先落完）：已存在则丢自己的临时文件
      if (fs.accessSync(this.dbFilePath)) {
        this.provisionMode = 'reuse';
        fs.unlinkSync(tmpPath);
      } else {
        fs.renameSync(tmpPath, this.dbFilePath);
      }
    } finally {
      context.resourceManager.closeRawFdSync(RAW_NAME);
    }
  }

  /** 只读打开；StoreConfig 不设任何权限相关项 */
  private openStore(context: common.Context): Promise<relationalStore.RdbStore> {
    const config: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1,
      isReadOnly: true
    };
    return relationalStore.getRdbStore(context, config);
  }

  /**
   * 自愈前置清理：关闭本进程只读句柄 → deleteRdbStore → 兜底删目标文件与自己的 .tmp。
   *
   * 并发安全性假设（Linux 语义）：
   * - rename / unlink 只改目录项，不动 inode：另一进程此前已打开的只读句柄继续指向旧 inode，
   *   能把旧库完整读完，不会读到半截文件或被我们"删掉"的内容——对已打开句柄而言文件内容仍然存在，
   *   直到它自己 close（fd 才是真正持有 inode 的东西）。
   * - 因此本进程自愈（删库重拷）对"另一进程已打开旧库在查询"是安全的：它继续读旧数据（同一安装包内
   *   两进程拷出的字节完全一致，不存在应用层可见的不一致）；还没打开的进程下一次 prepareOnce
   *   会走自己的 copy/reuse，拿到新文件。
   * - SQLite 的 -wal / -shm 旁文件名是 ecdict.db-wal / ecdict.db-shm（连字符），
   *   不匹配 cleanupTmpFiles 的 ecdict.db.*.tmp 模式，不会被误删；A1 实测只读打开也不产生常驻旁文件。
   */
  private async teardown(context: common.Context): Promise<void> {
    // 1. 关闭本进程可能持有的只读句柄（关闭失败不阻塞清理，deleteRdbStore / unlink 在 Linux 下仍可进行）
    const store = this.store;
    this.store = undefined;
    if (store) {
      try {
        await store.close();
      } catch (e) {
        logError(`db_teardown_close_failed ${formatError(e)}`);
      }
    }
    // 2. 走框架删除（连带清掉 -wal/-shm 等框架管理的旁文件）
    const config: relationalStore.StoreConfig = {
      name: DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1,
      isReadOnly: true
    };
    await relationalStore.deleteRdbStore(context, config);
    // 3. 兜底：deleteRdbStore 后目标文件应已消失；仍在则直接 unlink，避免下一轮 reuse 到坏文件
    try {
      if (fs.accessSync(this.dbFilePath)) {
        fs.unlinkSync(this.dbFilePath);
        logInfo(`db_selfheal unlink target=${this.dbFilePath}`);
      }
    } catch (e) {
      logError(`db_selfheal_unlink_target_failed ${formatError(e)}`);
    }
    // 4. 清掉自己的临时文件（按 pid 命名，只可能属于本进程）
    try {
      const tmp = `${this.dbDir}/${DB_NAME}.${process.pid}.tmp`;
      if (fs.accessSync(tmp)) {
        fs.unlinkSync(tmp);
        logInfo(`db_selfheal unlink tmp=${tmp}`);
      }
    } catch (e) {
      logError(`db_selfheal_unlink_tmp_failed ${formatError(e)}`);
    }
  }

  /** 读 PRAGMA user_version（querySql 不支持 PRAGMA 时回退 pragma_user_version 表函数） */
  private async readUserVersion(): Promise<number> {
    const store = this.store;
    if (!store) {
      throw new Error('store 未打开');
    }
    try {
      const rs = await store.querySql('PRAGMA user_version');
      try {
        let v = -1;
        if (rs.goToFirstRow()) {
          v = rs.getLong(0);
        }
        return v;
      } finally {
        rs.close();
      }
    } catch (_pragmaErr) {
      const rs = await store.querySql('SELECT user_version FROM pragma_user_version');
      try {
        let v = -1;
        if (rs.goToFirstRow()) {
          v = rs.getLong(0);
        }
        return v;
      } finally {
        rs.close();
      }
    }
  }

  /** 读 meta 表（按 key 排序，展示稳定）。内部调用不走 query() 的 READY 守卫 */
  private async readMetaTable(): Promise<MetaRow[]> {
    const store = this.store;
    if (!store) {
      throw new Error('store 未打开');
    }
    const rs = await store.querySql('SELECT key, value FROM meta ORDER BY key');
    const rows: MetaRow[] = [];
    try {
      while (rs.goToNextRow()) {
        const row: MetaRow = { key: rs.getString(0), value: rs.getString(1) };
        rows.push(row);
      }
    } finally {
      rs.close();
    }
    return rows;
  }

  /**
   * 清理落盘目录里残留的 ecdict.db.<pid>.tmp（崩溃 / 并发竞争遗留）。
   * 只删最后修改时间距今 ≥ 60 秒的：主进程与分享扩展进程可能同时首启、各写各的 tmp，
   * 对方正在增长的 tmp（mtime 太新）不能碰。d.ts：fs.Stat.mtime 单位为秒。
   */
  private cleanupTmpFiles(dir: string): void {
    try {
      const names = fs.listFileSync(dir);
      const prefix = DB_NAME + '.';
      for (const n of names) {
        if (!(n.startsWith(prefix) && n.endsWith('.tmp'))) {
          continue;
        }
        try {
          const st = fs.statSync(dir + '/' + n);
          const ageMs = Date.now() - st.mtime * 1000;
          if (ageMs >= STALE_TMP_MIN_AGE_MS) {
            fs.unlinkSync(dir + '/' + n);
            logInfo(`cleanup_tmp ${n} age_s=${Math.floor(ageMs / 1000)}`);
          } else {
            logInfo(`cleanup_tmp skip ${n} age_s=${Math.floor(ageMs / 1000)}（可能正被另一进程写入，保留）`);
          }
        } catch (e) {
          logError(`cleanup_tmp_item_failed name=${n} ${formatError(e)}`);
        }
      }
    } catch (e) {
      logError(`cleanup_tmp_list_failed dir=${dir} ${formatError(e)}`);
    }
  }
}
