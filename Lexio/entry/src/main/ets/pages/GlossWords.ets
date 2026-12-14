/**
 * 中文候选页（DESIGN §5.3）：某中文词的英文候选列表。
 *
 * HdsNavDestination 壳：titleMode MINI、mainTitle = 被查询的中文词；标题栏用官方原生渐变雾幕
 * （GRADIENT_BLUR，与首页 / 详情页同一套）+ avoidLayoutSafeArea 避让状态栏；
 * ignoreLayoutSafeArea([SYSTEM],[TOP,BOTTOM])：候选块上沿落在雾幕羽化带外沿、块体铺到屏幕物理底边。
 * 业务内容（数据加载、行渲染）不依赖导航容器，便于以后回退原生 Navigation。
 *
 * 数据：DictRepository.glossCandidates(term)，最多 12 行；无候选时顶部对齐显示 未收录「词」。
 * 行点击：gloss_open_word 日志 + pushPathByName('WordDetail', word) 进详情页（pathStack 由首页传入）。
 * 系统返回键 / 标题栏返回按钮弹栈（默认行为，不拦截）。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  BlurStrategy, HdsNavDestination, HdsNavDestinationTitleMode, ScrollEffectType
} from '@kit.UIDesignKit';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, Suggestion } from '../model/DictTypes';
import { formatError, logInfo, logError } from '../common/Logger';
import { SuggestionRow } from '../view/SuggestionRow';
import {
  dbPreparingView, FOG_BLUR_RADIUS, FOG_MASK_EXTRA_VP, HINT_TOP_MARGIN, LIST_BOTTOM_SPACER_VP
} from '../view/PageChrome';

@ComponentV2
export struct GlossWords {
  /** 被查询的中文词（首页 pushPathByName 经路由参数传入） */
  @Param term: string = '';
  /** 导航栈（首页传入；行点击压栈详情页用） */
  @Param pathStack: NavPathStack = new NavPathStack();
  /** 英文候选行（Q3，≤12） */
  @Local rows: Suggestion[] = [];
  /** 候选查询是否已返回（区分"正在查询"与"未收录"，避免首帧闪现未收录文案） */
  @Local isLoaded: boolean = false;
  /** 词库状态（首页已 ensureReady，这里兜底订阅） */
  @Local dbState: DictDbState = DictDb.getInstance().getState();
  private listScroller: Scroller = new Scroller();
  private dbListener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    const db = DictDb.getInstance();
    this.dbListener = (state: DictDbState) => {
      this.dbState = state;
      if (state === DictDbState.READY) {
        this.load();
      }
    };
    db.subscribe(this.dbListener);
    if (db.getState() === DictDbState.READY) {
      this.load();
    } else {
      // 正常从首页进入时词库已就绪；兜底触发一次准备
      const ctx = this.getUIContext().getHostContext() as common.Context;
      db.ensureReady(ctx).catch((err: BusinessError) => {
        logError(`gloss_ensure_ready_error ${formatError(err)}`);
      });
    }
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
  }

  private load(): void {
    DictRepository.getInstance().glossCandidates(this.term).then((rows: Suggestion[]) => {
      this.rows = rows;
      this.isLoaded = true;
    }).catch((err: BusinessError) => {
      this.isLoaded = true;
      logError(`gloss_candidates_failed ${formatError(err)}`);
    });
  }

  /** 行点击：打日志并压栈详情页 */
  private openWord(word: string): void {
    logInfo(`gloss_open_word word=${word}`);
    this.pathStack.pushPathByName('WordDetail', word);
  }

  private isDbBusy(): boolean {
    return this.dbState === DictDbState.NOT_READY || this.dbState === DictDbState.PREPARING;
  }

  /** 未收录「term」（DESIGN §4.6 / §5.3） */
  @Builder
  notFoundState() {
    Column() {
      Text() {
        Span($r('app.string.home_not_found_prefix'))
          .fontColor($r('sys.color.font_secondary'))
        Span(this.term)
          .fontColor($r('sys.color.font_primary'))
          .fontWeight(FontWeight.Medium)
        Span($r('app.string.home_not_found_suffix'))
          .fontColor($r('sys.color.font_secondary'))
      }
      .fontSize(14)
      .lineHeight(20)
      .fontWeight(FontWeight.Regular)
    }
    .width('100%')
    .margin({ top: HINT_TOP_MARGIN })
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    HdsNavDestination() {
      if (this.isDbBusy()) {
        // FAILED 从首页不可达（首页失败态先拦截），按无候选处理
        Column() {
          dbPreparingView()
        }
        .width('100%')
        .margin({ top: HINT_TOP_MARGIN })
      } else if (!this.isLoaded) {
        Column()
          .width('100%')
          .height('100%')
      } else if (this.rows.length === 0) {
        this.notFoundState()
      } else {
        List({ scroller: this.listScroller }) {
          // 顶部留白 = 蒙层延伸高度：候选块上沿正好落在雾幕羽化带外沿（底边），块体铺到屏幕底边。
          // 必须做成滚动内容里的第一个空 item（List.padding 是视口内缩，内容滚不到标题栏下面）
          ListItem() {
            Column()
              .width('100%')
              .height(FOG_MASK_EXTRA_VP)
          }
          ForEach(this.rows, (s: Suggestion, idx: number) => {
            ListItem() {
              SuggestionRow({
                word: s.word,
                phonetic: s.phonetic,
                gloss: s.gloss,
                showDivider: idx < this.rows.length - 1,
                onTap: (): void => this.openWord(s.word)
              })
            }
          }, (s: Suggestion) => s.word)
          // 末尾滚动留白：视口不做 padding 内缩（List.padding 是视口裁剪），块体一路铺到屏幕物理底边
          ListItem() {
            Column().width('100%').height(LIST_BOTTOM_SPACER_VP)
          }
        }
        .width('100%')
        .height('100%')
        .clip(false)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .titleBar({
      enableComponentSafeArea: true,
      avoidLayoutSafeArea: true,
      content: {
        title: { mainTitle: this.term }
      },
      style: {
        // 与首页 / 详情页同一套官方原生渐变模糊（DESIGN §4.1 v1.2）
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
            titleStyle: {
              mainTitleColor: $r('sys.color.font_primary')
            },
            // 雾幕是浅色薄雾，默认白色图标在浅色模式下会被洗掉——显式给主色图标 + 灰底圆
            backIconStyle: {
              backgroundColor: $r('sys.color.comp_background_gray'),
              iconColor: $r('sys.color.icon_primary')
            }
          }
        },
        blurStrategy: BlurStrategy.ENABLE
      }
    })
    .titleMode(HdsNavDestinationTitleMode.MINI)
    .bindToScrollable([this.listScroller])
    // 顶：内容从屏幕顶开始（被雾幕盖住）；底：候选列表铺到屏幕物理底边（导航条只作悬浮指示条压在上面）
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .backgroundColor($r('sys.color.background_primary'))
  }
}
