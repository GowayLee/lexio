/**
 * 调试宿主页（阶段 A3 探针，手册 §9.3，仅 debug 可达）：
 * TextArea + 预置文本按钮 + 三种分享动作（TEXT / PLAIN_TEXT / 分享且主进程同时预热词库），
 * 按官方"分享文本"写法拉起系统分享面板。
 */
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { DictDb } from '../store/DictDb';
import { logInfo, logError } from '../common/Logger';

/** 预置文本（阶段 E 调试六件套：单词 / 短语 / 段落 / 纯中文 / 链接 / 空串）。
 *  段落含生僻词 serendipity 与两个未收录词 brillig、slithy（已对照成品库确认不在 dict），
 *  保证 LIST 里既有生僻词也有「另有 M 个词未收录」汇总行。 */
const PRESETS: string[][] = [
  ['单词 paradigm', 'paradigm'],
  ['短语 in terms of', 'in terms of'],
  ['英文段落（LIST）', 'All through that rainy October the family read Carroll aloud by the fire, ' +
    'and when the children reached brillig they invented meanings for slithy together, a small serendipity ' +
    'of shared nonsense that the whole of the household still quotes.'],
  ['中文 我爱北京天安门', '我爱北京天安门'],
  ['链接 example.com', 'https://example.com'],
  ['空文本', '']
];

@Entry
@ComponentV2
struct DevShareHost {
  /** 输入框内容（预置按钮会覆盖） */
  @Local text: string = 'paradigm';
  /** 页面底部输出行（分享 API 结果） */
  @Local out: string = '准备就绪';

  /** 拉起系统分享面板（utd 由调用方指定） */
  private async share(utdType: string, preheat: boolean): Promise<void> {
    const text = this.text;
    try {
      if (preheat) {
        // fire-and-forget 预热：让主进程与分享进程同时首启（并发竞争探针用）
        const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
        DictDb.getInstance().ensureReady(ctx).catch((err: BusinessError) => {
          logError(`host_preheat_error code=${err.code} message=${err.message}`);
        });
        logInfo('host_preheat_fired（主进程 ensureReady 已触发，不等待）');
      }
      const shareData = new systemShare.SharedData({
        utd: utdType,
        content: text,
        title: 'LiteDict 自测'
      });
      const controller = new systemShare.ShareController(shareData);
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await controller.show(context, {
        selectionMode: systemShare.SelectionMode.SINGLE,
        previewMode: systemShare.SharePreviewMode.DETAIL
      });
      this.out = `show 成功（utd=${utdType} preheat=${preheat}）`;
      logInfo(`host_show_ok utd=${utdType} preheat=${preheat}`);
    } catch (err) {
      const be = err as BusinessError;
      this.out = `show 失败：code=${be.code} message=${be.message}`;
      logError(`host_show_failed code=${be.code} message=${be.message}`);
    }
  }

  build() {
    Column({ space: 12 }) {
      Text('分享宿主（A3 调试）')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))

      TextArea({ text: this.text, placeholder: '输入要分享的文本' })
        .height(96)
        .width('100%')
        .onChange((v: string) => {
          this.text = v;
        })

      // 预置文本按钮
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(PRESETS, (p: string[]) => {
          Button(p[0])
            .height(40)
            .fontSize(13)
            .margin({ right: 8, bottom: 8 })
            .onClick(() => {
              this.text = p[1];
              this.out = `已填入：${p[0]}`;
            })
        }, (p: string[]) => p[0])
      }
      .width('100%')

      // 分享动作
      Column({ space: 8 }) {
        Button('分享（TEXT）')
          .id('btnShare')
          .height(48)
          .width('100%')
          .onClick(() => {
            this.share(utd.UniformDataType.TEXT, false);
          })
        Button('以 PLAIN_TEXT 类型分享')
          .height(48)
          .width('100%')
          .onClick(() => {
            this.share(utd.UniformDataType.PLAIN_TEXT, false);
          })
        Button('分享且主进程同时预热词库')
          .height(48)
          .width('100%')
          .onClick(() => {
            this.share(utd.UniformDataType.TEXT, true);
          })
      }
      .width('100%')

      Text(this.out)
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .backgroundColor($r('sys.color.background_primary'))
  }
}
