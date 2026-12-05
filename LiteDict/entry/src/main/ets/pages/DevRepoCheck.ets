/**
 * 查询层自检页（阶段 C，手册 §11；仅 debug 构建可达，入口由 debug 菜单挂出）。
 *
 * 四个动作，结果同时写页面与 hilog（tag LiteDict）：
 *  ① 黄金集：S03–S08 断言，逐条打 `repo_gold PASS|FAIL <说明>`；
 *  ② 延迟基准：lookup/suggest/gloss/prefix/home/resolveShort/resolveLong 打
 *     `query_ms kind=<…> n=<次数> p50=<ms> p95=<ms> max=<ms>`；
 *  ③ 输出对照数据：遍历 common/DevCases 的 DUMP_CASES（223 条），结果转对照形状后
 *     按 JSON → UTF-8 → base64 → 1800 字符分块的协议打 `repo_dump_begin|chunk|end`。
 *     hilog 是环形缓冲，223 条一次输出会挤掉早期行，因此**每次点按钮输出一批**
 *     （每批 DUMP_BATCH_SIZE 条，共 DUMP_BATCH_TOTAL 批；外部流程：hilog -r 清空 →
 *     点按钮 → hilog -x 导出，最后拼接跑 tools/compare_dump.py 逐字段比对）；
 *  ④ 页面顶部一行说明日志采集命令；
 *  ⑤ 清除词库落盘数据（仅 debug 构建，带确认框）：删除 ecdict.db 模拟首次启动，
 *     aa force-stop 后重启验证 mode=copy 重拷（S02 用）。
 *
 * 对照输出的对象形状与 tools/oracle_query.py 的 lookup_dump / view_dump / home / resolve /
 * hit 函数一一对应：字段名、类型、数组顺序一致，空值一律 null（undefined 会被 JSON.stringify 丢键）。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import fs from '@ohos.file.fs';
import BuildProfile from 'BuildProfile';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, dictStateLabel } from '../model/DictTypes';
import { DUMP_CASES, DumpCase } from '../common/DevCases';
import { lookupDumpJson, viewDumpJson, homeDumpJson, resolveDumpJson } from '../common/DumpShape';
import { logInfo, logError } from '../common/Logger';

/** 基准次数（lookup / suggest / gloss / prefix / home 各 200，resolve 短句与长文本各 50） */
const BENCH_N = 200;
const RESOLVE_N = 50;
/** 对照输出分块大小（base64 字符数，协议与 tools/compare_dump.py 对齐） */
const DUMP_CHUNK = 1800;
/** 每条用例之间的排空间隔（给 hilog 缓冲留时间） */
const DUMP_GAP_MS = 30;
/**
 * 对照数据分批大小：hilog 是环形缓冲且容量有限，223 条一次输出会挤掉早期行，
 * 每次点按钮输出一批（hilog -r 清空 → 点按钮 → hilog -x 导出，见 tools/README）。
 */
const DUMP_BATCH_SIZE = 15;
/** 总批数（223 条 → 15 批） */
const DUMP_BATCH_TOTAL = Math.ceil(223 / DUMP_BATCH_SIZE);

/** lookup ×200 轮换词表（覆盖命中 / 变化形 / 未收录） */
const BENCH_LOOKUPS: string[] = ['paradigm', 'Protocol', 'well-known', "don't", 'hello-world',
  'ran', 'children', 'happier', 'actioned', 'zzzzqqqq'];
/** suggest ×200 轮换：2 字符前缀（最重的一类） */
const BENCH_SUGGESTS: string[] = ['co', 'pa', 'pr', 're', 'in'];
/** gloss / prefix ×200 轮换 */
const BENCH_GLOSS: string[] = ['老师', '漂亮', '数据', '手机', '瀑布'];
const BENCH_PREFIX: string[] = ['数据', '学', '电', '水', '跑'];
/** searchHome ×200 轮换（英文含精确命中 + 中文候选 + 中文前缀） */
const BENCH_HOMES: string[] = ['par', 'pa', '老师', '漂亮', '数据'];
/** resolve ×50 短句：LIST 路径（3 词整串未命中 → 词形单词命中 ×3） */
const BENCH_RESOLVE_SHORT = 'ran went gone';
/** resolve ×50 长文本：超 2000 字符（resolveText 内截到前 2000） */
const BENCH_RESOLVE_LONG = 'paradigm protocol serendipity zzzzz '.repeat(60);

@Entry
@ComponentV2
struct DevRepoCheck {
  /** 页面输出行（黄金集 / 基准全文；对照数据只在页面显示进度行，完整内容走 hilog） */
  @Local lines: string[] = [];
  /** 顶部状态文案 */
  @Local status: string = dictStateLabel(DictDbState.NOT_READY);
  @Local busy: boolean = false;
  /** 下一次点「对照数据」要输出的批号（从 1 起；hilog 缓冲有限，逐批清空导出） */
  @Local dumpBatch: number = 1;
  /** 已成功输出的用例累计数 */
  @Local dumpDone: number = 0;
  private ctx?: common.UIAbilityContext;
  private listener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    this.ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.listener = (state: DictDbState) => {
      this.status = dictStateLabel(state);
    };
    DictDb.getInstance().subscribe(this.listener);
    const db = DictDb.getInstance();
    this.status = dictStateLabel(db.getState());
    if (this.ctx) {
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

  /** 只写页面（对照数据的进度行） */
  private page(line: string): void {
    this.lines.push(line);
  }

  private errText(e: Object): string {
    const be = e as BusinessError;
    if (be.code !== undefined) {
      return `code=${be.code} message=${be.message}`;
    }
    return `message=${be.message}`;
  }

  /** 防并发地跑一个动作 */
  private guard(run: () => Promise<void>): void {
    if (this.busy) {
      return;
    }
    this.busy = true;
    run().finally(() => {
      this.busy = false;
    });
  }

  private sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(resolve, ms);
    });
  }

  /** 黄金集断言一行 */
  private check(cond: boolean, desc: string): void {
    this.out(`repo_gold ${cond ? 'PASS' : 'FAIL'} ${desc}`);
  }

  // ===== ① 黄金集（S03–S08 + 分享解析）=====

  private async runGolden(): Promise<void> {
    this.out('=== ① 黄金集 ===');
    const repo = DictRepository.getInstance();
    try {
      // S03 英文精确查询
      const p = await repo.lookup('paradigm');
      this.check(p.found && p.entry !== null && p.entry.word.toLowerCase() === 'paradigm', "S03 lookup('paradigm') 命中");
      const proto = await repo.lookup('Protocol');
      this.check(proto.found && proto.entry !== null && proto.entry.word.toLowerCase() === 'protocol',
        "S03 lookup('Protocol') 命中（大小写无关）");
      const wk = await repo.lookup('well-known');
      this.check(wk.found && wk.entry !== null && wk.entry.word.toLowerCase() === 'well-known', "S03 lookup('well-known') 命中");
      const dont = await repo.lookup("don't");
      this.check(dont.found && dont.entry !== null && dont.entry.word.toLowerCase() === "don't",
        "S03 lookup(\"don't\") 命中（撇号保留）");
      const hw = await repo.lookup('hello-world');
      this.check(hw.found && hw.entry !== null && hw.entry.word.toLowerCase() === 'hello world',
        "S03 lookup('hello-world') 命中 hello world（- 换空格）");

      // S04 词形回退
      const ran = await repo.lookup('ran');
      this.check(ran.found && ran.hit !== null && ran.entry !== null && ran.entry.word.toLowerCase() === 'run'
        && ran.formOf !== null && ran.formOf.kind === '过去式', 'S04 ran → run（过去式，hit=ran）');
      const ch = await repo.lookup('children');
      this.check(ch.found && ch.entry !== null && ch.entry.word.toLowerCase() === 'child'
        && ch.formOf !== null && ch.formOf.kind === '复数', 'S04 children → child（复数）');
      const hp = await repo.lookup('happier');
      this.check(hp.found && hp.entry !== null && hp.entry.word.toLowerCase() === 'happy'
        && hp.formOf !== null && hp.formOf.kind === '比较级', 'S04 happier → happy（比较级）');
      const bt = await repo.lookup('better');
      this.check(bt.found && bt.hit !== null && bt.entry !== null
        && bt.entry.word.toLowerCase() === 'better' && bt.formOf === null,
        'S04 better 不跳转（entry 就是 better，formOf 为空）');

      // S08 未收录词
      const z = await repo.lookup('zzzzqqqq');
      this.check(!z.found, 'S08 zzzzqqqq 未收录');
      const a = await repo.lookup('asdfqwzx');
      this.check(!a.found, 'S08 asdfqwzx 未收录');

      // S05 英文联想
      const par = await repo.searchHome('par');
      const parTotal = (par.exact !== null ? 1 : 0) + par.suggestions.length;
      this.check(par.mode === 'en' && par.exact !== null && par.exact.word.toLowerCase() === 'par'
        && par.suggestions.length >= 2
        && par.suggestions[0].word.toLowerCase() === 'parent'
        && par.suggestions[1].word.toLowerCase() === 'party'
        && parTotal <= 12,
        `S05 searchHome('par') 置顶 par，联想 parent/party 开头，总行数 ${parTotal} ≤ 12`);

      // S07 中文反查
      const tt = await repo.searchHome('老师');
      this.check(tt.mode === 'zh' && tt.glossWords.length > 0 && tt.glossWords[0].word === 'teacher',
        "S07 searchHome('老师') 首位 teacher（词频优先）");
      const pr = await repo.searchHome('漂亮');
      this.check(pr.mode === 'zh' && pr.glossWords.length > 0 && pr.glossWords[0].word === 'pretty',
        "S07 searchHome('漂亮') 首位 pretty（「漂亮的」补偿）");
      const sj = await repo.searchHome('数据');
      this.check(sj.mode === 'zh' && sj.prefixTerms.indexOf('数据库') >= 0,
        "S07 searchHome('数据') prefixTerms 含 数据库");

      // S06 词条详情解析
      const pv = repo.toEntryView(await repo.lookup('paradigm'));
      this.check(pv !== null
        && pv.entry.phonetic === 'ˈpærədaim'
        && pv.entry.collins === 1
        && pv.tags.length === 2
        && pv.tags[0].code === 'ky' && pv.tags[0].label === '考研'
        && pv.tags[1].code === 'gre' && pv.tags[1].label === 'GRE'
        && pv.forms.length === 1
        && pv.forms[0].kind === '复数' && pv.forms[0].word === 'paradigms',
        'S06 toEntryView(paradigm)：音标 ˈpærədaim / collins=1 / ky考研+greGRE / 复数 paradigms');

      // 8.5 分享解析
      const to = await repo.resolveText('take off', false);
      this.check(to.state === 'SINGLE', "8.5 resolveText('take off') → SINGLE");
      const url = await repo.resolveText('https://example.com', false);
      this.check(url.state === 'UNSUPPORTED', '8.5 resolveText(链接文本) → UNSUPPORTED');
      const rg = await repo.resolveText('ran went gone', false);
      this.check(rg.state === 'LIST' && rg.hits.length === 3,
        "8.5 resolveText('ran went gone') → LIST 且 3 条（gone 不跳原形也算一条）");
    } catch (e) {
      const msg = this.errText(e as Object);
      this.out(`repo_gold FAIL 黄金集异常 ${msg}`);
      logError(`repo_gold_exception ${msg}`);
    }
    this.out('=== 黄金集结束 ===');
  }

  // ===== ② 延迟基准 =====

  private async benchKind(kind: string, n: number, one: (i: number) => Promise<void>): Promise<void> {
    const times: number[] = [];
    for (let i = 0; i < n; i++) {
      const t0 = Date.now();
      await one(i);
      times.push(Date.now() - t0);
    }
    times.sort((a: number, b: number): number => a - b);
    const p50 = times[Math.floor(times.length / 2)];
    const p95 = times[Math.min(times.length - 1, Math.floor(times.length * 0.95))];
    const mx = times[times.length - 1];
    this.out(`query_ms kind=${kind} n=${times.length} p50=${p50} p95=${p95} max=${mx}`);
  }

  private async runBench(): Promise<void> {
    this.out('=== ② 延迟基准 ===');
    const repo = DictRepository.getInstance();
    try {
      await this.benchKind('lookup', BENCH_N, async (i: number): Promise<void> => {
        await repo.lookup(BENCH_LOOKUPS[i % BENCH_LOOKUPS.length]);
      });
      await this.benchKind('suggest', BENCH_N, async (i: number): Promise<void> => {
        await repo.suggest(BENCH_SUGGESTS[i % BENCH_SUGGESTS.length]);
      });
      await this.benchKind('gloss', BENCH_N, async (i: number): Promise<void> => {
        await repo.glossCandidates(BENCH_GLOSS[i % BENCH_GLOSS.length]);
      });
      await this.benchKind('prefix', BENCH_N, async (i: number): Promise<void> => {
        await repo.glossPrefixTerms(BENCH_PREFIX[i % BENCH_PREFIX.length]);
      });
      await this.benchKind('home', BENCH_N, async (i: number): Promise<void> => {
        await repo.searchHome(BENCH_HOMES[i % BENCH_HOMES.length]);
      });
      await this.benchKind('resolveShort', RESOLVE_N, async (): Promise<void> => {
        await repo.resolveText(BENCH_RESOLVE_SHORT, false);
      });
      await this.benchKind('resolveLong', RESOLVE_N, async (): Promise<void> => {
        await repo.resolveText(BENCH_RESOLVE_LONG, false);
      });
    } catch (e) {
      const msg = this.errText(e as Object);
      this.out(`[E] 基准异常 ${msg}`);
      logError(`repo_bench_exception ${msg}`);
    }
    this.out('=== 基准结束 ===');
  }

  // ===== ③ 对照数据输出 =====

  /** 一条用例 → 对照形状 JSON */
  private async dumpCaseJson(repo: DictRepository, c: DumpCase): Promise<string> {
    if (c.kind === 'lookup') {
      return lookupDumpJson(c.input, await repo.lookup(c.input));
    }
    if (c.kind === 'view') {
      const r = await repo.lookup(c.input);
      return viewDumpJson(c.input, repo.toEntryView(r));
    }
    if (c.kind === 'home') {
      return homeDumpJson(await repo.searchHome(c.input));
    }
    return resolveDumpJson(c.input, await repo.resolveText(c.input, c.link));
  }

  /** 对照协议：JSON → UTF-8 → base64 → 1800 字符分块（完整内容只走 hilog） */
  private emitDump(id: string, json: string): void {
    const encoder = new util.TextEncoder('utf-8');
    // encodeInto 是 encode（since 9 已废弃）的替代；json 恒为非空串
    const bytes = encoder.encodeInto(json);
    const b64 = new util.Base64Helper().encodeToStringSync(bytes);
    const total = Math.ceil(b64.length / DUMP_CHUNK);
    logInfo(`repo_dump_begin ${id} ${total}`);
    for (let i = 0; i < total; i++) {
      logInfo(`repo_dump_chunk ${id} ${i} ${b64.substring(i * DUMP_CHUNK, (i + 1) * DUMP_CHUNK)}`);
    }
    logInfo(`repo_dump_end ${id}`);
  }

  private async runDump(): Promise<void> {
    if (this.dumpBatch > DUMP_BATCH_TOTAL) {
      this.page(`对照数据已全部输出（${this.dumpDone} 条）；点「重置批次」可从头重跑`);
      return;
    }
    const start = (this.dumpBatch - 1) * DUMP_BATCH_SIZE;
    const slice = DUMP_CASES.slice(start, start + DUMP_BATCH_SIZE);
    this.page(`=== ③ 对照数据 第 ${this.dumpBatch}/${DUMP_BATCH_TOTAL} 批（第 ${start + 1}–${start + slice.length} 条） ===`);
    const repo = DictRepository.getInstance();
    let ok = 0;
    for (const c of slice) {
      try {
        const json = await this.dumpCaseJson(repo, c);
        this.emitDump(c.id, json);
        ok++;
        this.page(`dump ${c.id} ok（${json.length} B → base64）`);
      } catch (e) {
        const msg = this.errText(e as Object);
        this.out(`repo_dump_error ${c.id} ${msg}`);
        logError(`repo_dump_exception ${c.id} ${msg}`);
      }
      await this.sleep(DUMP_GAP_MS);
    }
    this.dumpDone += ok;
    this.out(`repo_dump_done batch=${this.dumpBatch} count=${ok}`);
    if (this.dumpBatch >= DUMP_BATCH_TOTAL) {
      this.out(`repo_dump_done total=${this.dumpDone}`);
      this.out('=== 对照数据全部结束（hdc shell hilog -x 拼接存日志后跑 tools/compare_dump.py 比对） ===');
    }
    this.dumpBatch++;
  }

  /** 重置分批计数（某批导出失败需要整批重跑时用） */
  private resetDumpBatch(): void {
    if (this.busy) {
      return;
    }
    this.dumpBatch = 1;
    this.dumpDone = 0;
    this.page('分批计数已重置（下次点「对照数据」从第 1 批开始）');
  }

  /** 破坏性操作确认框（与查询自检页同一套：主按钮「确认执行」、次按钮「取消」默认焦点） */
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

  /** ⑤ 清除词库落盘数据：删除 ecdict.db（约 80 MB），重启后重新拷贝 = 模拟首次启动（S02）。
   *  Linux unlink 语义：本进程已打开的只读句柄继续有效（本页查询不受影响），下次冷启动 mode=copy。 */
  private clearDbFile(): void {
    const db = DictDb.getInstance();
    const path = db.dbFilePath;
    if (path === '') {
      this.out('[E] 库路径未知（词库尚未准备过）');
      return;
    }
    try {
      if (!fs.accessSync(path)) {
        this.out(`库文件不存在（可能已清除）：${path}`);
        return;
      }
      fs.unlinkSync(path);
      this.out(`已删除词库文件：${path}（原 ${db.provisionedSize} B）。`
        + '请 aa force-stop 后重启验证首启重拷（预期 db_provision_ms mode=copy）。');
      logInfo(`devtest_clear_db path=${path}`);
    } catch (err) {
      const be = err as BusinessError;
      this.out(`[E] 删除词库文件失败：code=${be.code} message=${be.message}`);
      logError(`devtest_clear_db_failed code=${be.code} message=${be.message}`);
    }
  }

  build() {
    Column() {
      Text('查询层自检（阶段 C：DictRepository + text 解析）')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .margin({ top: 16 })
      Text(`词库状态：${this.status}`)
        .fontSize(14)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 4 })
      // ④ 日志采集提示
      Text('采集：hdc shell hilog -x > /tmp/litedict-repo-dump.txt；'
        + '比对：python3 -I tools/compare_dump.py dist/ecdict.db tools/dump_cases.json /tmp/litedict-repo-dump.txt')
        .fontSize(12)
        .fontColor($r('sys.color.font_tertiary'))
        .margin({ top: 8, left: 16, right: 16 })
      Row({ space: 12 }) {
        Button('① 黄金集')
          .height(44)
          .constraintSize({ minWidth: 104 })
          .enabled(!this.busy)
          .onClick(() => this.guard(() => this.runGolden()))
        Button('② 延迟基准')
          .height(44)
          .constraintSize({ minWidth: 104 })
          .enabled(!this.busy)
          .onClick(() => this.guard(() => this.runBench()))
        Button(`③ 对照数据 ${Math.min(this.dumpBatch, DUMP_BATCH_TOTAL)}/${DUMP_BATCH_TOTAL}`)
          .height(44)
          .constraintSize({ minWidth: 120 })
          .enabled(!this.busy)
          .onClick(() => this.guard(() => this.runDump()))
        Button('重置')
          .height(44)
          .enabled(!this.busy)
          .onClick(() => this.resetDumpBatch())
      }
      .margin({ top: 12 })

      // 仅 debug 构建可见：清除词库落盘数据（模拟首启），点击先弹确认框
      if (BuildProfile.DEBUG) {
        Button('⑤ 清除词库落盘数据（模拟首启，重启后重拷）')
          .height(44)
          .fontSize(13)
          .margin({ top: 8 })
          .onClick(() => {
            const path = DictDb.getInstance().dbFilePath;
            this.confirmDestructive(
              `将删除词库落盘文件：${path === '' ? '（路径未知，词库尚未准备过）' : path}`
              + `（约 80 MB）。删除后请 aa force-stop 并重启应用，验证首次启动重拷（mode=copy）。`,
              (): void => this.clearDbFile());
          })
      }

      Scroll() {
        Column() {
          if (this.lines.length === 0) {
            Text('词库就绪后点上方按钮运行')
              .fontSize(14)
              .fontColor($r('sys.color.font_secondary'))
          } else {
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
