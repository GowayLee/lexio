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
import { LengthMetrics, uiMaterial } from '@kit.ArkUI';
import { DictDb } from '../store/DictDb';
import { DictDbState, MetaRow } from '../model/DictTypes';
import { formatError, logInfo, logError } from '../common/Logger';
import { DEBUG_KEY_DEV_TOOLS } from '../common/DebugConfig';
import { DevToolsPanel } from './DevToolsPanel';
import BuildProfile from 'BuildProfile';

/** 外部仓库链接（通过系统 openLink 拉起浏览器，应用本身保持零权限零网络） */
const LEXIO_REPO_URL = 'https://github.com/GowayLee/lexio';
const ECDICT_REPO_URL = 'https://github.com/skywind3000/ECDICT';

/** 长按识别时长（ms） */
const LONG_PRESS_DURATION_MS = 400;
/** 长按结束后短时间内忽略同一次抬手触发的 onClick（ms） */
const LONG_PRESS_CLICK_GUARD_MS = 350;
/** 复制成功 Toast 显示时长（ms） */
const COPY_TOAST_DURATION_MS = 1800;
/** 底部落款连点解锁开发者工具的时间窗（ms）与目标次数 */
const VERSION_TAP_WINDOW_MS = 800;
const VERSION_TAP_TARGET = 7;

/** 外链行 @Builder 的单参数对象接口（按引用传参，确保异步词条数变化后 UI 刷新） */
interface AboutLinkRowParams {
  icon: Resource;
  title: Resource;
  subtitle: Resource;
  subtitleEmphasized: boolean;
  url: string;
  accessibility: Resource;
}

/** 可展开许可行 @Builder 的单参数对象接口（按引用传参，确保展开态刷新） */
interface AboutLicenseRowParams {
  icon: Resource;
  title: Resource;
  summary: Resource;
  fullText: Resource;
  expanded: boolean;
  accessibility: Resource;
  onToggle: () => void;
}

/** 顶部徽章胶囊 @Builder 的单参数对象接口 */
interface AboutBadgeParams {
  label: Resource;
  emphasized: boolean;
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
  /** 底部落款连点计数 / 上次点击时刻（间隔超过 800ms 重置） */
  private devTapCount: number = 0;
  private devTapLastMs: number = 0;
  /** 最近一次长按抬手时刻，用于阻止长按结束后同一次松手误触发 onClick */
  private lastLongPressEndMs: number = 0;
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
    if (BuildProfile.DEBUG && AppStorage.get<string>(DEBUG_KEY_DEV_TOOLS) === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_DEV_TOOLS, '');
      this.devToolsVisible = true;
      devToolsExpanded = true;
      logInfo('dev_tools_open via_param');
    }
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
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
          logError(`about_version_failed ${formatError(err)}`);
        });
    } catch (e) {
      logError(`about_version_throw ${formatError(e)}`);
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
              duration: COPY_TOAST_DURATION_MS
            });
          } catch (toastErr) {
            logError(`about_toast_failed ${formatError(toastErr)}`);
          }
        })
        .catch((err: BusinessError): void => {
          logError(`about_link_copy_failed ${formatError(err)}`);
        });
    } catch (err) {
      logError(`about_link_copy_throw ${formatError(err)}`);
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
          logError(`about_link_open_failed url=${url} ${formatError(err)}`);
          this.copyLinkWithToast(url);
        });
    } catch (err) {
      logError(`about_link_open_throw url=${url} ${formatError(err)}`);
      this.copyLinkWithToast(url);
    }
  }

  /** 底部落款连点：800ms 内连续 7 次展开/收起开发者工具；release 构建直接忽略 */
  private onVersionTap(): void {
    if (!BuildProfile.DEBUG) {
      return;
    }
    const now = Date.now();
    if (now - this.devTapLastMs > VERSION_TAP_WINDOW_MS) {
      this.devTapCount = 0;
    }
    this.devTapLastMs = now;
    this.devTapCount++;
    logInfo(`dev_tools_tap count=${this.devTapCount}`);
    if (this.devTapCount >= VERSION_TAP_TARGET) {
      this.devTapCount = 0;
      this.devToolsVisible = !this.devToolsVisible;
      devToolsExpanded = this.devToolsVisible;
      if (this.devToolsVisible) {
        logInfo('dev_tools_open');
      }
    }
  }

  @Builder
  badgePill($$: AboutBadgeParams) {
    Text($$.label)
      .fontSize(12)
      .lineHeight(16)
      .fontWeight(FontWeight.Medium)
      .fontColor($$.emphasized ? $r('sys.color.font_emphasize') : $r('sys.color.font_secondary'))
      .backgroundColor($$.emphasized
        ? $r('sys.color.comp_emphasize_secondary')
        : $r('sys.color.comp_background_secondary'))
      .constraintSize({ minHeight: 22 })
      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
      .borderRadius(11)
  }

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

  /** 可折叠许可行（Lexio 许可 / ECDICT 词库许可共用） */
  @Builder
  licenseRow($$: AboutLicenseRowParams) {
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
        Text($$.summary)
          .fontSize(13)
          .lineHeight(18)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      SymbolGlyph($$.expanded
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
    .accessibilityText($$.accessibility)
    .onClick((): void => $$.onToggle())

    if ($$.expanded) {
      Column() {
        this.licenseExpandedBox($$.fullText)
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 14 })
    }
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
      LongPressGesture({ repeat: false, duration: LONG_PRESS_DURATION_MS })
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
        this.badgePill({
          label: $r('app.string.about_badge_version', this.versionName),
          emphasized: false
        })
        this.badgePill({
          label: $r('app.string.about_badge_zero_perm'),
          emphasized: false
        })
        this.badgePill({
          label: $r('app.string.about_badge_open_source'),
          emphasized: true
        })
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
        this.licenseRow({
          icon: $r('sys.symbol.c_circle'),
          title: $r('app.string.about_app_license_label'),
          summary: $r('app.string.about_app_license_summary'),
          fullText: $r('app.string.about_app_license_full'),
          expanded: this.appLicenseExpanded,
          accessibility: $r('app.string.a11y_about_app_license'),
          onToggle: (): void => {
            this.appLicenseExpanded = !this.appLicenseExpanded;
          }
        })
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
        this.licenseRow({
          icon: $r('sys.symbol.doc_plaintext'),
          title: $r('app.string.about_dict_license_label'),
          summary: $r('app.string.about_license_line'),
          fullText: $r('app.string.about_license_full'),
          expanded: this.dictLicenseExpanded,
          accessibility: $r('app.string.a11y_about_dict_license'),
          onToggle: (): void => {
            this.dictLicenseExpanded = !this.dictLicenseExpanded;
          }
        })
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
            DevToolsPanel()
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
