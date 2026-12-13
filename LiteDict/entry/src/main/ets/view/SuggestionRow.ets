/**
 * 联想行 / 候选行（DESIGN §4.2）与中文词行（DESIGN §4.3）。
 *
 * 纯展示组件：不依赖导航容器（详情页、分享页以后复用），点击经 @Event 上抛。
 * 数值全部来自 DESIGN §2 / §4.2 / §4.3，不引用 sys.float 字号资源。
 */
import { squashSpaces, wrapPhonetic } from '../text/DictParse';

/** 判定列表行滑动取消按压态的位移阈值（vp） */
const PRESS_CANCEL_MOVE_VP = 6;

@ComponentV2
export struct SuggestionRow {
  /** 词目（库内原文，大小写混存） */
  @Param word: string = '';
  /** 库内裸音标（展示时经 wrapPhonetic 包 /…/；空串不渲染） */
  @Param phonetic: string = '';
  /** 一行释义（8.6；空串则行 2 不渲染） */
  @Param gloss: string = '';
  /** 是否画底部分隔线（最后一行不画） */
  @Param showDivider: boolean = true;
  /** 点击上抛 */
  @Event onTap: () => void;
  /** 按压态自己管：stateStyles 的 pressed 在列表拖动滚动后收不到 Up/Cancel，会留下多行高亮残留 */
  @Local private pressed: boolean = false;
  private downX: number = 0;
  private downY: number = 0;
  /** 显示层压缩连续空白，避免各页面重复调用或遗漏 */
  @Computed private get displayGloss(): string {
    return squashSpaces(this.gloss);
  }

  /** 按下高亮、抬起/取消/明显位移（滚动）立即熄灭 */
  private onRowTouch(e: TouchEvent): void {
    if (e.type === TouchType.Down) {
      const t = e.touches.length > 0 ? e.touches[0] : null;
      this.downX = t !== null ? t.x : 0;
      this.downY = t !== null ? t.y : 0;
      this.pressed = true;
    } else if (e.type === TouchType.Move) {
      const t = e.touches.length > 0 ? e.touches[0] : null;
      if (t !== null && (Math.abs(t.x - this.downX) > PRESS_CANCEL_MOVE_VP
        || Math.abs(t.y - this.downY) > PRESS_CANCEL_MOVE_VP)) {
        this.pressed = false;
      }
    } else {
      this.pressed = false;
    }
  }

  build() {
    Column() {
      // 行主体：minHeight 64、内容垂直居中、左右 16；通栏无圆角按压态
      Column() {
        Row() {
          Text(this.word)
            .fontSize(18)
            .lineHeight(24)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(1)
          Text(wrapPhonetic(this.phonetic))
            .fontSize(14)
            .lineHeight(19)
            .fontWeight(FontWeight.Regular)
            .fontColor($r('sys.color.font_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .flexShrink(2)
            .margin({ left: 8 })
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(VerticalAlign.Center)

        if (this.displayGloss !== '') {
          Text(this.displayGloss)
            .fontSize(14)
            .lineHeight(19)
            .fontWeight(FontWeight.Regular)
            .fontColor($r('sys.color.font_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
      }
      .width('100%')
      .constraintSize({ minHeight: 64 })
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Start)
      // 无障碍：整行朗读「词目，释义」（无释义时只读词目）
      .accessibilityText(this.displayGloss !== '' ? `${this.word}，${this.displayGloss}` : this.word)
      .backgroundColor(this.pressed ? $r('sys.color.interactive_pressed') : Color.Transparent)
      .onTouch((e: TouchEvent) => this.onRowTouch(e))
      .onClick(() => this.onTap())

      if (this.showDivider) {
        // 本 SDK Divider 无 startMargin/endMargin（已移除），用通用 margin 内缩 16，视觉效果等价
        Divider()
          .margin({ left: 16, right: 16 })
      }
    }
    .width('100%')
  }
}

/**
 * 中文词行（DESIGN §4.3）：高 48，词 18/24 Medium 一级色，行尾 chevron_right 16 icon_tertiary。
 */
@ComponentV2
export struct GlossTermRow {
  /** 中文词（如 数据库） */
  @Param term: string = '';
  /** 是否画底部分隔线（最后一行不画） */
  @Param showDivider: boolean = true;
  /** 点击上抛 */
  @Event onTap: () => void;
  /** 按压态自己管（同 SuggestionRow：避免拖动滚动后高亮残留） */
  @Local private pressed: boolean = false;
  private downX: number = 0;
  private downY: number = 0;

  /** 按下高亮、抬起/取消/明显位移（滚动）立即熄灭 */
  private onRowTouch(e: TouchEvent): void {
    if (e.type === TouchType.Down) {
      const t = e.touches.length > 0 ? e.touches[0] : null;
      this.downX = t !== null ? t.x : 0;
      this.downY = t !== null ? t.y : 0;
      this.pressed = true;
    } else if (e.type === TouchType.Move) {
      const t = e.touches.length > 0 ? e.touches[0] : null;
      if (t !== null && (Math.abs(t.x - this.downX) > PRESS_CANCEL_MOVE_VP
        || Math.abs(t.y - this.downY) > PRESS_CANCEL_MOVE_VP)) {
        this.pressed = false;
      }
    } else {
      this.pressed = false;
    }
  }

  build() {
    Column() {
      Row() {
        Text(this.term)
          .fontSize(18)
          .lineHeight(24)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(16)
          .fontColor([$r('sys.color.icon_tertiary')])
          .margin({ left: 8 })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
      // 无障碍：整行朗读中文词（chevron_right 为装饰图标不进朗读）
      .accessibilityText(this.term)
      .backgroundColor(this.pressed ? $r('sys.color.interactive_pressed') : Color.Transparent)
      .onTouch((e: TouchEvent) => this.onRowTouch(e))
      .onClick(() => this.onTap())

      if (this.showDivider) {
        // 本 SDK Divider 无 startMargin/endMargin（已移除），用通用 margin 内缩 16，视觉效果等价
        Divider()
          .margin({ left: 16, right: 16 })
      }
    }
    .width('100%')
  }
}
