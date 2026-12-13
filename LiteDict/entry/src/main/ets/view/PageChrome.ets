/**
 * 跨页面共享的视觉常量与词库加载状态组件（首页 / 详情页 / 中文候选页共用，DESIGN §4.1 / §4.6）。
 */

/** 标题栏渐变模糊蒙层向下延伸高度（vp）：内容上沿落于雾幕羽化带外沿 */
export const FOG_MASK_EXTRA_VP = 40;

/** 标题栏渐变模糊半径（0–128） */
export const FOG_BLUR_RADIUS = 60;

/** 空态 / 提示块距离锚点的上边距（vp，DESIGN §4.6） */
export const HINT_TOP_MARGIN = 64;

/** 列表末尾滚动留白高度（vp；视口不做 padding 内缩，保证列表铺到物理底边） */
export const LIST_BOTTOM_SPACER_VP = 32;

/** 词库准备中提示块（纯展示 @Builder，避免无状态自定义组件开销）：LoadingProgress 20 → 8 → 文案 14/20 二级色 */
@Builder
export function dbPreparingView() {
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
}

/** 词库加载失败提示块（纯展示 @Builder）：文案 + 重试按钮 */
@Builder
export function dbFailedView(onRetry: () => void) {
  Column() {
    Text($r('app.string.home_db_failed'))
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('sys.color.font_secondary'))
    Button($r('app.string.home_retry'))
      .height(40)
      .constraintSize({ minWidth: 96 })
      .margin({ top: 12 })
      .onClick((): void => onRetry())
  }
  .width('100%')
  .alignItems(HorizontalAlign.Center)
}
