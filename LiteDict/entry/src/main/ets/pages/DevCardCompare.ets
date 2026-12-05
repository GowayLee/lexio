/**
 * 释义卡对比页（仅 debug；DESIGN §4.5 的 A2 实拍任务）。
 *
 * 目的：用真实数据把"释义卡"的两种做法实拍出来给主控裁决——
 *   变体 A：HdsListItemCard（PrefixCustomBuilder 放词性、textItem.customBuilder 放正文）；
 *   变体 B：自绘（圆角 20、comp_background_list_card、内边距 16/12、词性列 minWidth 36 顶对齐、
 *           正文 16/24 一级色、条目间距 4、长按可复制）。
 * 词条用 paradigm / run / serendipity（多词性、英文释义行长）。
 * 只做对比页，不是正式的 WordEntryView。入口：--ps debugPage card。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { HdsListItemCard, PrefixCustomBuilder } from '@kit.UIDesignKit';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DefCard, DictDbState } from '../model/DictTypes';
import { logError, logInfo } from '../common/Logger';

/** 对比用词条（任务书 E 节指定） */
const COMPARE_WORDS: string[] = ['paradigm', 'run', 'serendipity'];

/** 一个词条的两组释义卡 */
interface WordCards {
  word: string;
  zh: DefCard[];
  en: DefCard[];
}

@ComponentV2
@Entry
struct DevCardCompare {
  @Local items: WordCards[] = [];
  @Local dbState: DictDbState = DictDb.getInstance().getState();
  private scroller: Scroller = new Scroller();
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
      const ctx = this.getUIContext().getHostContext() as common.Context;
      db.ensureReady(ctx).catch((err: BusinessError) => {
        logError(`card_ensure_ready_error code=${err.code} message=${err.message}`);
      });
    }
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
  }

  private async load(): Promise<void> {
    const repo = DictRepository.getInstance();
    const out: WordCards[] = [];
    for (const w of COMPARE_WORDS) {
      try {
        const r = await repo.lookup(w);
        const v = repo.toEntryView(r);
        if (v !== null) {
          const wc: WordCards = { word: w, zh: v.zhCards, en: v.enCards };
          out.push(wc);
        }
      } catch (err) {
        const be = err as BusinessError;
        logError(`card_lookup_failed word=${w} code=${be.code} message=${be.message}`);
      }
    }
    this.items = out;
    logInfo(`card_compare_loaded words=${out.length}`);
  }

  // ===== 变体 A：HdsListItemCard =====

  @Builder
  posPrefix(pos: string) {
    Text(pos)
      .fontSize(14)
      .lineHeight(19)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_secondary'))
  }

  @Builder
  cardLines(lines: string[]) {
    Column({ space: 4 }) {
      ForEach(lines, (line: string, idx: number) => {
        Text(line)
          .fontSize(16)
          .lineHeight(24)
          .fontWeight(FontWeight.Regular)
          .fontColor($r('sys.color.font_primary'))
          .copyOption(CopyOptions.LocalDevice)
      }, (line: string, idx: number) => `${idx}_${line}`)
    }
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  cardA(card: DefCard) {
    if (card.pos !== '') {
      HdsListItemCard({
        prefixItem: new PrefixCustomBuilder((): void => {
          this.posPrefix(card.pos)
        }),
        textItem: { customBuilder: (): void => {
          this.cardLines(card.lines)
        } }
      })
    } else {
      HdsListItemCard({
        textItem: { customBuilder: (): void => {
          this.cardLines(card.lines)
        } }
      })
    }
  }

  @Builder
  wordSectionA(wc: WordCards) {
    Text(`${wc.word} · 中文释义`)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('sys.color.font_secondary'))
    Column({ space: 8 }) {
      ForEach(wc.zh, (card: DefCard, idx: number) => {
        this.cardA(card)
      }, (card: DefCard, idx: number) => `a_zh_${idx}_${card.pos}`)
    }
    .width('100%')
    Text(`${wc.word} · 英文释义`)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('sys.color.font_secondary'))
    Column({ space: 8 }) {
      ForEach(wc.en, (card: DefCard, idx: number) => {
        this.cardA(card)
      }, (card: DefCard, idx: number) => `a_en_${idx}_${card.pos}`)
    }
    .width('100%')
  }

  // ===== 变体 B：自绘 =====

  @Builder
  cardB(card: DefCard) {
    Column() {
      Row() {
        if (card.pos !== '') {
          Text(card.pos)
            .fontSize(14)
            .lineHeight(19)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_secondary'))
            .constraintSize({ minWidth: 36 })
            .margin({ left: 8 })
        }
        Column({ space: 4 }) {
          ForEach(card.lines, (line: string, idx: number) => {
            Text(line)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Regular)
              .fontColor($r('sys.color.font_primary'))
              .copyOption(CopyOptions.LocalDevice)
          }, (line: string, idx: number) => `${idx}_${line}`)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .borderRadius(20)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  }

  @Builder
  wordSectionB(wc: WordCards) {
    Text(`${wc.word} · 中文释义`)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('sys.color.font_secondary'))
    Column({ space: 8 }) {
      ForEach(wc.zh, (card: DefCard, idx: number) => {
        this.cardB(card)
      }, (card: DefCard, idx: number) => `b_zh_${idx}_${card.pos}`)
    }
    .width('100%')
    Text(`${wc.word} · 英文释义`)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('sys.color.font_secondary'))
    Column({ space: 8 }) {
      ForEach(wc.en, (card: DefCard, idx: number) => {
        this.cardB(card)
      }, (card: DefCard, idx: number) => `b_en_${idx}_${card.pos}`)
    }
    .width('100%')
  }

  build() {
    Column() {
      Scroll(this.scroller) {
        Column({ space: 8 }) {
          Text('A · HdsListItemCard')
            .fontSize(16)
            .lineHeight(22)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .margin({ top: 16 })
          ForEach(this.items, (wc: WordCards, idx: number) => {
            this.wordSectionA(wc)
          }, (wc: WordCards) => `a_${wc.word}`)
          Text('B · 自绘')
            .fontSize(16)
            .lineHeight(22)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .margin({ top: 16 })
          ForEach(this.items, (wc: WordCards, idx: number) => {
            this.wordSectionB(wc)
          }, (wc: WordCards) => `b_${wc.word}`)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: 16, right: 16, bottom: 32 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_primary'))
  }
}
