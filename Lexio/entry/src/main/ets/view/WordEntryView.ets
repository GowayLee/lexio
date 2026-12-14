/**
 * 词条正文视图（DESIGN §4.5 / §4.6 / §4.7 / §5.2）：hero 词目 → 音标 → 标签行 →（词形回退提示条）
 * → 中文释义分区 → 英文释义分区 → 词形变化分区。
 *
 * 不依赖任何导航容器（详情页与分享页共用），点击英文释义里的词经 @Event onWordClick 上抛。
 * compact 只改数值：词目 24/30、音标 14/19、卡内边距 12/10、圆角 16、释义 15/22（DESIGN §5.4）。
 * 分区标题规则：中文释义 / 英文释义两个标题仅在中英释义同时存在时显示；词形变化标题只要 forms 非空就显示。
 */
import { DefCard, EntryView, FormItem } from '../model/DictTypes';
import { DefToken, splitDefTokens, squashSpaces, wrapPhonetic } from '../text/DictParse';
import { TagRow } from './TagRow';

/** 无标题分区（中英只有一块时）的卡片组上边距（vp，与有标题分区节奏一致） */
const UNTITLED_SECTION_TOP_VP = 16;

@ComponentV2
export struct WordEntryView {
  /** 词条视图数据（DictRepository.toEntryView 产物） */
  @Param view: EntryView | null = null;
  /** 紧凑模式（分享页用）：只改字号 / 边距 / 圆角数值 */
  @Param compact: boolean = false;
  /** 英文释义里的词是否可点（默认 true；分享页传 false：嵌入页不能跳转，词按普通片段渲染，DESIGN §5.4） */
  @Param clickableWords: boolean = true;
  /** 英文释义里的词被点击（上抛给外层压栈新详情） */
  @Event onWordClick: (word: string) => void = () => {};

  @Computed private get displayPhonetic(): string {
    return this.view !== null ? wrapPhonetic(this.view.entry.phonetic) : '';
  }

  /** 词形回退提示条文案：ran 是 run 的过去式；多值类型「过去式 / 过去分词」；类型为空「ran 的原形是 run」 */
  private formOfHintText(): ResourceStr {
    const f = this.view !== null ? this.view.formOf : null;
    if (f === null) {
      return '';
    }
    if (f.kind === '') {
      return $r('app.string.detail_form_of_no_kind', f.form, f.lemma);
    }
    return $r('app.string.detail_form_of_with_kind', f.form, f.lemma, f.kind.split('/').join(' / '));
  }

  /** 三块内容是否全空（全空时显示「该词条暂无释义」） */
  private isAllEmpty(): boolean {
    if (this.view === null) {
      return true;
    }
    return this.view.zhCards.length === 0 && this.view.enCards.length === 0 && this.view.forms.length === 0;
  }

  /** 标签行是否有内容（与 TagRow 的渲染条件一致） */
  private hasTagRow(): boolean {
    if (this.view === null) {
      return false;
    }
    return this.view.entry.collins > 0 || this.view.entry.oxford === 1 || this.view.tags.length > 0;
  }

  /** 中文释义 / 英文释义分区标题只在两块同时存在时显示（DESIGN §5.2） */
  private hasBothDefSections(): boolean {
    return this.view !== null && this.view.zhCards.length > 0 && this.view.enCards.length > 0;
  }

  /** 中文 / 英文释义卡（写法照 DevCardCompare.cardB 自绘；英文卡正文逐词切 Span 可点） */
  @Builder
  defCard(card: DefCard, isEn: boolean) {
    Column() {
      Row({ space: 8 }) {
        if (card.pos !== '') {
          Text(card.pos)
            .fontSize(14)
            .lineHeight(19)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .constraintSize({ minWidth: 36 })
            .textAlign(TextAlign.Start)
        }
        Column({ space: 4 }) {
          if (isEn) {
            ForEach(card.lines, (line: string, idx: number) => {
              this.enLine(line)
            }, (line: string, idx: number) => `en_${idx}_${line}`)
          } else {
            ForEach(card.lines, (line: string, idx: number) => {
              // squashSpaces 只在渲染前压连续空白（显示层）；key 仍用原文，不影响比对
              Text(squashSpaces(line))
                .fontSize(this.compact ? 15 : 16)
                .lineHeight(this.compact ? 22 : 24)
                .fontWeight(FontWeight.Regular)
                .fontColor($r('sys.color.font_primary'))
                .copyOption(CopyOptions.LocalDevice)
            }, (line: string, idx: number) => `zh_${idx}_${line}`)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .borderRadius(this.compact ? 16 : 20)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .padding(this.compact
      ? { left: 12, right: 12, top: 10, bottom: 10 }
      : { left: 16, right: 16, top: 12, bottom: 12 })
  }

  /** 英文释义一行：按切词结果拼 Span；可点词品牌色 + onClick 上抛；整行保留复制。
   *  实测坑（见 D2 记录）：ForEach 的 key 若只按内容生成，所有空格片段 key 相同会被去重，
   *  必须把 idx 拼进 key，否则除第一个外所有空格消失。
   *  clickableWords=false（分享页）时词不加色、不加点击、不加无障碍文本，全部按普通片段渲染。 */
  @Builder
  enLine(line: string) {
    Text() {
      ForEach(splitDefTokens(line), (t: DefToken) => {
        if (t.word && this.clickableWords) {
          Span(t.text)
            .fontColor($r('sys.color.font_emphasize'))
            .fontWeight(FontWeight.Regular)
            .accessibilityText($r('app.string.a11y_query_word', t.text))
            .onClick(() => this.onWordClick(t.text))
        } else {
          Span(t.text)
            .fontColor($r('sys.color.font_primary'))
        }
      }, (t: DefToken, idx: number) => `${idx}_${t.word ? 'w' : 'p'}_${t.text}`)
    }
    .fontSize(this.compact ? 15 : 16)
    .lineHeight(this.compact ? 22 : 24)
    .fontWeight(FontWeight.Regular)
    .copyOption(CopyOptions.LocalDevice)
  }

  /** 词形变化卡：一张卡，每条一行（类型 + 词形），词形不可点（DESIGN §4.5） */
  @Builder
  formsCard(forms: FormItem[]) {
    Column() {
      Column({ space: 4 }) {
        ForEach(forms, (f: FormItem, idx: number) => {
          Row({ space: 8 }) {
            Text(f.kind)
              .fontSize(14)
              .lineHeight(19)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_secondary'))
              .constraintSize({ minWidth: 36 })
              .textAlign(TextAlign.Start)
            Text(squashSpaces(f.word))
              .fontSize(this.compact ? 15 : 16)
              .lineHeight(this.compact ? 22 : 24)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_primary'))
              .layoutWeight(1)
              .copyOption(CopyOptions.LocalDevice)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }, (f: FormItem, idx: number) => `form_${idx}_${f.kind}_${f.word}`)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .borderRadius(this.compact ? 16 : 20)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .padding(this.compact
      ? { left: 12, right: 12, top: 10, bottom: 10 }
      : { left: 16, right: 16, top: 12, bottom: 12 })
  }

  /** 分区标题：14/19 Medium 二级色，上 16 下 8（DESIGN §2.3） */
  @Builder
  sectionTitle(res: Resource) {
    Text(res)
      .fontSize(14)
      .lineHeight(19)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_secondary'))
      .width('100%')
      .margin({ top: 16, bottom: 8 })
  }

  build() {
    Column() {
      if (this.view !== null) {
        // hero 词目：30/36 Bold，超长缩到 22、最多 2 行（DESIGN §2.5 / §5.2）；compact 24/30。
        // 自适应缩字：本 SDK 无 adjustsFontSizeToFit，min/maxFontSize + maxLines（默认 MAX_LINES_FIRST）即生效
        Text(this.view.entry.word)
          .fontSize(this.compact ? 24 : 30)
          .lineHeight(this.compact ? 30 : 36)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .minFontSize(22)
          .maxFontSize(this.compact ? 24 : 30)
          .maxLines(2)
          .accessibilityText(this.view.entry.word)

        // 音标：16/22 Regular 二级色（compact 14/19），空串不渲染
        if (this.displayPhonetic !== '') {
          Text(this.displayPhonetic)
            .fontSize(this.compact ? 14 : 16)
            .lineHeight(this.compact ? 19 : 22)
            .fontWeight(FontWeight.Regular)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
            .margin({ top: 4 })
        }

        // 标签行（DESIGN §4.4）：三者都没有时整行不渲染，外边距也要跟着归零
        // （自定义组件 build 为空时节点仍在，固定 margin 会让无标签词条多出 8vp 空隙——主控 dumpLayout 实测）
        TagRow({
          collins: this.view.entry.collins,
          oxford: this.view.entry.oxford,
          tags: this.view.tags
        })
          .margin({ top: this.hasTagRow() ? 8 : 0 })

        // 词形回退提示条（DESIGN §4.7）：宽度随内容，不拉伸
        if (this.view.formOf !== null) {
          Row({ space: 8 }) {
            SymbolGlyph($r('sys.symbol.info_circle'))
              .fontSize(16)
              .fontColor([$r('sys.color.icon_secondary')])
            Text(this.formOfHintText())
              .fontSize(14)
              .lineHeight(20)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_secondary'))
          }
          .alignItems(VerticalAlign.Center)
          .backgroundColor($r('sys.color.comp_background_gray'))
          .borderRadius(12)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .margin({ top: 12 })
        }

        if (this.isAllEmpty()) {
          // 三块全空：hero 块下方 16 显示（DESIGN §4.6）
          Text($r('app.string.detail_no_definition'))
            .fontSize(14)
            .lineHeight(20)
            .fontWeight(FontWeight.Regular)
            .fontColor($r('sys.color.font_secondary'))
            .width('100%')
            .margin({ top: 16 })
        } else {
          // 中文释义分区 → 英文释义分区 → 词形变化分区；哪块没有就不占位、不出标题
          if (this.view.zhCards.length > 0) {
            if (this.hasBothDefSections()) {
              this.sectionTitle($r('app.string.detail_section_zh'))
            }
            Column({ space: 8 }) {
              ForEach(this.view.zhCards, (card: DefCard, idx: number) => {
                this.defCard(card, false)
              }, (card: DefCard, idx: number) => `zc_${idx}_${card.pos}`)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .margin({ top: this.hasBothDefSections() ? 0 : UNTITLED_SECTION_TOP_VP })
          }
          if (this.view.enCards.length > 0) {
            if (this.hasBothDefSections()) {
              this.sectionTitle($r('app.string.detail_section_en'))
            }
            Column({ space: 8 }) {
              ForEach(this.view.enCards, (card: DefCard, idx: number) => {
                this.defCard(card, true)
              }, (card: DefCard, idx: number) => `ec_${idx}_${card.pos}`)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .margin({ top: this.hasBothDefSections() ? 0 : UNTITLED_SECTION_TOP_VP })
          }
          if (this.view.forms.length > 0) {
            this.sectionTitle($r('app.string.detail_section_forms'))
            this.formsCard(this.view.forms)
          }
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    // 内容短于视口时 Scroll 会把子组件垂直居中（实测行为），minHeight 100% 保证顶格起排
    .constraintSize({ minHeight: '100%' })
    .padding({ left: 16, right: 16, top: 12, bottom: 32 })
  }
}
