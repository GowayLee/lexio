/**
 * "关于"半模态的内容（DESIGN §5.5）：
 *   顶部品牌标头（图标 / 名称 / 定位 / 版本·零权限·MIT 开源胶囊）
 *   → "关于与开源"卡（开发者 Hauryn Lee / GitHub 仓库跳转与长按复制 / 应用版权与可展开 MIT 全文）
 *   → "词库数据"卡（ECDICT 上游仓库与词条数 / 可展开 ECDICT MIT 全文）
 *   → 底部扉页落款（版本与版权签名；DEBUG 构建下 800ms 内连点 7 次解锁开发者工具）。
 *
 * 两个入口共用本组件：
 *   - 首页 hero 字标（pages/Index，点按打开）；
 *   - 详情页标题栏 ⓘ（pages/WordDetail 的 HDS 标题栏菜单）。
 * 可见性由宿主页面持有并双向绑定：`.bindSheet(this.aboutVisible!!, this.aboutBuilder(), aboutSheetOptions(...))`，
 * 宿主的 aboutBuilder 里放 `AboutSheet()`；面板参数统一取本文件导出的 aboutSheetOptions，两处不会漂移。
 *
 * 数据：版本名走 bundleManager（异步，取不到保持 1.0.0）；词条数取词库 meta.entries（订阅 DictDb，READY 后填入）。
 * 外链：通过 UIAbilityContext.openLink（appLinkingOnly: false）交由系统浏览器打开，不申请网络权限；
 *       若设备无可用浏览器，自动降级为写入剪贴板并弹轻提示。长按仓库行同样直接复制链接。
 *
 * 隐藏开发者工具（仅 DEBUG 构建）：底部落款 800ms 内连点 7 次展开 / 收起，或 --ps devTools 1
 * （面板长在"关于"里，需配合 --ps openAbout 1）；含 4 个自测页入口 + 帧率诊断与 120Hz 请求测试。
 * release 构建里 onVersionTap 直接返回、面板不渲染，发版验收界面与正式版一致。
 * 自测页经 router 压在新页面上，返回时系统已收起半模态（onDisappear 置回不可见）；再打开"关于"
 * 面板仍是展开态（展开标志放模块级 devToolsExpanded），滚到底即可继续点其它入口。
 */
import { bundleManager, common } from '@kit.AbilityKit';
import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { display, LengthMetrics, uiMaterial } from '@kit.ArkUI';
import { displaySync } from '@kit.ArkGraphics2D';
import { DictDb } from '../store/DictDb';
import { DictDbState, MetaRow } from '../model/DictTypes';
import { logInfo, logError } from '../common/Logger';
import BuildProfile from 'BuildProfile';

/** 外部仓库链接（通过系统 openLink 拉起浏览器，应用本身保持零权限零网络） */
const LEXIO_REPO_URL = 'https://github.com/GowayLee/lexio';
const ECDICT_REPO_URL = 'https://github.com/skywind3000/ECDICT';

/** 长按结束后短时间内忽略同一次抬手触发的 onClick（ms） */
const LONG_PRESS_CLICK_GUARD_MS = 350;

/** 外链行 @Builder 的单参数对象接口（按引用传参，确保异步词条数变化后 UI 刷新） */
interface AboutLinkRowParams {
  icon: Resource;
  title: Resource;
  subtitle: Resource;
  subtitleEmphasized: boolean;
  url: string;
  accessibility: Resource;
}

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
 * "关于"半模态的 bindSheet 参数（DESIGN §5.5）：初始中等高度、支持上滑展开到大屏
 * （[SheetSize.MEDIUM, SheetSize.LARGE]）+ systemMaterial THICK（不设背景色 / 不加模糊 / 不加阴影）。
 * onDisappear 由宿主把自己的可见性置回 false。
 */
export function aboutSheetOptions(onDisappear: () => void): SheetOptions {
  const options: SheetOptions = {
    detents: [SheetSize.MEDIUM, SheetSize.LARGE],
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
  /** Lexio 应用 MIT 许可全文是否展开 */
  @Local private appLicenseExpanded: boolean = false;
  /** ECDICT 词库 MIT 许可全文是否展开 */
  @Local private dictLicenseExpanded: boolean = false;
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
  /** 底部落款连点计数 / 上次点击时刻（间隔超过 800ms 重置） */
  private devTapCount: number = 0;
  private devTapLastMs: number = 0;
  /** 最近一次长按抬手时刻，用于阻止长按结束后同一次松手误触发 onClick */
  private lastLongPressEndMs: number = 0;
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

  /** 写入系统剪贴板并弹系统材质轻提示（写入剪贴板无需权限；Toast 不设背景色自动继承光感材质） */
  private copyLinkWithToast(url: string): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url);
      pasteboard.getSystemPasteboard().setData(data)
        .then((): void => {
          logInfo(`about_link_copied url=${url}`);
          try {
            this.getUIContext().getPromptAction().showToast({
              message: $r('app.string.about_toast_copied'),
              duration: 1800
            });
          } catch (toastErr) {
            logError(`about_toast_failed ${JSON.stringify(toastErr)}`);
          }
        })
        .catch((err: BusinessError): void => {
          logError(`about_link_copy_failed code=${err.code} message=${err.message}`);
        });
    } catch (err) {
      logError(`about_link_copy_throw ${JSON.stringify(err)}`);
    }
  }

  /** 交由系统浏览器打开外部仓库链接；无浏览器或调用失败时无缝降级为复制链接 */
  private openExternalLink(url: string): void {
    if (Date.now() - this.lastLongPressEndMs < LONG_PRESS_CLICK_GUARD_MS) {
      return;
    }
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      ctx.openLink(url, { appLinkingOnly: false })
        .then((): void => {
          logInfo(`about_link_open url=${url}`);
        })
        .catch((err: BusinessError): void => {
          logError(`about_link_open_failed url=${url} code=${err.code} message=${err.message}`);
          this.copyLinkWithToast(url);
        });
    } catch (err) {
      logError(`about_link_open_throw url=${url} ${JSON.stringify(err)}`);
      this.copyLinkWithToast(url);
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
  sectionLabel(label: Resource) {
    Text(label)
      .fontSize(13)
      .lineHeight(18)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_tertiary'))
      .width('100%')
      .padding({ left: 4, right: 4 })
      .margin({ bottom: 8 })
  }

  @Builder
  licenseExpandedBox(text: Resource) {
    Column() {
      Text(text)
        .fontSize(11)
        .lineHeight(17)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .padding(12)
    .borderRadius(12)
    .backgroundColor($r('sys.color.comp_background_secondary'))
  }

  /** 外链行（开源仓库 / ECDICT 共用）：轻点拉起浏览器，长按或无浏览器自动复制链接 */
  @Builder
  linkRow($$: AboutLinkRowParams) {
    Row() {
      SymbolGlyph($$.icon)
        .fontSize(18)
        .fontColor([$r('sys.color.icon_secondary')])
        .margin({ right: 12 })
      Column() {
        Text($$.title)
          .fontSize(15)
          .lineHeight(20)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_primary'))
        Text($$.subtitle)
          .fontSize(13)
          .lineHeight(18)
          .fontWeight(FontWeight.Regular)
          .fontColor($$.subtitleEmphasized
            ? $r('sys.color.font_emphasize')
            : $r('sys.color.font_secondary'))
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      SymbolGlyph($r('sys.symbol.arrow_right_up_and_square'))
        .fontSize(16)
        .fontColor([$r('sys.color.icon_tertiary')])
        .margin({ left: 8 })
    }
    .width('100%')
    .constraintSize({ minHeight: 60 })
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .alignItems(VerticalAlign.Center)
    .stateStyles({
      normal: {
        .backgroundColor(Color.Transparent)
      },
      pressed: {
        .backgroundColor($r('sys.color.interactive_pressed'))
      }
    })
    .accessibilityText($$.accessibility)
    .onClick((): void => this.openExternalLink($$.url))
    .gesture(
      LongPressGesture({ repeat: false, duration: 400 })
        .onAction((): void => {
          this.lastLongPressEndMs = Date.now();
          this.copyLinkWithToast($$.url);
        })
        .onActionEnd((): void => {
          this.lastLongPressEndMs = Date.now();
        })
    )
  }

  /** 顶部品牌标头：图标 → 名称 → 定位 → 三枚硬核胶囊（版本 / 零权限 / MIT 开源） */
  @Builder
  heroHeader() {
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
        .margin({ top: 14 })
      Text($r('app.string.about_app_desc'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
        .margin({ top: 4 })
      Flex({
        wrap: FlexWrap.Wrap,
        justifyContent: FlexAlign.Center,
        alignItems: ItemAlign.Center,
        space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) }
      }) {
        Text($r('app.string.about_badge_version', this.versionName))
          .fontSize(12)
          .lineHeight(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .backgroundColor($r('sys.color.comp_background_secondary'))
          .constraintSize({ minHeight: 22 })
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(11)
        Text($r('app.string.about_badge_zero_perm'))
          .fontSize(12)
          .lineHeight(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .backgroundColor($r('sys.color.comp_background_secondary'))
          .constraintSize({ minHeight: 22 })
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(11)
        Text($r('app.string.about_badge_open_source'))
          .fontSize(12)
          .lineHeight(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_emphasize'))
          .backgroundColor($r('sys.color.comp_emphasize_secondary'))
          .constraintSize({ minHeight: 22 })
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(11)
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  /** 卡片 1：关于与开源（开发者 / GitHub 开源仓库 / 版权与可展开 MIT 许可） */
  @Builder
  projectCard() {
    Column() {
      this.sectionLabel($r('app.string.about_section_project'))
      Column() {
        // 行 1：开发者（静态展示行，不加按压态；Flex Wrap 保证 3.2x 大字号下完整落行不拆词）
        Row() {
          SymbolGlyph($r('sys.symbol.person'))
            .fontSize(18)
            .fontColor([$r('sys.color.icon_secondary')])
            .margin({ right: 12 })
          Flex({
            wrap: FlexWrap.Wrap,
            justifyContent: FlexAlign.SpaceBetween,
            alignItems: ItemAlign.Center,
            space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(2) }
          }) {
            Text($r('app.string.about_developer_label'))
              .fontSize(15)
              .lineHeight(20)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_primary'))
            Text($r('app.string.about_developer_name'))
              .fontSize(15)
              .lineHeight(20)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
          }
          .layoutWeight(1)
        }
        .width('100%')
        .constraintSize({ minHeight: 52 })
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .alignItems(VerticalAlign.Center)

        Divider().margin({ left: 46, right: 16 })

        // 行 2：开源仓库（轻点拉起浏览器，长按或无浏览器自动复制链接）
        this.linkRow({
          icon: $r('sys.symbol.code'),
          title: $r('app.string.about_repo_label'),
          subtitle: $r('app.string.about_repo_display'),
          subtitleEmphasized: true,
          url: LEXIO_REPO_URL,
          accessibility: $r('app.string.a11y_about_open_repo')
        })

        Divider().margin({ left: 46, right: 16 })

        // 行 3：版权与开源协议（点按展开 / 收起 Lexio MIT 许可全文）
        Row() {
          SymbolGlyph($r('sys.symbol.c_circle'))
            .fontSize(18)
            .fontColor([$r('sys.color.icon_secondary')])
            .margin({ right: 12 })
          Column() {
            Text($r('app.string.about_app_license_label'))
              .fontSize(15)
              .lineHeight(20)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_primary'))
            Text($r('app.string.about_app_license_summary'))
              .fontSize(13)
              .lineHeight(18)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          SymbolGlyph(this.appLicenseExpanded
            ? $r('sys.symbol.chevron_up')
            : $r('sys.symbol.chevron_down'))
            .fontSize(16)
            .fontColor([$r('sys.color.icon_tertiary')])
            .margin({ left: 8 })
        }
        .width('100%')
        .constraintSize({ minHeight: 60 })
        .padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .alignItems(VerticalAlign.Center)
        .stateStyles({
          normal: {
            .backgroundColor(Color.Transparent)
          },
          pressed: {
            .backgroundColor($r('sys.color.interactive_pressed'))
          }
        })
        .accessibilityText($r('app.string.a11y_about_app_license'))
        .onClick((): void => {
          this.appLicenseExpanded = !this.appLicenseExpanded;
        })

        if (this.appLicenseExpanded) {
          Column() {
            this.licenseExpandedBox($r('app.string.about_app_license_full'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 14 })
        }
      }
      .width('100%')
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(20)
      .clip(true)
    }
    .width('100%')
    .margin({ top: 20 })
  }

  /** 卡片 2：词库数据（ECDICT 上游仓库与词条数 / 可展开 ECDICT MIT 全文） */
  @Builder
  dataCard() {
    Column() {
      this.sectionLabel($r('app.string.about_section_data'))
      Column() {
        // 行 1：ECDICT 上游词库与收录数（轻点打开仓库，长按复制）
        this.linkRow({
          icon: $r('sys.symbol.book'),
          title: $r('app.string.about_dict_name'),
          subtitle: this.entriesCount !== ''
            ? $r('app.string.about_dict_repo_with_count', this.entriesCount)
            : $r('app.string.about_dict_repo_only'),
          subtitleEmphasized: false,
          url: ECDICT_REPO_URL,
          accessibility: $r('app.string.a11y_about_open_ecdict')
        })

        Divider().margin({ left: 46, right: 16 })

        // 行 2：词库许可（点按展开 / 收起 ECDICT MIT 许可全文）
        Row() {
          SymbolGlyph($r('sys.symbol.doc_plaintext'))
            .fontSize(18)
            .fontColor([$r('sys.color.icon_secondary')])
            .margin({ right: 12 })
          Column() {
            Text($r('app.string.about_dict_license_label'))
              .fontSize(15)
              .lineHeight(20)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_primary'))
            Text($r('app.string.about_license_line'))
              .fontSize(13)
              .lineHeight(18)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_secondary'))
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          SymbolGlyph(this.dictLicenseExpanded
            ? $r('sys.symbol.chevron_up')
            : $r('sys.symbol.chevron_down'))
            .fontSize(16)
            .fontColor([$r('sys.color.icon_tertiary')])
            .margin({ left: 8 })
        }
        .width('100%')
        .constraintSize({ minHeight: 60 })
        .padding({ left: 16, right: 16, top: 10, bottom: 10 })
        .alignItems(VerticalAlign.Center)
        .stateStyles({
          normal: {
            .backgroundColor(Color.Transparent)
          },
          pressed: {
            .backgroundColor($r('sys.color.interactive_pressed'))
          }
        })
        .accessibilityText($r('app.string.a11y_about_dict_license'))
        .onClick((): void => {
          this.dictLicenseExpanded = !this.dictLicenseExpanded;
        })

        if (this.dictLicenseExpanded) {
          Column() {
            this.licenseExpandedBox($r('app.string.about_license_full'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 14 })
        }
      }
      .width('100%')
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(20)
      .clip(true)
    }
    .width('100%')
    .margin({ top: 18 })
  }

  build() {
    Column() {
      Scroll() {
        Column() {
          this.heroHeader()
          this.projectCard()
          this.dataCard()
          // 底部扉页落款：承载版本与版权署名，同时保持 DEBUG 连点 7 次彩蛋（热区 ≥ 48vp）
          Column() {
            Text($r('app.string.about_footer_copyright', this.versionName))
              .fontSize(12)
              .lineHeight(16)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_tertiary'))
              .textAlign(TextAlign.Center)
            Text($r('app.string.about_footer_colophon'))
              .fontSize(12)
              .lineHeight(16)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_tertiary'))
              .textAlign(TextAlign.Center)
              .margin({ top: 4 })
          }
          .width('100%')
          .constraintSize({ minHeight: 48 })
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .padding({ top: 16, bottom: 28 })
          .onClick((): void => this.onVersionTap())
          if (BuildProfile.DEBUG && this.devToolsVisible) {
            this.devToolsBlock()
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .padding({ left: 20, right: 20, top: 10 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 18 })
  }
}
