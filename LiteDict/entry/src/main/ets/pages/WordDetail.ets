/**
 * 词条详情页（DESIGN §5.2 / §5.5；手册 §4.2）。
 *
 * 壳：HdsNavDestination titleMode MINI、mainTitle 空（词目由内容区 hero 承担）、返回键与 ⓘ 菜单浮在标题栏；
 * 标题栏用官方原生渐变雾幕（GRADIENT_BLUR，与首页同一套）+ avoidLayoutSafeArea 避让状态栏；
 * bindToScrollable 联动内容滚动；ignoreLayoutSafeArea([SYSTEM],[TOP,BOTTOM])：内容顶被雾幕盖住、
 * 滚动区铺到屏幕物理底边；内容区底色 background_secondary。
 *
 * 数据：aboutToAppear 起 lookup → toEntryView；打点 detail_ready_ms word=… ms=… found=… formOf=…
 * （手册 §10.2 名 detail_ready_ms；计时口径=aboutToAppear 起，到数据写入状态变量后再等一个 tick，
 * 含首帧渲染）。词库未就绪时订阅 DictDb：准备中显示准备中块、失败显示文案 + 重试（样式复用首页）。
 *
 * 标题栏右侧：ⓘ（info_circle）直达"关于与数据来源"半模态；debug 构建另有 HDS 自动生成的"更多"溢出菜单
 * （分享自测 / 查询自检 / 查询层自检 / 卡片对比，router 直达）。
 * HDS 约束（主控 release 包实测）：菜单项没有图标就不画；只有 1 项时也不生成溢出"更多"图标——
 * 所以「关于」必须带图标直接显示，maxCount 保持 1（maxCount 0 会让整个菜单消失）。
 * "关于"半模态：bindSheet detents [MEDIUM] + systemMaterial THICK（不设背景色 / 不加模糊 / 不加阴影）。
 *
 * 未收录态：hero 照常显示被点的词，其下 16 显示居左的 未收录「xxx」（DESIGN §4.6）。
 * 点英文释义里的词：detail_word_click 日志 + 压栈新详情；栈深达 32 改 replace（不让栈爆掉）。
 *
 * 调试入口：--ps detailWord <word>（Index 冷启动后压栈详情页）、--ps compact 1（compact 渲染正文）。
 */
import { common, bundleManager } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { display, router, uiMaterial } from '@kit.ArkUI';
import { displaySync } from '@kit.ArkGraphics2D';
import {
  BlurStrategy, HdsNavDestination, HdsNavDestinationTitleMode,
  HdsNavigationBadgeIconOptions, HdsNavigationMenuContentOptions, ScrollEffectType
} from '@kit.UIDesignKit';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, EntryView, LookupResult, MetaRow } from '../model/DictTypes';
import { logInfo, logError } from '../common/Logger';
import { WordEntryView } from '../view/WordEntryView';
import BuildProfile from 'BuildProfile';

/** 英文释义点词压栈的最大深度：达到后改 replace（任务书 §8） */
const MAX_STACK_DEPTH = 32;

/** 千位分隔：770611 → 770,611（DESIGN §2.5） */
function groupThousands(n: number): string {
  const s = Math.round(n).toString();
  let out = '';
  for (let i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 === 0) {
      out += ',';
    }
    out += s[i];
  }
  return out;
}

/** meta.entries 的值 → 千位分隔字符串；取不到返回空串 */
function entriesCountText(rows: MetaRow[]): string {
  const row = rows.find((r: MetaRow): boolean => r.key === 'entries');
  if (row === undefined) {
    return '';
  }
  const n = parseInt(row.value, 10);
  if (isNaN(n)) {
    return '';
  }
  return groupThousands(n);
}

/** 空态 / 提示文案的上边距（与首页一致，DESIGN §4.6） */
const HINT_TOP_MARGIN = 64;

/** 标题栏渐变模糊蒙层向下延伸高度（vp，与首页 FOG_MASK_EXTRA_VP 保持一致） */
const FOG_MASK_EXTRA_VP = 40;

/** 标题栏渐变模糊半径（0–128，与首页 FOG_BLUR_RADIUS 保持一致） */
const FOG_BLUR_RADIUS = 60;

@ComponentV2
export struct WordDetail {
  /** 被查询的词（路由参数，pushPathByName('WordDetail', word) 传入） */
  @Param word: string = '';
  /** 导航栈（Index 传入，英文释义点词继续压栈用） */
  @Param pathStack: NavPathStack = new NavPathStack();
  /** 词条视图数据（toEntryView 产物）；null 且 searched=true → 未收录 */
  @Local view: EntryView | null = null;
  /** lookup 是否已返回（区分"未收录"与"还在查"） */
  @Local searched: boolean = false;
  /** 词库状态（订阅 DictDb） */
  @Local dbState: DictDbState = DictDb.getInstance().getState();
  /** compact 渲染（--ps compact 1，给分享页提前验证 compact 数值） */
  @Local compact: boolean = false;
  /** "关于"半模态可见性 */
  @Local aboutVisible: boolean = false;
  /** 应用版本名（取不到退回 1.0.0） */
  @Local versionName: string = '1.0.0';
  /** meta.entries 千位分隔文本；空串表示还没取到 */
  @Local entriesCount: string = '';
  /** 开发者工具面板是否展开（仅 DEBUG：关于页版本号连点 7 次） */
  @Local devToolsVisible: boolean = false;
  /** 当前屏幕刷新率（Hz；0 = 未取到） */
  @Local screenRefreshRate: number = 0;
  /** 120Hz 请求测试是否进行中 */
  @Local fpsProbeRunning: boolean = false;
  /** 120Hz 请求测试已触发的帧数 */
  @Local fpsProbeFrames: number = 0;
  /** 帧率探针的轻量绘制驱动（0/1 交替，保证每帧有真实绘制请求） */
  @Local fpsProbeTick: number = 0;
  /** detail_ready_ms 计时起点（aboutToAppear 进入时刻） */
  private startMs: number = 0;
  /** 版本号连点计数 / 上次点击时刻（间隔超过 800ms 重置） */
  private devTapCount: number = 0;
  private devTapLastMs: number = 0;
  /** 帧率探针 DisplaySync 实例与 10s 自动停止定时器 */
  private fpsSync: displaySync.DisplaySync | undefined = undefined;
  private fpsProbeTimer: number = -1;
  /** 正文滚动 scroller（bindToScrollable 联动标题栏） */
  private scroller: Scroller = new Scroller();
  private dbListener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    this.startMs = Date.now();
    // 调试参数：EntryAbility 写入 AppStorage（--ps compact 1）
    if (AppStorage.get<string>('debug.compact') === '1') {
      this.compact = true;
    }
    // 调试参数：--ps openAbout 1 冷启动直接展开"关于"半模态（验收/截图用，读后清空）
    if (BuildProfile.DEBUG && AppStorage.get<string>('debug.openAbout') === '1') {
      AppStorage.setOrCreate<string>('debug.openAbout', '');
      this.aboutVisible = true;
    }
    // 调试参数：--ps devTools 1 直接展开"关于"里的开发者工具面板（绕过版本号连点，自动化验收用）
    if (BuildProfile.DEBUG && AppStorage.get<string>('debug.devTools') === '1') {
      AppStorage.setOrCreate<string>('debug.devTools', '');
      this.devToolsVisible = true;
      this.loadScreenRefreshRate();
      logInfo('dev_tools_open via_param');
    }
    this.loadVersion();
    const db = DictDb.getInstance();
    this.dbListener = (state: DictDbState) => {
      this.dbState = state;
      if (state === DictDbState.READY) {
        this.entriesCount = entriesCountText(db.metaRows);
        this.load();
      }
    };
    db.subscribe(this.dbListener);
    this.dbState = db.getState();
    if (db.getState() === DictDbState.READY) {
      this.entriesCount = entriesCountText(db.metaRows);
      this.load();
    } else {
      // 正常从首页进入时词库已就绪；兜底触发一次准备
      const ctx = this.getUIContext().getHostContext() as common.Context;
      db.ensureReady(ctx).catch((err: BusinessError) => {
        logError(`detail_ensure_ready_error code=${err.code} message=${err.message}`);
      });
    }
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
    // 页面销毁时停掉开发者工具里可能还在跑的帧率探针
    this.stopFpsProbe();
  }

  /** lookup → toEntryView；数据写入状态变量后再等一个 tick 打 detail_ready_ms（含首帧渲染） */
  private load(): void {
    if (this.searched) {
      return;
    }
    const w = this.word;
    const t0 = this.startMs;
    DictRepository.getInstance().lookup(w).then((r: LookupResult) => {
      this.view = DictRepository.getInstance().toEntryView(r);
      this.searched = true;
      setTimeout(() => {
        logInfo(`detail_ready_ms word=${w} ms=${Date.now() - t0} found=${r.found}`
          + ` formOf=${r.formOf !== null ? r.formOf.form : '-'}`);
        // 仅 debug 自动详情循环（--ps autoDetail n）：Index 驱动靠这个计数器感知"就绪"
        if (BuildProfile.DEBUG && AppStorage.get<string>('debug.autoDetail') !== undefined) {
          const c = AppStorage.get<number>('debug.detailReadyCount') ?? 0;
          AppStorage.setOrCreate<number>('debug.detailReadyCount', c + 1);
        }
      }, 0);
    }).catch((err: BusinessError) => {
      logError(`detail_lookup_failed word=${w} code=${err.code} message=${err.message}`);
    });
  }

  /** 版本名：bundleManager 异步取 versionName，取不到保持 1.0.0 */
  private loadVersion(): void {
    try {
      bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)
        .then((info: bundleManager.BundleInfo) => {
          if (info.versionName !== undefined && info.versionName !== '') {
            this.versionName = info.versionName;
          }
        }).catch(() => {
          // 保持默认 1.0.0
        });
    } catch (e) {
      // 保持默认 1.0.0
    }
  }

  /** 英文释义点词：压栈新详情；栈深达上限改 replace（连续点词不让栈爆掉） */
  private onWordClick(w: string): void {
    logInfo(`detail_word_click word=${w}`);
    if (this.pathStack.size() >= MAX_STACK_DEPTH) {
      this.pathStack.replacePathByName('WordDetail', w, true);
    } else {
      this.pathStack.pushPathByName('WordDetail', w);
    }
  }

  /** 词库加载失败态的重试（样式复用首页） */
  private retryDb(): void {
    const ctx = this.getUIContext().getHostContext() as common.Context;
    DictDb.getInstance().ensureReady(ctx).catch((err: BusinessError) => {
      logError(`detail_retry_ready_error code=${err.code} message=${err.message}`);
    });
  }

  private isDbBusy(): boolean {
    return this.dbState === DictDbState.NOT_READY || this.dbState === DictDbState.PREPARING;
  }

  /**
   * 标题栏菜单：只有「关于与数据来源」一项（带 ⓘ 图标直接显示）。
   * 调试/自测入口不在菜单里——改为"关于"半模态版本号连点 7 次的隐藏开发者工具（仅 DEBUG 构建），
   * 发版验收界面与正式版一致。bindMenu(isShow) 弹层在本机实测不显示（见 D2 记录），故不用 bindMenu。
   */
  private buildTitleMenu(): HdsNavigationMenuContentOptions {
    const items: HdsNavigationBadgeIconOptions[] = [
      {
        content: {
          icon: $r('sys.symbol.info_circle'),
          label: $r('app.string.menu_about'),
          action: (): void => {
            logInfo(`detail_menu_about`);
            this.aboutVisible = true;
          }
        }
      }
    ];
    const menu: HdsNavigationMenuContentOptions = { value: items, maxCount: 1 };
    return menu;
  }

  // ===== 隐藏开发者工具（仅 DEBUG：关于页版本号连点 7 次）=====

  /** 版本号连点：800ms 内连续 7 次展开/收起开发者工具；release 构建直接忽略 */
  private onVersionTap(): void {
    if (!BuildProfile.DEBUG) {
      return;
    }
    const now = Date.now();
    if (now - this.devTapLastMs > 800) {
      this.devTapCount = 0;
    }
    this.devTapLastMs = now;
    this.devTapCount++;
    logInfo(`dev_tools_tap count=${this.devTapCount}`);
    if (this.devTapCount >= 7) {
      this.devTapCount = 0;
      this.devToolsVisible = !this.devToolsVisible;
      if (this.devToolsVisible) {
        this.loadScreenRefreshRate();
        logInfo('dev_tools_open');
      }
    }
  }

  /** 读当前屏幕刷新率（Hz）；失败保持 0 */
  private loadScreenRefreshRate(): void {
    try {
      this.screenRefreshRate = display.getDefaultDisplaySync().refreshRate;
    } catch (err) {
      this.screenRefreshRate = 0;
      logError(`dev_refresh_rate_failed ${JSON.stringify(err)}`);
    }
  }

  /** 以 120Hz 期望帧率起一个 10 秒 DisplaySync 探针：用于实测系统是否采纳应用的 120Hz 请求 */
  private startFpsProbe(): void {
    if (this.fpsSync !== undefined) {
      return;
    }
    try {
      const sync = displaySync.create();
      sync.setExpectedFrameRateRange({ expected: 120, min: 0, max: 120 });
      sync.on('frame', (info: displaySync.IntervalInfo) => {
        this.fpsProbeFrames++;
        this.fpsProbeTick = this.fpsProbeTick === 0 ? 1 : 0;
      });
      sync.start();
      this.fpsSync = sync;
      this.fpsProbeRunning = true;
      this.fpsProbeFrames = 0;
      this.fpsProbeTimer = setTimeout(() => this.stopFpsProbe(), 10000);
      logInfo(`fps_probe_start expected=120 max=120 tick=${this.fpsProbeTick}`);
    } catch (err) {
      logError(`fps_probe_start_failed ${JSON.stringify(err)}`);
    }
  }

  private stopFpsProbe(): void {
    const wasRunning = this.fpsSync !== undefined || this.fpsProbeRunning;
    if (this.fpsProbeTimer >= 0) {
      clearTimeout(this.fpsProbeTimer);
      this.fpsProbeTimer = -1;
    }
    if (this.fpsSync !== undefined) {
      this.fpsSync.stop();
      this.fpsSync = undefined;
    }
    this.fpsProbeRunning = false;
    if (wasRunning) {
      logInfo(`fps_probe_stop frames=${this.fpsProbeFrames}`);
    }
  }

  /** 开发者工具里的 4 个自测页入口（原详情页溢出菜单，现收进隐藏面板） */
  @Builder
  devEntryRow(label: Resource, url: string) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Text('›')
        .fontSize(18)
        .fontColor($r('sys.color.font_tertiary'))
    }
    .width('100%')
    .height(44)
    .padding({ left: 12, right: 12 })
    .borderRadius(10)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .margin({ bottom: 8 })
    .onClick((): void => {
      router.pushUrl({ url: url });
    })
  }

  @Builder
  devToolsBlock() {
    Column() {
      Text($r('app.string.dev_tools_title'))
        .fontSize(14)
        .lineHeight(19)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .margin({ bottom: 8 })
      Text($r('app.string.dev_tools_note'))
        .fontSize(11)
        .lineHeight(16)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
        .margin({ bottom: 8 })
      Row() {
        Text($r('app.string.dev_tools_refresh_rate', `${this.screenRefreshRate}`))
          .fontSize(13)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Text($r('app.string.dev_tools_refresh'))
          .fontSize(13)
          .fontColor($r('sys.color.font_emphasize'))
          .onClick((): void => this.loadScreenRefreshRate())
      }
      .width('100%')
      .height(40)
      .padding({ left: 12, right: 12 })
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(10)
      .margin({ bottom: 8 })
      Row() {
        Text(this.fpsProbeRunning
          ? $r('app.string.dev_tools_fps_running', `${this.fpsProbeFrames}`)
          : $r('app.string.dev_tools_fps_start'))
          .fontSize(13)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .height(40)
      .padding({ left: 12, right: 12 })
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(10)
      .margin({ bottom: 8 })
      .onClick((): void => {
        if (this.fpsProbeRunning) {
          this.stopFpsProbe();
        } else {
          this.startFpsProbe();
        }
      })
      // 0 宽高不可见驱动：DisplaySync 回调改值触发真实绘制，让 120Hz 请求反映为实际帧
      Text(`${this.fpsProbeTick}`)
        .fontSize(1)
        .width(1)
        .height(1)
        .opacity(0)
        .position({ x: 0, y: 0 })
      this.devEntryRow($r('app.string.menu_debug_share'), 'pages/DevShareHost')
      this.devEntryRow($r('app.string.menu_debug_query'), 'pages/DevQueryCheck')
      this.devEntryRow($r('app.string.menu_debug_repo'), 'pages/DevRepoCheck')
      this.devEntryRow($r('app.string.menu_debug_card'), 'pages/DevCardCompare')
    }
    .width('100%')
    .margin({ top: 24 })
  }

  // ===== "关于"半模态（DESIGN §5.5）=====

  @Builder
  aboutInfoBlock() {
    Column() {
      Text($r('app.string.about_data_source'))
        .fontSize(14)
        .lineHeight(19)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
      Text($r('app.string.about_data_name'))
        .fontSize(16)
        .lineHeight(22)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
        .margin({ top: 8 })
      Text($r('app.string.about_license_line'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .margin({ top: 4 })
      if (this.entriesCount !== '') {
        Text($r('app.string.about_entries_count', this.entriesCount))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: 4 })
      }
      Text($r('app.string.about_license_full'))
        .fontSize(12)
        .lineHeight(18)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
        .margin({ top: 12 })
    }
    .alignItems(HorizontalAlign.Start)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(16)
    .padding(16)
    .width('100%')
  }

  @Builder
  aboutBuilder() {
    Scroll() {
      Column() {
        Image($r('app.media.startIcon'))
          .width(64)
          .height(64)
          .borderRadius(14)
        Text($r('app.string.about_app_name'))
          .fontSize(24)
          .lineHeight(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .margin({ top: 16 })
        Text($r('app.string.about_app_desc'))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 4 })
        Column() {
          this.aboutInfoBlock()
        }
        .width('100%')
        .margin({ top: 24 })
        Text($r('app.string.about_version', this.versionName))
          .fontSize(12)
          .lineHeight(16)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_tertiary'))
          .margin({ top: 16, bottom: 24 })
          .onClick((): void => this.onVersionTap())
        if (BuildProfile.DEBUG && this.devToolsVisible) {
          this.devToolsBlock()
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .padding({ left: 24, right: 24, top: 32 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }

  // ===== 状态块（样式复用首页）=====

  /** 词库准备中：LoadingProgress 20 → 8 → 文案 14/20 二级色，顶部对齐、上边距 64（DESIGN §4.6） */
  @Builder
  preparingState() {
    Column() {
      Row() {
        LoadingProgress()
          .width(20)
          .height(20)
          .color($r('sys.color.font_secondary'))
        Text($r('app.string.home_db_preparing'))
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ left: 8 })
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: HINT_TOP_MARGIN })
  }

  /** 词库加载失败：文案 + 重试按钮（DESIGN §4.6 / 首页同款） */
  @Builder
  failedState() {
    Column() {
      Text($r('app.string.home_db_failed'))
        .fontSize(14)
        .lineHeight(20)
        .fontColor($r('sys.color.font_secondary'))
      Button($r('app.string.home_retry'))
        .height(40)
        .constraintSize({ minWidth: 96 })
        .margin({ top: 12 })
        .onClick(() => this.retryDb())
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: HINT_TOP_MARGIN })
  }

  /** 未收录：hero 显示被点的词（30 Bold）+ 其下 16 居左的 未收录「xxx」（DESIGN §4.6） */
  @Builder
  notFoundState() {
    Column() {
      Text(this.word)
        .fontSize(this.compact ? 24 : 30)
        .lineHeight(this.compact ? 30 : 36)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .minFontSize(22)
        .maxFontSize(this.compact ? 24 : 30)
        .maxLines(2)
        .accessibilityText(this.word)
      Text() {
        Span($r('app.string.home_not_found_prefix'))
          .fontColor($r('sys.color.font_secondary'))
        Span(this.word)
          .fontColor($r('sys.color.font_primary'))
          .fontWeight(FontWeight.Medium)
        Span($r('app.string.home_not_found_suffix'))
          .fontColor($r('sys.color.font_secondary'))
      }
      .fontSize(14)
      .lineHeight(20)
      .fontWeight(FontWeight.Regular)
      .margin({ top: 16 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 16, right: 16, top: 12, bottom: 32 })
  }

  /** 查询进行中（词库已就绪、lookup 未返回）：保持底色等待 */
  @Builder
  waitingState() {
    Column()
      .width('100%')
      .height('100%')
  }

  build() {
    HdsNavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        if (this.isDbBusy()) {
          this.preparingState()
        } else if (this.dbState === DictDbState.FAILED) {
          this.failedState()
        } else if (!this.searched) {
          this.waitingState()
        } else if (this.view === null) {
          this.notFoundState()
        } else {
          Scroll(this.scroller) {
            Column() {
              // 顶部留白 = 蒙层延伸高度：内容上沿正好落在雾幕羽化带外沿（底边），块体一路铺到屏幕底边；
              // 留白随内容滚走，滚动时正文继续向上穿过标题栏、被原生渐变模糊羽化
              Column()
                .width('100%')
                .height(FOG_MASK_EXTRA_VP)
              WordEntryView({
                view: this.view,
                compact: this.compact,
                onWordClick: (w: string): void => this.onWordClick(w)
              })
            }
            .width('100%')
          }
          .width('100%')
          .height('100%')
          .clip(false)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }

      }
      .width('100%')
      .height('100%')
      .bindSheet(this.aboutVisible!!, this.aboutBuilder(), {
        detents: [SheetSize.MEDIUM],
        systemMaterial: new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THICK }),
        onDisappear: (): void => {
          this.aboutVisible = false;
        }
      })
    }
    .titleBar({
      enableComponentSafeArea: true,
      avoidLayoutSafeArea: true,
      content: {
        title: { mainTitle: '' },
        backIcon: { label: $r('app.string.detail_back_label') },
        menu: this.buildTitleMenu()
      },
      style: {
        // 与首页同一套官方原生渐变模糊（DESIGN §4.1 v1.2）
        scrollEffectOpts: {
          enableScrollEffect: false,
          scrollEffectType: ScrollEffectType.GRADIENT_BLUR
        },
        originalStyle: {
          backgroundStyle: {
            backgroundColor: Color.Transparent,
            maskExtraHeight: FOG_MASK_EXTRA_VP,
            blurRadius: FOG_BLUR_RADIUS
          },
          contentStyle: {
            // 雾幕是浅色薄雾，默认白色图标在浅色模式下会被洗掉——显式给主色图标 + 灰底圆，
            // 深浅两套主题都能压在雾幕之上保持清晰（HDS 标题栏内容不被雾幕二次模糊）
            backIconStyle: {
              backgroundColor: $r('sys.color.comp_background_gray'),
              iconColor: $r('sys.color.icon_primary')
            },
            menuStyle: {
              backgroundColor: $r('sys.color.comp_background_gray'),
              iconColor: $r('sys.color.icon_primary')
            }
          }
        },
        blurStrategy: BlurStrategy.ENABLE
      }
    })
    .titleMode(HdsNavDestinationTitleMode.MINI)
    .bindToScrollable([this.scroller])
    // 顶：内容从屏幕顶开始（被雾幕盖住）；底：滚动区铺到屏幕物理底边（导航条只作悬浮指示条压在上面）
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
