/**
 * 查询自检页（阶段 A1 探针，手册 §11 / DESIGN §5.6，仅调试用）。
 *
 * 输出同时打到 hilog（tag LiteDict）与页面：
 *  - 落盘目录绝对路径（先建一个空库再列目录确认）与落盘文件大小比对；
 *  - sqlite_version / PRAGMA user_version / meta 表内容；
 *  - 落盘耗时 db_provision_ms、打开耗时 db_open_ms；
 *  - Q1–Q5 各 200 次的 p50 / p95（打点 query_ms kind=…）；
 *  - 只读模式下执行 UPDATE 的实际错误码。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { relationalStore } from '@kit.ArkData';
import fs from '@ohos.file.fs';
import BuildProfile from 'BuildProfile';
import { DictDb } from '../store/DictDb';
import { DictDbState, dictStateLabel, BenchStat, MetaRow } from '../model/DictTypes';
import { logInfo, logError } from '../common/Logger';

/** 基准跑多少次 */
const BENCH_N = 200;

/** Q1 精确查询轮换词表（覆盖大小写、连字符、撇号） */
const EXACT_WORDS: string[] = ['paradigm', 'protocol', 'well-known', "don't", 'hello-world',
  'dictionary', 'computer', 'language', 'knowledge', 'development'];
/** Q5 词形回退轮换表 */
const FORM_WORDS: string[] = ['ran', 'children', 'happier', 'better', 'mice', 'went', 'feet', 'geese', 'runs', 'worse'];
/** Q3 中文反查轮换表 */
const GLOSS_TERMS: string[] = ['老师', '瀑布', '手机', '漂亮', '数据'];
/** Q2 前缀联想：最重的一类，2 字符前缀 co */
const SUGGEST_PREFIX = 'co';

/** 计算前缀范围上界：前缀末字符码点 +1 */
function upperBoundOf(prefix: string): string {
  const last = prefix.charCodeAt(prefix.length - 1);
  return prefix.slice(0, prefix.length - 1) + String.fromCharCode(last + 1);
}

/** 对单项查询跑 N 次并统计 p50 / p95 / mean / min / max（毫秒） */
async function runBench(kind: string, sql: string,
  makeArgs: (i: number) => Array<relationalStore.ValueType>): Promise<BenchStat> {
  const times: number[] = [];
  const db = DictDb.getInstance();
  for (let i = 0; i < BENCH_N; i++) {
    const t0 = Date.now();
    const rs = await db.query(sql, makeArgs(i));
    // 逐行读第一列，模拟真实取数
    while (rs.goToNextRow()) {
      rs.getString(0);
    }
    rs.close();
    times.push(Date.now() - t0);
  }
  times.sort((a: number, b: number) => a - b);
  let sum = 0;
  for (const t of times) {
    sum += t;
  }
  const stat: BenchStat = {
    kind: kind,
    count: times.length,
    mean: sum / times.length,
    p50: times[Math.floor(times.length / 2)],
    p95: times[Math.min(times.length - 1, Math.floor(times.length * 0.95))],
    min: times[0],
    max: times[times.length - 1]
  };
  logInfo(`query_ms kind=${stat.kind} n=${stat.count} p50=${stat.p50} p95=${stat.p95} mean=${stat.mean.toFixed(3)} min=${stat.min} max=${stat.max}`);
  return stat;
}

/** 一条基准的展示行 */
function statLine(stat: BenchStat): string {
  return `Q(${stat.kind})  n=${stat.count}  p50=${stat.p50}ms  p95=${stat.p95}ms  mean=${stat.mean.toFixed(2)}ms  min=${stat.min}ms  max=${stat.max}ms`;
}

@Entry
@ComponentV2
struct DevQueryCheck {
  /** 页面输出的全部结果行（同时已写 hilog） */
  @Local lines: string[] = [];
  /** 顶部状态文案 */
  @Local status: string = dictStateLabel(DictDbState.NOT_READY);
  @Local running: boolean = false;
  private ctx?: common.UIAbilityContext;
  private listener?: (state: DictDbState) => void;
  /** 防止重复跑整套自检 */
  private ran: boolean = false;

  aboutToAppear(): void {
    this.ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.listener = (state: DictDbState) => {
      this.status = dictStateLabel(state);
      if (state === DictDbState.READY && !this.ran) {
        this.ran = true;
        this.runSuite();
      }
    };
    DictDb.getInstance().subscribe(this.listener);
    const db = DictDb.getInstance();
    this.status = dictStateLabel(db.getState());
    if (db.getState() === DictDbState.READY && !this.ran) {
      this.ran = true;
      this.runSuite();
    } else if (this.ctx) {
      db.ensureReady(this.ctx);
    }
  }

  aboutToDisappear(): void {
    if (this.listener) {
      DictDb.getInstance().unsubscribe(this.listener);
    }
  }

  /** 输出一行：页面 + hilog 双写 */
  private out(line: string): void {
    logInfo(line);
    this.lines.push(line);
  }

  /** 手动重跑（先清空输出） */
  private rerun(): void {
    if (this.running || !this.ctx) {
      return;
    }
    this.lines = [];
    this.ran = true;
    this.runSuite();
  }

  /**
   * 破坏性操作统一确认框：正文写清后果与目标文件，主按钮「确认执行」执行原逻辑，
   * 次按钮「取消」（defaultFocus 默认焦点在取消上，回车 / 直接点击都不会误触发）。
   */
  private confirmDestructive(message: string, action: () => void): void {
    this.getUIContext().showAlertDialog({
      title: '确认执行破坏性操作？',
      message: message,
      primaryButton: {
        value: '确认执行',
        fontColor: $r('sys.color.warning'),
        action: (): void => action()
      },
      secondaryButton: {
        value: '取消',
        defaultFocus: true,
        action: (): void => {
          logInfo('devtest_confirm_cancel');
        }
      },
      cancel: (): void => {
        logInfo('devtest_confirm_cancel');
      }
    });
  }

  /** 破坏实验①：把库文件截到 1KB（模拟落盘文件被截断，验证自愈路径） */
  private corruptTruncate(): void {
    const db = DictDb.getInstance();
    const path = db.dbFilePath;
    if (path === '') {
      this.out('[E] 库路径未知（词库尚未准备过）');
      return;
    }
    try {
      fs.truncateSync(path, 1024);
      const size = fs.statSync(path).size;
      this.out(`已截断库文件到 ${size} B（原 ${db.provisionedSize} B），请 aa force-stop 后重启验证自愈`);
      logInfo(`devtest_corrupt truncate path=${path} size=${size}`);
    } catch (err) {
      const be = err as BusinessError;
      this.out(`[E] 截断失败：code=${be.code} message=${be.message}`);
      logError(`devtest_corrupt_truncate_failed code=${be.code} message=${be.message}`);
    }
  }

  /** 破坏实验②：覆写文件头前 100 字节（模拟文件头损坏，SQLite 打开后应报非库文件） */
  private corruptHeader(): void {
    const db = DictDb.getInstance();
    const path = db.dbFilePath;
    if (path === '') {
      this.out('[E] 库路径未知（词库尚未准备过）');
      return;
    }
    try {
      const file = fs.openSync(path, fs.OpenMode.READ_WRITE);
      try {
        const buf = new ArrayBuffer(100);
        const u8 = new Uint8Array(buf);
        u8.fill(0xff);
        fs.writeSync(file.fd, buf, { offset: 0, length: 100 });
      } finally {
        fs.closeSync(file);
      }
      this.out('已覆写库文件前 100 字节（0xFF），请 aa force-stop 后重启验证自愈');
      logInfo(`devtest_corrupt header path=${path} wrote=100`);
    } catch (err) {
      const be = err as BusinessError;
      this.out(`[E] 覆写失败：code=${be.code} message=${be.message}`);
      logError(`devtest_corrupt_header_failed code=${be.code} message=${be.message}`);
    }
  }

  /** 整套自检：目录 → 落盘 → 版本 → 基准 → 只读写入 */
  private async runSuite(): Promise<void> {
    if (this.running) {
      return;
    }
    this.running = true;
    try {
      const db = DictDb.getInstance();
      if (this.ctx) {
        await db.ensureReady(this.ctx);
      }
      if (db.getState() !== DictDbState.READY) {
        this.out(`[E] 词库未就绪：${dictStateLabel(db.getState())} lastError=${db.lastError}`);
        logError(`devcheck abort state=${db.getState()} lastError=${db.lastError}`);
        return;
      }

      this.out('=== A1-1 落盘目录探测（先建空库再列目录） ===');
      await this.probeDbDir();

      this.out('=== A1-2 落盘与打开 ===');
      this.out(`落盘目录：${db.dbDir}`);
      this.out(`库文件路径：${db.dbFilePath}`);
      this.out(`本轮落盘方式：${db.provisionMode}（copy=首次拷贝 / reuse=目标已存在直接用）`);
      this.out(`落盘耗时：${db.provisionMs} ms（打点 db_provision_ms）`);
      this.out(`打开耗时：${db.openMs} ms（打点 db_open_ms，isReadOnly=true）`);
      this.out(`落盘文件大小：${db.provisionedSize} B，rawfile length=${db.rawFileLength} B，一致=${db.provisionedSize === db.rawFileLength}`);
      this.out(`上次错误：${db.lastError === '' ? '（无）' : db.lastError}`);

      this.out('=== A1-3 sqlite 版本与 schema 版本 ===');
      await this.probeVersions();

      this.out('=== A1-4 查询基准（各 200 次） ===');
      await this.runBenchmarks();

      this.out('=== A1-5 只读模式写入测试 ===');
      await this.probeReadOnlyWrite();

      this.out('=== 自检结束 ===');
    } catch (err) {
      const be = err as BusinessError;
      this.out(`[E] 自检异常：code=${be.code} message=${be.message}`);
      logError(`devcheck_exception code=${be.code} message=${be.message}`);
    } finally {
      this.running = false;
    }
  }

  /** 建一个空库 → 列 rdb 目录 → 删掉空库，确认 getRdbStore 的实际落盘目录与文件名 */
  private async probeDbDir(): Promise<void> {
    if (!this.ctx) {
      return;
    }
    const cfg: relationalStore.StoreConfig = {
      name: 'probe_empty.db',
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const empty = await relationalStore.getRdbStore(this.ctx, cfg);
    await empty.close();
    const rdbDir = this.ctx.databaseDir + '/rdb';
    const names = fs.listFileSync(rdbDir);
    this.out(`databaseDir=${this.ctx.databaseDir}`);
    for (const n of names) {
      const st = fs.statSync(rdbDir + '/' + n);
      this.out(`  ${rdbDir}/${n}  ${st.size} B`);
    }
    await relationalStore.deleteRdbStore(this.ctx, cfg);
    this.out('（空库已删除）');
  }

  /** sqlite_version / PRAGMA user_version / meta 表 */
  private async probeVersions(): Promise<void> {
    const db = DictDb.getInstance();
    const rs1 = await db.query('SELECT sqlite_version() AS v');
    if (rs1.goToFirstRow()) {
      this.out(`SELECT sqlite_version() → ${rs1.getString(0)}`);
    }
    rs1.close();
    this.out(`PRAGMA user_version → ${db.userVersion}`);
    this.out(`meta 表（${db.metaRows.length} 行）：`);
    for (const row of db.metaRows) {
      this.out(`  ${row.key} = ${row.value}`);
    }
  }

  /** 手册 §8 的 Q1–Q5，各 200 次 */
  private async runBenchmarks(): Promise<void> {
    // Q1 精确（主键 NOCASE）
    const q1 = 'SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank ' +
      'FROM dict WHERE word = ?1 LIMIT 1';
    const s1 = await runBench('exact', q1, (i: number) => [EXACT_WORDS[i % EXACT_WORDS.length]]);
    this.out(statLine(s1));

    // Q2 前缀 + 常见度（2 字符前缀 co，最重的一类）
    const q2 = 'SELECT word, phonetic, translation, rank FROM dict ' +
      'WHERE word >= ?1 AND word < ?2 ORDER BY rank LIMIT 12';
    const s2 = await runBench('suggest', q2, () => [SUGGEST_PREFIX, upperBoundOf(SUGGEST_PREFIX)]);
    this.out(statLine(s2));

    // Q3 中文反查精确（词频优先）
    const q3 = 'SELECT word FROM gloss WHERE term = ?1 ' +
      'ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc LIMIT 12';
    const s3 = await runBench('gloss', q3, (i: number) => [GLOSS_TERMS[i % GLOSS_TERMS.length]]);
    this.out(statLine(s3));

    // Q4 中文前缀
    const q4 = 'SELECT term FROM gloss WHERE term >= ?1 AND term < ?2 ' +
      'ORDER BY length(term), term LIMIT 8';
    const s4 = await runBench('glossPrefix', q4, (i: number) => {
      const t = GLOSS_TERMS[i % GLOSS_TERMS.length];
      return [t, upperBoundOf(t)];
    });
    this.out(statLine(s4));

    // Q5 词形回退
    const q5 = 'SELECT lemma, kind FROM forms WHERE form = ?1 LIMIT 1';
    const s5 = await runBench('forms', q5, (i: number) => [FORM_WORDS[i % FORM_WORDS.length]]);
    this.out(statLine(s5));
  }

  /** 只读模式下执行一条 UPDATE，记录实际错误码（文档称报 801） */
  private async probeReadOnlyWrite(): Promise<void> {
    const db = DictDb.getInstance();
    const store = db.getStore();
    if (!store) {
      this.out('[E] store 不存在');
      return;
    }
    const vb: relationalStore.ValuesBucket = { 'value': 'A1-write-probe' };
    const pred = new relationalStore.RdbPredicates('meta');
    pred.equalTo('key', 'schema_version');
    try {
      const affected = await store.update(vb, pred);
      this.out(`只读写入异常：UPDATE 成功（affectedRows=${affected}），isReadOnly 未按文档生效！`);
      logError(`readonly_write_unexpected affected=${affected}`);
    } catch (err) {
      const be = err as BusinessError;
      this.out(`只读写入被拒绝：实际错误码 code=${be.code}，message=${be.message}`);
      logInfo(`readonly_write_rejected code=${be.code} message=${be.message}`);
    }
  }

  build() {
    Column() {
      Text('查询自检（阶段 A 探针）')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 16 })
      Text(`词库状态：${this.status}`)
        .fontSize(14)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 4 })
      Row({ space: 12 }) {
        Button(this.running ? '运行中…' : '重新运行')
          .height(48)
          .constraintSize({ minWidth: 120 })
          .enabled(!this.running)
          .onClick(() => this.rerun())
      }
      .margin({ top: 12 })

      // 仅 debug 构建可见：库文件破坏实验按钮（验证 DictDb 自愈路径，VALIDATION A1 补测用）。
      // 点击先弹确认框（写明后果与目标文件），确认后才执行原逻辑。
      if (BuildProfile.DEBUG) {
        Row({ space: 12 }) {
          Button('模拟库文件被截断（截到 1KB）')
            .height(48)
            .fontSize(13)
            .onClick(() => {
              const path = DictDb.getInstance().dbFilePath;
              this.confirmDestructive(
                `将把词库文件截断到 1KB：${path === '' ? '（路径未知，词库尚未准备过）' : path}。`
                + `文件会被破坏，本进程查询立即失效；aa force-stop 后重启会自动重拷词库恢复（自愈路径）。`,
                (): void => this.corruptTruncate());
            })
          Button('模拟文件头损坏（覆写前 100 字节）')
            .height(48)
            .fontSize(13)
            .onClick(() => {
              const path = DictDb.getInstance().dbFilePath;
              this.confirmDestructive(
                `将覆写词库文件前 100 字节（0xFF）：${path === '' ? '（路径未知，词库尚未准备过）' : path}。`
                + `文件头损坏后 SQLite 打开不报错，靠版本校验发现并自愈重拷（自愈路径）。`,
                (): void => this.corruptHeader());
            })
        }
        .margin({ top: 8 })
      }

      Scroll() {
        Column() {
          if (this.lines.length === 0) {
            Text(this.running ? '正在运行…' : '等待词库就绪后自动运行')
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
          } else {
            // 结果允许选择复制（DESIGN §5.6）
            Text(this.lines.join('\n'))
              .fontSize(14)
              .lineHeight(20)
              .fontColor($r('sys.color.font_primary'))
              .copyOption(CopyOptions.InApp)
              .width('100%')
              .textAlign(TextAlign.Start)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 16, right: 16, top: 16, bottom: 32 })
      }
      .layoutWeight(1)
      .align(Alignment.TopStart)
      .scrollBar(BarState.On)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor($r('sys.color.background_primary'))
  }
}
