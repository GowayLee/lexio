/**
 * "关于"半模态的内容（DESIGN §5.5）：应用图标 → 名称 → 定位 → 数据来源 / 协议 / 词条数信息块 → 版本号。
 *
 * 两个入口共用本组件：
 *   - 首页 hero 字标（pages/Index，点按打开）；
 *   - 详情页标题栏 ⓘ（pages/WordDetail 的 HDS 标题栏菜单）。
 * 可见性由宿主页面持有并双向绑定：`.bindSheet(this.aboutVisible!!, this.aboutBuilder(), aboutSheetOptions(...))`，
 * 宿主的 aboutBuilder 里放 `AboutSheet()`；面板参数统一取本文件导出的 aboutSheetOptions，两处不会漂移。
 *
 * 数据：版本名走 bundleManager（异步，取不到保持 1.0.0）；词条数取词库 meta.entries（订阅 DictDb，READY 后填入）。
 *
 * 隐藏开发者工具（仅 DEBUG 构建）：版本号 800ms 内连点 7 次展开 / 收起，或 --ps devTools 1
 * （面板长在"关于"里，需配合 --ps openAbout 1）；含 4 个自测页入口 + 帧率诊断与 120Hz 请求测试。
 * release 构建里 onVersionTap 直接返回、面板不渲染，发版验收界面与正式版一致。
 * 自测页经 router 压在新页面上，返回时系统已收起半模态（onDisappear 置回不可见）；再打开"关于"
 * 面板仍是展开态（展开标志放模块级 devToolsExpanded），滚到底即可继续点其它入口。
 */
import { bundleManager } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { display, uiMaterial } from '@kit.ArkUI';
import { displaySync } from '@kit.ArkGraphics2D';
import { DictDb } from '../store/DictDb';
import { DictDbState, MetaRow } from '../model/DictTypes';
import { logInfo, logError } from '../common/Logger';
import BuildProfile from 'BuildProfile';

/**
 * 开发者工具面板的展开态（仅 DEBUG 路径读写）：半模态内容随关闭销毁重建，展开态只放 @Local 会丢，
 * 所以放模块级——作 @Local 的初值，切换时回写。
 */
let devToolsExpanded: boolean = false;

/** 千位分隔：770611 → 770,611（DESIGN §2.5） */
function aboutGroupThousands(n: number): string {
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
function aboutEntriesCountText(rows: MetaRow[]): string {
  const row = rows.find((r: MetaRow): boolean => r.key === 'entries');
  if (row === undefined) {
    return '';
  }
  const n = parseInt(row.value, 10);
  if (isNaN(n)) {
    return '';
  }
  return aboutGroupThousands(n);
}

/**
 * "关于"半模态的 bindSheet 参数（DESIGN §5.5）：detent 中等 + systemMaterial THICK
 * （不设背景色 / 不加模糊 / 不加阴影）。onDisappear 由宿主把自己的可见性置回 false。
 */
export function aboutSheetOptions(onDisappear: () => void): SheetOptions {
  const options: SheetOptions = {
    detents: [SheetSize.MEDIUM],
    systemMaterial: new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THICK }),
    onDisappear: onDisappear
  };
  return options;
}

@ComponentV2
export struct AboutSheet {
  /** 应用版本名（取不到退回 1.0.0） */
  @Local versionName: string = '1.0.0';
  /** meta.entries 千位分隔文本；空串表示还没取到 */
  @Local entriesCount: string = '';
  /** 开发者工具面板是否展开（仅 DEBUG：版本号连点 7 次 / --ps devTools 1） */
  @Local private devToolsVisible: boolean = devToolsExpanded;
  /** 当前屏幕刷新率（Hz；0 = 未取到） */
  @Local private screenRefreshRate: number = 0;
  /** 120Hz 请求测试是否进行中 */
  @Local private fpsProbeRunning: boolean = false;
  /** 120Hz 请求测试已触发的帧数 */
  @Local private fpsProbeFrames: number = 0;
  /** 帧率探针的轻量绘制驱动（0/1 交替，保证每帧有真实绘制请求） */
  @Local private fpsProbeTick: number = 0;
  /** 版本号连点计数 / 上次点击时刻（间隔超过 800ms 重置） */
  private devTapCount: number = 0;
  private devTapLastMs: number = 0;
  /** 帧率探针 DisplaySync 实例与 10s 自动停止定时器 */
  private fpsSync: displaySync.DisplaySync | undefined = undefined;
  private fpsProbeTimer: number = -1;
  private dbListener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    this.loadVersion();
    const db = DictDb.getInstance();
    this.dbListener = (state: DictDbState) => {
      if (state === DictDbState.READY) {
        this.entriesCount = aboutEntriesCountText(db.metaRows);
      }
    };
    db.subscribe(this.dbListener);
    if (db.getState() === DictDbState.READY) {
      this.entriesCount = aboutEntriesCountText(db.metaRows);
    }
    // 调试参数：--ps devTools 1 直接展开开发者工具面板（绕过版本号连点，自动化验收用）
    if (BuildProfile.DEBUG && AppStorage.get<string>('debug.devTools') === '1') {
      AppStorage.setOrCreate<string>('debug.devTools', '');
      this.devToolsVisible = true;
      devToolsExpanded = true;
      this.loadScreenRefreshRate();
      logInfo('dev_tools_open via_param');
    }
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
    // 面板销毁时停掉可能还在跑的帧率探针
    this.stopFpsProbe();
  }

  /** 版本名：bundleManager 异步取 versionName，取不到保持 1.0.0 */
  private loadVersion(): void {
    try {
      bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT)
        .then((info: bundleManager.BundleInfo) => {
          if (info.versionName !== undefined && info.versionName !== '') {
            this.versionName = info.versionName;
          }
        }).catch((err: BusinessError) => {
          // 保持默认 1.0.0
          logError(`about_version_failed code=${err.code} message=${err.message}`);
        });
    } catch (e) {
      // 保持默认 1.0.0
    }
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
      devToolsExpanded = this.devToolsVisible;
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

  /** 开发者工具里的 4 个自测页入口（router 直达；走 UIContext 的 Router，全局 router 模块已废弃） */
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
        this.getUIContext().getRouter().pushUrl({ url: url })
          .catch((err: BusinessError) => {
            logError(`dev_entry_open_failed url=${url} code=${err.code} message=${err.message}`);
          });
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

  // ===== 面板内容（DESIGN §5.5）=====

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

  build() {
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
}
