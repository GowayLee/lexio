/**
 * 入口 UIAbility：只负责加载首页，不做任何同步 IO（手册 §6.5 / §10.3 冷启动规则）。
 * 词库落盘由首页 aboutToAppear 里异步触发 DictDb.ensureReady。
 *
 * 调试启动参数（仅 BuildProfile.DEBUG 生效，进程冷启动时读取；手册 §5.2 第 4 点）：
 *   --ps debugPage home|card|share|query|repo   首页（默认，可缺省）/ 释义卡对比页 / 三个调试页直达
 *   --ps homeInput <文本>                        首页搜索框预填并直接执行一次搜索（不抢焦点，
 *                                               经 AppStorage 键 debug.homeInput 传给 Index）
 *   --ps detailWord <word>                       冷启动后直接压栈打开该词的详情页
 *                                               （经 AppStorage 键 debug.detailWord 传给 Index 压栈）
 *   --ps compact 1                               详情页以 compact 模式渲染 WordEntryView
 *                                               （经 AppStorage 键 debug.compact 传给 WordDetail）
 *   --ps colorMode dark|light                    applicationContext.setColorMode 强制深/浅色，
 *                                                只影响本次进程；缺省 COLOR_MODE_NOT_SET 跟随系统
 *   --ps debugPage sharepage                     直达分享详情页预览（pages/ShareLookup，主进程渲染）
 *   --ps shareText <文本>                        分享页预览的分享文本（AppStorage 键 debug.shareText）
 *   --ps shareIsLink 1                           分享页预览按链接处理（AppStorage 键 debug.shareIsLink = '1'）
 *   --ps shareDelayMs <n>                        分享页在 LOADING 态停留 n 毫秒再解析（只为截到 LOADING；缺省 0）
 *   --ps fontScale max|<数字>                    applicationContext.setFontSizeScale 覆盖应用字体缩放（本次进程）；
 *                                                max = fontSizeMaxScale（app.json5 模块配置默认 3.2，运行时 config 读不到）
 *   --ps autoDetail <n>                          首页挂载且词库就绪后自动循环 n 次：进详情页 → 等 detail_ready → 返回
 *                                                （词表 AUTO_DETAIL_WORDS 硬编码 200 词；打点 auto_detail_begin/end）
 *   --ps autoType 1                              首页模拟逐字输入（直接改 input 走同一管线：防抖 → runSearch），
 *                                                每次结果落地等一帧打 home_render_ms input=… ms=…（从 runSearch 起计时）
 * 启动时读并打日志（tag Lexio）：uiMaterial 全局材质等级、沉浸光感支持、HDS 材质类型。
 */
import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { uiMaterial, window } from '@kit.ArkUI';
import { hdsMaterial } from '@kit.UIDesignKit';
import BuildProfile from 'BuildProfile';
import { formatError, logError, logInfo } from '../common/Logger';
import {
  DEBUG_KEY_AUTO_DETAIL, DEBUG_KEY_AUTO_TYPE, DEBUG_KEY_COMPACT,
  DEBUG_KEY_DETAIL_READY_COUNT, DEBUG_KEY_DETAIL_WORD, DEBUG_KEY_DEV_TOOLS,
  DEBUG_KEY_HOME_INPUT, DEBUG_KEY_OPEN_ABOUT, DEBUG_KEY_SHARE_DELAY_MS,
  DEBUG_KEY_SHARE_IS_LINK, DEBUG_KEY_SHARE_TEXT
} from '../common/DebugConfig';

export default class EntryAbility extends UIAbility {
  /** debug 专用启动参数 --ps debugPage，直达页（空串 = 首页） */
  private debugPage: string = '';

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    if (BuildProfile.DEBUG) {
      logInfo(`want_params=${JSON.stringify(want.parameters ?? {})}`);
    }
    // 深浅色：默认跟随系统；debug 传 --ps colorMode dark|light 时覆盖（只影响本次进程）
    let colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (BuildProfile.DEBUG && want.parameters) {
      const cm = want.parameters['colorMode'];
      if (cm === 'dark') {
        colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      } else if (cm === 'light') {
        colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
      }
    }
    try {
      this.context.getApplicationContext().setColorMode(colorMode);
    } catch (err) {
      logError(`setColorMode failed: ${formatError(err)}`);
    }
    if (BuildProfile.DEBUG && want.parameters) {
      this.applyDebugParams(want.parameters);
    }
    // 材质查询值（手册 §5.2 第 4 点：启动时读取并打日志，供 VALIDATION / A2 证据引用）
    try {
      logInfo(`uiMaterial_global_level=${uiMaterial.getGlobalMaterialLevel()}`);
    } catch (err) {
      logError(`getGlobalMaterialLevel failed: ${formatError(err)}`);
    }
    try {
      logInfo(`uiMaterial_immersive_supported=${uiMaterial.isImmersiveMaterialSupported()}`);
    } catch (err) {
      logError(`isImmersiveMaterialSupported failed: ${formatError(err)}`);
    }
    try {
      const types = hdsMaterial.getSystemMaterialTypes().map((t: hdsMaterial.MaterialType): string => `${t}`);
      logInfo(`hds_material_types=[${types.join(',')}]`);
    } catch (err) {
      logError(`getSystemMaterialTypes failed: ${formatError(err)}`);
    }
    logInfo('EntryAbility onCreate');
  }

  private applyDebugParams(params: Record<string, Object>): void {
    const page = params['debugPage'];
    if (typeof page === 'string' && page.length > 0) {
      this.debugPage = page;
      logInfo(`debugPage=${page}`);
    }
    const homeInput = params['homeInput'];
    if (typeof homeInput === 'string' && homeInput.length > 0) {
      AppStorage.setOrCreate<string>(DEBUG_KEY_HOME_INPUT, homeInput);
      logInfo(`homeInput=${homeInput}`);
    }
    const detailWord = params['detailWord'];
    if (typeof detailWord === 'string' && detailWord.length > 0) {
      AppStorage.setOrCreate<string>(DEBUG_KEY_DETAIL_WORD, detailWord);
      logInfo(`detailWord=${detailWord}`);
    }
    if (params['compact'] === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_COMPACT, '1');
      logInfo('compact=1');
    }
    const shareText = params['shareText'];
    if (typeof shareText === 'string' && shareText.length > 0) {
      AppStorage.setOrCreate<string>(DEBUG_KEY_SHARE_TEXT, shareText);
      logInfo(`shareText=${shareText}`);
    }
    if (params['shareIsLink'] === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_SHARE_IS_LINK, '1');
      logInfo('shareIsLink=1');
    }
    const shareDelay = params['shareDelayMs'];
    if (typeof shareDelay === 'string' && shareDelay.length > 0) {
      AppStorage.setOrCreate<string>(DEBUG_KEY_SHARE_DELAY_MS, shareDelay);
      logInfo(`shareDelayMs=${shareDelay}`);
    }
    // fontScale：max = 应用可跟到的最大缩放（fontSizeMaxScale 是 app.json5 配置，运行时 Configuration
    // 里没有该字段，d.ts 只有 setFontSizeScale(number)，故取文档默认值 3.2）
    const fontScale = params['fontScale'];
    if (typeof fontScale === 'string' && fontScale.length > 0) {
      try {
        const target = fontScale === 'max' ? 3.2 : parseFloat(fontScale);
        if (!isNaN(target) && target > 0) {
          this.context.getApplicationContext().setFontSizeScale(target);
          logInfo(`fontScale=${target}`);
        }
      } catch (err) {
        logError(`setFontSizeScale failed: ${formatError(err)}`);
      }
    }
    const autoDetail = params['autoDetail'];
    if (typeof autoDetail === 'string' && /^[1-9][0-9]*$/.test(autoDetail)) {
      AppStorage.setOrCreate<number>(DEBUG_KEY_DETAIL_READY_COUNT, 0);
      AppStorage.setOrCreate<number>(DEBUG_KEY_AUTO_DETAIL, parseInt(autoDetail, 10));
      logInfo(`autoDetail=${autoDetail}`);
    }
    if (params['autoType'] === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_AUTO_TYPE, '1');
      logInfo('autoType=1');
    }
    if (params['openAbout'] === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_OPEN_ABOUT, '1');
      logInfo('openAbout=1');
    }
    if (params['devTools'] === '1') {
      AppStorage.setOrCreate<string>(DEBUG_KEY_DEV_TOOLS, '1');
      logInfo('devTools=1');
    }
  }

  onDestroy(): void {
    logInfo('EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    logInfo('EntryAbility onWindowStageCreate');
    // 仅 debug 生效：--ps debugPage share|sharepage|query|repo|card 直达调试页 / 分享页预览，缺省进首页
    const target = this.debugPage === 'share' ? 'pages/DevShareHost'
      : this.debugPage === 'sharepage' ? 'pages/ShareLookup'
        : this.debugPage === 'query' ? 'pages/DevQueryCheck'
          : this.debugPage === 'repo' ? 'pages/DevRepoCheck'
            : this.debugPage === 'card' ? 'pages/DevCardCompare' : 'pages/Index';
    windowStage.loadContent(target, (err) => {
      if (err.code) {
        logError(`loadContent failed: ${formatError(err)}`);
        return;
      }
      logInfo(`loadContent ${target} ok`);
    });
  }

  onWindowStageDestroy(): void {
    logInfo('EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    logInfo('EntryAbility onForeground');
  }

  onBackground(): void {
    logInfo('EntryAbility onBackground');
  }
}
