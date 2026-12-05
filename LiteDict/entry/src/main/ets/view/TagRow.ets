/**
 * 标签胶囊行（DESIGN §4.4）：柯林斯星 + 考试标签 + 牛津 3000。
 *
 * 主控裁定：直接用 Flex(Wrap) + Text 实现，不用 ChipGroupV2（非交互紧凑信息标签需要 20 高的胶囊，
 * 系统 Chip 组件的尺寸与选择态不合适；手册 §5.1 允许此回退）。
 *
 * 顺序：星（collins 次，星间距 2，0 不渲染）→ 考试标签胶囊（toEntryView 已按固定顺序产出）→ 牛津 3000。
 * 全部不可点、无按压态；三者都没有时整行不渲染、不占位。
 */
import { LengthMetrics } from '@kit.ArkUI';
import { ExamTag } from '../model/DictTypes';

@ComponentV2
export struct TagRow {
  /** 柯林斯星级 0–5 */
  @Param collins: number = 0;
  /** 牛津 3000 标记 0/1 */
  @Param oxford: number = 0;
  /** 考试标签（parseTags 已按 zk gk cet4 cet6 ky ielts toefl gre 固定顺序产出） */
  @Param tags: ExamTag[] = [];

  /** 星索引数组（0..collins-1），给 ForEach 用 */
  private starIndexes(): number[] {
    const arr: number[] = [];
    for (let i = 0; i < this.collins; i++) {
      arr.push(i);
    }
    return arr;
  }

  build() {
    if (this.collins > 0 || this.oxford === 1 || this.tags.length > 0) {
      Flex({
        wrap: FlexWrap.Wrap,
        alignItems: ItemAlign.Center,
        space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) }
      }) {
        // 柯林斯星：star_fill 14 warning，重复 collins 次，间距 2（DESIGN §2.4）
        if (this.collins > 0) {
          Row({ space: 2 }) {
            ForEach(this.starIndexes(), (i: number) => {
              SymbolGlyph($r('sys.symbol.star_fill'))
                .fontSize(14)
                .fontColor([$r('sys.color.warning')])
            }, (i: number) => `star_${i}`)
          }
          .alignItems(VerticalAlign.Center)
          .constraintSize({ minHeight: 20 })
        }
        // 考试标签胶囊：底 comp_background_secondary，字 font_secondary
        ForEach(this.tags, (t: ExamTag) => {
          Text(t.label)
            .fontSize(12)
            .lineHeight(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .backgroundColor($r('sys.color.comp_background_secondary'))
            .constraintSize({ minHeight: 20 })
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(10)
        }, (t: ExamTag) => `tag_${t.code}`)
        // 牛津 3000：底 comp_emphasize_secondary，字 font_emphasize（品牌浅底唯一使用处）
        if (this.oxford === 1) {
          Text($r('app.string.tag_oxford_3000'))
            .fontSize(12)
            .lineHeight(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_emphasize'))
            .backgroundColor($r('sys.color.comp_emphasize_secondary'))
            .constraintSize({ minHeight: 20 })
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(10)
        }
      }
      .width('100%')
    }
  }
}
