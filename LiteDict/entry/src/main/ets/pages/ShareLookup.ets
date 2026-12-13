/**
 * 分享详情页（正式版，DESIGN §5.4 / 手册 §4.3 / §9；替换 A3 探针页）。
 *
 * 结构：普通 @Entry @ComponentV2 页面，不用 Navigation；顶栏（高 48，所有状态常驻）+ 正文区 layoutWeight(1)。
 * 状态机：LOADING →（真实模式经系统分享数据 / 预览模式经 --ps shareText）→ SINGLE | LIST | EMPTY | UNSUPPORTED；
 * LIST 点行 → DETAIL（顶栏返回按钮回 LIST）；查询异常 → ERROR（查询出错文案）。
 *
 * 数据：真实模式取 ShareSessionHolder.want → systemShare.getSharedData → 第一条记录的 content（空则 title）
 * 与 utd；utd 含 hyperlink/html/url 视为链接（文本以 http(s):// 开头由 resolveText 内部处理）。
 * 预览模式（仅 debug，ShareSessionHolder.want 不存在）：读 AppStorage 键 debug.shareText / debug.shareIsLink /
 * debug.shareDelayMs（EntryAbility 从 --ps 写入；页面读后清空文本键，保证语义与冷启动一致）。
 *
 * 词库：分享扩展跑在独立进程 me.hauryn.litedict:share（A3 实测），页面自己 subscribe + ensureReady；
 * 就绪打 share_db_ready_ms（真实模式相对 onSessionCreate，预览模式相对页面进入）。
 * resolveText 返回后写页面状态，setTimeout(0) 一个 tick 打 share_state 与 share_first_result_ms
 * （手册 §10.1「分享页首条结果 ≤ 800 ms」的打点，名字勿改）。
 *
 * 行为约束（DESIGN §5.4 A3 实测注记）：嵌入页是全高 sheet，无系统标题栏 / 返回 / 关闭；
 * 系统返回键 = 回分享面板（不拦截）；页内 DETAIL → LIST 只靠顶栏返回按钮；
 * 正文不放与分享无关的内容；SINGLE/DETAIL 里词不可点（clickableWords=false）。
 *
 * 关闭：真实模式 session.terminateSelfWithResult({ resultCode: CLOSE }) 关闭整个分享面板；
 * 预览模式结束当前 UIAbility（terminateSelf）。
 */
import { common } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ShareSessionHolder } from '../shareability/ShareSessionHolder';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, EntryView, LookupResult, ShareHit, ShareResolution } from '../model/DictTypes';
import { fallbackGloss, oneLineGloss, squashSpaces } from '../text/DictParse';
import { logInfo, logError } from '../common/Logger';
import { SuggestionRow } from '../view/SuggestionRow';
import { WordEntryView } from '../view/WordEntryView';

/** 预览模式的 AppStorage 键（EntryAbility 写入；与 EntryAbility 里的常量保持一致） */
const KEY_SHARE_TEXT = 'debug.shareText';
const KEY_SHARE_IS_LINK = 'debug.shareIsLink';
const KEY_SHARE_DELAY = 'debug.shareDelayMs';

/** LOADING 文案里分享文本的最大字符数（超出加 …） */
const LOADING_TEXT_CHARS = 16;
/** share_state 打点里文本的最大字符数 */
const LOG_TEXT_CHARS = 40;
/** 未收录汇总行最多列出的词数（超出加 …） */
const MISSING_SHOWN_MAX = 3;

/** 文本截断：超过 n 字符取前 n 个再加 … */
function clipText(s: string, n: number): string {
  return s.length > n ? `${s.substring(0, n)}…` : s;
}

/** LIST 一行的视图数据（1:1 对应 ShareHit，hitIndex 指回 hits 数组） */
interface ShareRowVm {
  /** 行词目：英文/短语 = ShareHit.text；中文命中 = `瀑布 → waterfall` */
  word: string;
  /** 库内裸音标（SuggestionRow 内部包 /…/）；词形回退行为空串 */
  phonetic: string;
  /** 一行释义（8.6）；词形回退行 = fallbackGloss */
  gloss: string;
  /** 对应 hits 数组下标（点击进 DETAIL） */
  hitIndex: number;
}

/** 未收录汇总行文案：前 3 个词 +（M>3 时）… */
function buildMissingShown(missing: string[], total: number): string {
  const head = missing.slice(0, MISSING_SHOWN_MAX).join(', ');
  return total > MISSING_SHOWN_MAX ? `${head} …` : head;
}

@Entry
@ComponentV2
struct ShareLookup {
  /** 页面状态机（LOADING/SINGLE/LIST/DETAIL/EMPTY/UNSUPPORTED/ERROR） */
  @Local uiState: string = 'LOADING';
  /** 分享文本（LOADING 文案与打点用） */
  @Local shareText: string = '';
  /** LIST 行数据 */
  @Local rows: ShareRowVm[] = [];
  /** LIST 行背后的 ShareHit（点击取用） */
  @Local hits: ShareHit[] = [];
  /** 未收录汇总行：词列表部分 */
  @Local missingShown: string = '';
  /** 未收录词个数（0 时汇总行不显示） */
  @Local missingTotal: number = 0;
  /** SINGLE / DETAIL 正文视图数据 */
  @Local detailView: EntryView | null = null;
  /** DETAIL 顶栏词目（= 所点行的词目文本） */
  @Local detailTitle: string = '';
  /** 词库是否已就绪（LOADING 文案切换用） */
  @Local dbReady: boolean = false;

  /** 真实分享模式（ShareSessionHolder.want 存在）；预览模式 = 主进程 debug 直达 */
  private realMode: boolean = false;
  /** 打点计时基准：真实模式 = onSessionCreate；预览模式 = 页面 aboutToAppear */
  private baseAt: number = 0;
  /** 分享数据是否已提取（真实 / 预览都算，含空文本的决策） */
  private hasPending: boolean = false;
  /** 待解析文本 */
  private pendingText: string = '';
  /** 待解析文本是否按链接处理 */
  private pendingIsLink: boolean = false;
  /** doResolve 是否已启动（防重复触发） */
  private resolveStarted: boolean = false;
  /** share_db_ready_ms 是否已打（只打一次） */
  private dbReadyLogged: boolean = false;
  /** 预览 LOADING 停留时长（ms，--ps shareDelayMs；缺省 0） */
  private previewDelayMs: number = 0;
  /** LOADING 停留定时器句柄 */
  private delayTimer: number = -1;
  private dbListener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    const startedAt = Date.now();
    this.realMode = ShareSessionHolder.want !== undefined;
    this.baseAt = this.realMode ? ShareSessionHolder.sessionCreateAt : startedAt;
    logInfo(this.realMode
      ? `share_abouttoappear_ms=${Date.now() - this.baseAt}（相对 onSessionCreate）`
      : `share_abouttoappear_ms=${Date.now() - this.baseAt}（预览模式，相对页面进入）`);
    logInfo(`share_mode=${this.realMode ? 'real' : 'preview'}`);

    // 预览参数（仅 debug 传得进来；文本键读后清空）
    if (!this.realMode) {
      const delayRaw = AppStorage.get<string>(KEY_SHARE_DELAY) ?? '';
      const n = parseInt(delayRaw, 10);
      this.previewDelayMs = isNaN(n) || n < 0 ? 0 : n;
    }

    // 词库：分享进程是独立进程（A3 实测），页面自己订阅并触发准备
    const db = DictDb.getInstance();
    this.dbListener = (state: DictDbState) => {
      if (state === DictDbState.READY) {
        if (!this.dbReadyLogged) {
          this.dbReadyLogged = true;
          this.dbReady = true;
          logInfo(`share_db_ready_ms=${Date.now() - this.baseAt}`);
          this.tryResolve();
        }
      } else if (state === DictDbState.FAILED) {
        logError(`share_db_failed ${db.lastError}`);
        this.uiState = 'ERROR';
      }
    };
    db.subscribe(this.dbListener);
    if (db.getState() === DictDbState.READY) {
      this.dbListener(DictDbState.READY);
    } else {
      const ctx = this.getUIContext().getHostContext() as common.Context;
      db.ensureReady(ctx).catch((err: BusinessError) => {
        logError(`share_ensure_ready_error code=${err.code} message=${err.message}`);
      });
    }

    this.loadData();
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
    if (this.delayTimer >= 0) {
      clearTimeout(this.delayTimer);
      this.delayTimer = -1;
    }
  }

  /** 取分享数据：真实模式走 getSharedData；预览模式读 AppStorage；都没有 → 直接 EMPTY */
  private async loadData(): Promise<void> {
    if (this.realMode) {
      const want = ShareSessionHolder.want;
      try {
        const data = await systemShare.getSharedData(want);
        const records = data.getRecords();
        if (records.length > 0) {
          const r = records[0];
          this.pendingText = r.content !== undefined && r.content !== '' ? r.content : (r.title ?? '');
          // utd 含链接类标记按链接处理；http(s):// 前缀由 resolveText 内部兜底
          const u = r.utd.toLowerCase();
          this.pendingIsLink = u.includes('hyperlink') || u.includes('html') || u.includes('url');
        }
      } catch (err) {
        const be = err as BusinessError;
        logError(`share_get_shareddata_failed code=${be.code} message=${be.message}`);
      }
      this.shareText = this.pendingText;
      this.hasPending = true;
      this.tryResolve();
      return;
    }
    // 预览模式：无 shareText 参数 → 直接 EMPTY（任务 §1.2 第 2 点）
    const text = AppStorage.get<string>(KEY_SHARE_TEXT) ?? '';
    if (text !== '') {
      AppStorage.setOrCreate<string>(KEY_SHARE_TEXT, '');
      this.pendingText = text;
      this.pendingIsLink = (AppStorage.get<string>(KEY_SHARE_IS_LINK) ?? '') === '1';
      this.shareText = text;
      this.hasPending = true;
    } else {
      this.applyEmptyDirectly();
    }
    this.tryResolve();
  }

  /** 无分享数据的直接空态（不查词库、不打 share_first_result_ms） */
  private applyEmptyDirectly(): void {
    this.uiState = 'EMPTY';
    logInfo('share_state state=EMPTY hits=0 missing=0 text=');
  }

  /** 数据与词库都就绪后启动解析（可被 LOADING 停留参数推迟，只为截图） */
  private tryResolve(): void {
    if (!this.hasPending || !this.dbReadyLogged || this.resolveStarted) {
      return;
    }
    this.resolveStarted = true;
    if (this.previewDelayMs > 0) {
      this.delayTimer = setTimeout(() => {
        this.delayTimer = -1;
        this.doResolve();
      }, this.previewDelayMs);
    } else {
      this.doResolve();
    }
  }

  /** 解析分享文本并写入页面状态；一个 tick 后打 share_state 与 share_first_result_ms */
  private async doResolve(): Promise<void> {
    const text = this.pendingText;
    const isLink = this.pendingIsLink;
    try {
      const r = await DictRepository.getInstance().resolveText(text, isLink);
      this.applyResolution(r, text);
    } catch (err) {
      const be = err as BusinessError;
      logError(`share_resolve_failed code=${be.code} message=${be.message}`);
      this.uiState = 'ERROR';
    }
  }

  /** resolveText 结果 → 页面状态与视图数据 */
  private applyResolution(r: ShareResolution, text: string): void {
    this.shareText = text;
    this.hits = r.hits;
    this.missingTotal = r.missingTotal;
    this.missingShown = buildMissingShown(r.missing, r.missingTotal);
    this.rows = this.buildRows(r.hits);

    if (r.state === 'SINGLE') {
      let lr: LookupResult | null = null;
      if (r.single !== null) {
        lr = r.single;
      } else if (r.hits.length > 0) {
        // 中文整串命中：single 为空，用 hits[0] 拼回 LookupResult
        const h = r.hits[0];
        lr = { found: true, hit: h.hit, entry: h.entry, formOf: h.formOf };
      }
      const v = lr !== null ? DictRepository.getInstance().toEntryView(lr) : null;
      if (v !== null) {
        this.detailView = v;
        this.detailTitle = this.rows.length > 0 ? this.rows[0].word : clipText(text, LOADING_TEXT_CHARS);
        this.uiState = 'SINGLE';
      } else {
        this.uiState = 'EMPTY';
      }
    } else if (r.state === 'LIST') {
      this.uiState = 'LIST';
    } else if (r.state === 'UNSUPPORTED') {
      this.uiState = 'UNSUPPORTED';
    } else {
      this.uiState = 'EMPTY';
    }

    setTimeout(() => {
      logInfo(`share_state state=${this.uiState} hits=${r.hits.length} missing=${r.missingTotal} text=${clipText(text, LOG_TEXT_CHARS)}`);
      logInfo(`share_first_result_ms ms=${Date.now() - this.baseAt}`);
    }, 0);
  }

  /** ShareHit → 列表行（词目 / 音标 / 一行释义；词形回退与中文命中按任务 §1.1 规则） */
  private buildRows(hits: ShareHit[]): ShareRowVm[] {
    const rows: ShareRowVm[] = [];
    for (let i = 0; i < hits.length; i++) {
      const h = hits[i];
      if (h.zhTerm !== null) {
        // 中文命中行：`瀑布 → waterfall`，音标与释义取首位英文候选词条
        rows.push({
          word: `${h.zhTerm} → ${h.entry.word}`,
          phonetic: h.entry.phonetic,
          gloss: squashSpaces(oneLineGloss(h.entry.translation, h.entry.definition)),
          hitIndex: i
        });
      } else if (h.hit !== null) {
        // 普通英文 / 短语命中：显示命中词条本身（与首页置顶行同口径）
        rows.push({
          word: h.text,
          phonetic: h.hit.phonetic,
          gloss: squashSpaces(oneLineGloss(h.hit.translation, h.hit.definition)),
          hitIndex: i
        });
      } else {
        // 词形回退（Q5）：hit 为空，词目保留原文、音标留空、行 2 = {原形}的{类型}
        rows.push({
          word: h.text,
          phonetic: '',
          gloss: squashSpaces(fallbackGloss(h.formOf)),
          hitIndex: i
        });
      }
    }
    return rows;
  }

  /** LIST 点行 → DETAIL（打点 share_open_word word=…） */
  private openHit(idx: number): void {
    const h = this.hits[idx];
    if (h === undefined) {
      return;
    }
    const lr: LookupResult = { found: true, hit: h.hit, entry: h.entry, formOf: h.formOf };
    const v = DictRepository.getInstance().toEntryView(lr);
    if (v === null) {
      return;
    }
    logInfo(`share_open_word word=${h.text}`);
    this.detailView = v;
    this.detailTitle = this.rows[idx] !== undefined ? this.rows[idx].word : h.text;
    this.uiState = 'DETAIL';
  }

  /** 顶栏返回按钮：DETAIL → LIST */
  private backToList(): void {
    logInfo('share_detail_back');
    this.uiState = 'LIST';
  }

  /** 关闭：真实模式 CLOSE 关闭整个分享面板；预览模式结束当前 UIAbility */
  private closePage(): void {
    logInfo('share_close_click resultCode=CLOSE');
    if (this.realMode) {
      const session = ShareSessionHolder.session;
      session?.terminateSelfWithResult({ resultCode: systemShare.ShareAbilityResultCode.CLOSE })
        .catch((err: BusinessError) => {
          logError(`share_close_failed code=${err.code} message=${err.message}`);
        });
    } else {
      (this.getUIContext().getHostContext() as common.UIAbilityContext).terminateSelf()
        .catch((err: BusinessError) => {
          logError(`share_close_failed code=${err.code} message=${err.message}`);
        });
    }
  }

  // ===== 顶栏（高 48，所有状态常驻，DESIGN §5.4）=====

  @Builder
  topBar() {
    Row() {
      if (this.uiState === 'LIST') {
        Text($r('app.string.share_found_count', this.rows.length))
          .fontSize(16)
          .lineHeight(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      } else if (this.uiState === 'DETAIL') {
        Row() {
          Button() {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(24)
              .fontColor([$r('sys.color.font_primary')])
          }
          .type(ButtonType.Normal)
          .backgroundColor(Color.Transparent)
          .borderRadius(0)
          .padding(0)
          .width(48)
          .height(48)
          .accessibilityText($r('app.string.share_back'))
          .onClick(() => this.backToList())

          Text(this.detailTitle)
            .fontSize(16)
            .lineHeight(22)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .alignItems(VerticalAlign.Center)
        .layoutWeight(1)
      } else {
        // LOADING / SINGLE / EMPTY / UNSUPPORTED / ERROR：应用名
        Text($r('app.string.share_app_name'))
          .fontSize(16)
          .lineHeight(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
      }

      Button() {
        Text($r('app.string.share_close'))
          .fontSize(16)
          .lineHeight(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_emphasize'))
      }
      .type(ButtonType.Normal)
      .backgroundColor(Color.Transparent)
      .borderRadius(0)
      .padding({ left: 12, right: 12 })
      .height(48)
      .constraintSize({ minWidth: 48 })
      .accessibilityText($r('app.string.share_close'))
      .onClick(() => this.closePage())
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 8 })
    .alignItems(VerticalAlign.Center)
  }

  // ===== 正文区（各状态，DESIGN §5.4 / §4.6）=====

  /** LOADING：居中；词库未就绪或分享数据未取到 → 词库准备中 */
  @Builder
  loadingBody() {
    Column() {
      LoadingProgress()
        .width(32)
        .height(32)
        .color($r('sys.color.font_secondary'))
      if (this.hasPending && this.dbReady) {
        Text($r('app.string.share_loading', clipText(this.shareText, LOADING_TEXT_CHARS)))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 12 })
      } else {
        Text($r('app.string.share_db_preparing'))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 12 })
      }
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /** SINGLE / DETAIL：background_secondary 正文区 + compact WordEntryView（词不可点） */
  @Builder
  detailBody() {
    Column() {
      Scroll() {
        WordEntryView({
          view: this.detailView,
          compact: true,
          clickableWords: false,
          onWordClick: (_w: string): void => {
            // 分享页词不可点（clickableWords=false），此回调不会触发
          }
        })
      }
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .layoutWeight(1)
    .backgroundColor($r('sys.color.background_secondary'))
  }

  /** LIST：SuggestionRow 行 + 末尾未收录汇总行（M=0 不显示） */
  @Builder
  listBody() {
    List() {
      ForEach(this.rows, (row: ShareRowVm, idx: number) => {
        ListItem() {
          SuggestionRow({
            word: row.word,
            phonetic: row.phonetic,
            gloss: row.gloss,
            showDivider: idx < this.rows.length - 1,
            onTap: (): void => this.openHit(row.hitIndex)
          })
        }
      }, (row: ShareRowVm, idx: number) => `${idx}_${row.word}`)

      if (this.missingTotal > 0) {
        ListItem() {
          Text() {
            Span($r('app.string.share_missing_prefix', this.missingTotal))
              .fontColor($r('sys.color.font_secondary'))
            Span(this.missingShown)
              .fontColor($r('sys.color.font_secondary'))
          }
          .fontSize(14)
          .lineHeight(19)
          .fontWeight(FontWeight.Regular)
          .width('100%')
          .margin({ top: 16 })
          .padding({ left: 16, right: 16 })
        }
      }
      // 末尾滚动留白：视口不做 padding 内缩（List.padding 是视口裁剪），块体铺到嵌入区物理底边
      ListItem() {
        Column().width('100%').height(32)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  /** EMPTY：居中图标 + 文案 */
  @Builder
  emptyBody() {
    Column() {
      SymbolGlyph($r('sys.symbol.exclamationmark_magnifyingglass'))
        .fontSize(40)
        .fontColor([$r('sys.color.icon_tertiary')])
      Text($r('app.string.share_empty'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ top: 16 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /** UNSUPPORTED：居中文案（左右 32，最多 2 行） */
  @Builder
  unsupportedBody() {
    Column() {
      Text($r('app.string.share_unsupported'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
        .maxLines(2)
        .padding({ left: 32, right: 32 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  /** 查询出错：同 EMPTY 排版，不带图标 */
  @Builder
  errorBody() {
    Column() {
      Text($r('app.string.share_error'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
        .padding({ left: 32, right: 32 })
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column() {
      this.topBar()
      if (this.uiState === 'LOADING') {
        this.loadingBody()
      } else if (this.uiState === 'SINGLE' || this.uiState === 'DETAIL') {
        this.detailBody()
      } else if (this.uiState === 'LIST') {
        this.listBody()
      } else if (this.uiState === 'EMPTY') {
        this.emptyBody()
      } else if (this.uiState === 'UNSUPPORTED') {
        this.unsupportedBody()
      } else {
        this.errorBody()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_primary'))
  }
}
