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
 * 标题栏右侧：ⓘ（info_circle）直达"关于与数据来源"半模态——内容是 view/AboutSheet，与首页 hero 字标
 * 共用同一组件（2026-12-13 抽出；隐藏开发者工具随面板住在该组件里，版本号连点 7 次，仅 DEBUG）。
* HDS 约束（主控 release 包实测）：菜单项没有图标就不画；只有 1 项时也不生成溢出"更多"图标——
* 所以「关于」必须带图标直接显示，maxCount 保持 1（maxCount 0 会让整个菜单消失）。
 * "关于"半模态：bindSheet 参数见 AboutSheet.aboutSheetOptions（detents [MEDIUM] + systemMaterial THICK）。
 *
 * 未收录态：hero 照常显示被点的词，其下 16 显示居左的 未收录「xxx」（DESIGN §4.6）。
 * 点英文释义里的词：detail_word_click 日志 + 压栈新详情；栈深达 32 改 replace（不让栈爆掉）。
 *
 * 调试入口：--ps detailWord <word>（Index 冷启动后压栈详情页）、--ps compact 1（compact 渲染正文）。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  BlurStrategy, HdsNavDestination, HdsNavDestinationTitleMode,
  HdsNavigationBadgeIconOptions, HdsNavigationMenuContentOptions, ScrollEffectType
} from '@kit.UIDesignKit';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, EntryView, LookupResult } from '../model/DictTypes';
import { logInfo, logError } from '../common/Logger';
import { WordEntryView } from '../view/WordEntryView';
import { AboutSheet, aboutSheetOptions } from '../view/AboutSheet';
import BuildProfile from 'BuildProfile';

/** 英文释义点词压栈的最大深度：达到后改 replace（任务书 §8） */
const MAX_STACK_DEPTH = 32;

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
  /** "关于"半模态可见性（内容见 view/AboutSheet，与首页 hero 字标共用） */
  @Local aboutVisible: boolean = false;
  /** detail_ready_ms 计时起点（aboutToAppear 进入时刻） */
  private startMs: number = 0;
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
    // --ps devTools 1（展开"关于"里的开发者工具面板）由 AboutSheet 自己消费
    const db = DictDb.getInstance();
    this.dbListener = (state: DictDbState) => {
      this.dbState = state;
      if (state === DictDbState.READY) {
        this.load();
      }
    };
    db.subscribe(this.dbListener);
    this.dbState = db.getState();
    if (db.getState() === DictDbState.READY) {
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

  // ===== "关于"半模态 =====

  /** 面板内容与首页 hero 字标共用 view/AboutSheet（DESIGN §5.5），参数见 aboutSheetOptions */
  @Builder
  aboutBuilder() {
    AboutSheet()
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
      .bindSheet(this.aboutVisible!!, this.aboutBuilder(),
        aboutSheetOptions((): void => {
          this.aboutVisible = false;
        }))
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
