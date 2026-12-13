/*
 * Copyright (c) 2026 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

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
import { hilog } from '@kit.PerformanceAnalysisKit';
import { uiMaterial, window } from '@kit.ArkUI';
import { hdsMaterial } from '@kit.UIDesignKit';
import BuildProfile from 'BuildProfile';

/** hilog domain：与 common/Logger 保持一致 */
const DOMAIN = 0x0001;
/** 统一 tag */
const TAG = 'Lexio';
/** 首页预填输入在 AppStorage 里的键（Index.aboutToAppear 取出后清空） */
const KEY_HOME_INPUT = 'debug.homeInput';
/** 调试直开详情页的词在 AppStorage 里的键（Index.aboutToAppear 取出后压栈并清空） */
const KEY_DETAIL_WORD = 'debug.detailWord';
/** 调试 compact 渲染标记在 AppStorage 里的键（WordDetail.aboutToAppear 读取） */
const KEY_COMPACT = 'debug.compact';
/** 分享页预览文本在 AppStorage 里的键（ShareLookup.aboutToAppear 读取后清空） */
const KEY_SHARE_TEXT = 'debug.shareText';
/** 分享页预览按链接处理的标记（ShareLookup.aboutToAppear 读取） */
const KEY_SHARE_IS_LINK = 'debug.shareIsLink';
/** 分享页预览 LOADING 停留时长（ms，字符串数字；ShareLookup.aboutToAppear 读取） */
const KEY_SHARE_DELAY = 'debug.shareDelayMs';
/** 自动详情循环次数（数字；Index.aboutToAppear 读取，读后不清——WordDetail 计数器要用它判断开关） */
const KEY_AUTO_DETAIL = 'debug.autoDetail';
/** 详情就绪计数器（WordDetail 每次 detail_ready +1；Index 的 autoDetail 驱动轮询它） */
const KEY_DETAIL_READY_COUNT = 'debug.detailReadyCount';
/** 自动逐字输入开关（'1'；Index.aboutToAppear 读取） */
const KEY_AUTO_TYPE = 'debug.autoType';
/** 详情页冷启动直接展开"关于"半模态（'1'；WordDetail.aboutToAppear 读取后清空） */
const KEY_OPEN_ABOUT = 'debug.openAbout';
/** 详情页"关于"里直接展开开发者工具面板（'1'；WordDetail.aboutToAppear 读取后清空） */
const KEY_DEV_TOOLS = 'debug.devTools';

export default class EntryAbility extends UIAbility {
  /** debug 专用启动参数 --ps debugPage，直达页（空串 = 首页） */
  private debugPage: string = '';

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 诊断：无条件打印收到的 want.parameters（--ps 调试参数排障用；上线前可移除）
    hilog.info(DOMAIN, TAG, '%{public}s', `want_params=${JSON.stringify(want.parameters ?? {})}`);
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
      hilog.error(DOMAIN, TAG, 'setColorMode failed: %{public}s', JSON.stringify(err));
    }
    if (BuildProfile.DEBUG && want.parameters) {
      const page = want.parameters['debugPage'];
      if (typeof page === 'string' && page.length > 0) {
        this.debugPage = page;
        hilog.info(DOMAIN, TAG, '%{public}s', `debugPage=${page}`);
      }
      const homeInput = want.parameters['homeInput'];
      if (typeof homeInput === 'string' && homeInput.length > 0) {
        AppStorage.setOrCreate<string>(KEY_HOME_INPUT, homeInput);
        hilog.info(DOMAIN, TAG, '%{public}s', `homeInput=${homeInput}`);
      }
      const detailWord = want.parameters['detailWord'];
      if (typeof detailWord === 'string' && detailWord.length > 0) {
        AppStorage.setOrCreate<string>(KEY_DETAIL_WORD, detailWord);
        hilog.info(DOMAIN, TAG, '%{public}s', `detailWord=${detailWord}`);
      }
      const compact = want.parameters['compact'];
      if (compact === '1') {
        AppStorage.setOrCreate<string>(KEY_COMPACT, '1');
        hilog.info(DOMAIN, TAG, '%{public}s', 'compact=1');
      }
      const shareText = want.parameters['shareText'];
      if (typeof shareText === 'string' && shareText.length > 0) {
        AppStorage.setOrCreate<string>(KEY_SHARE_TEXT, shareText);
        hilog.info(DOMAIN, TAG, '%{public}s', `shareText=${shareText}`);
      }
      const shareIsLink = want.parameters['shareIsLink'];
      if (shareIsLink === '1') {
        AppStorage.setOrCreate<string>(KEY_SHARE_IS_LINK, '1');
        hilog.info(DOMAIN, TAG, '%{public}s', 'shareIsLink=1');
      }
      const shareDelay = want.parameters['shareDelayMs'];
      if (typeof shareDelay === 'string' && shareDelay.length > 0) {
        AppStorage.setOrCreate<string>(KEY_SHARE_DELAY, shareDelay);
        hilog.info(DOMAIN, TAG, '%{public}s', `shareDelayMs=${shareDelay}`);
      }
      // fontScale：max = 应用可跟到的最大缩放（fontSizeMaxScale 是 app.json5 配置，运行时 Configuration
      // 里没有该字段，d.ts 只有 setFontSizeScale(number)，故取文档默认值 3.2）
      const fontScale = want.parameters['fontScale'];
      if (typeof fontScale === 'string' && fontScale.length > 0) {
        try {
          const target = fontScale === 'max' ? 3.2 : parseFloat(fontScale);
          if (!isNaN(target) && target > 0) {
            this.context.getApplicationContext().setFontSizeScale(target);
            hilog.info(DOMAIN, TAG, '%{public}s', `fontScale=${target}`);
          }
        } catch (err) {
          hilog.error(DOMAIN, TAG, 'setFontSizeScale failed: %{public}s', JSON.stringify(err));
        }
      }
      // autoDetail：自动循环 n 次进详情页（Index 驱动；计数器清零）
      const autoDetail = want.parameters['autoDetail'];
      if (typeof autoDetail === 'string' && /^[1-9][0-9]*$/.test(autoDetail)) {
        AppStorage.setOrCreate<number>(KEY_DETAIL_READY_COUNT, 0);
        AppStorage.setOrCreate<number>(KEY_AUTO_DETAIL, parseInt(autoDetail, 10));
        hilog.info(DOMAIN, TAG, '%{public}s', `autoDetail=${autoDetail}`);
      }
      // autoType：首页模拟逐字输入
      if (want.parameters['autoType'] === '1') {
        AppStorage.setOrCreate<string>(KEY_AUTO_TYPE, '1');
        hilog.info(DOMAIN, TAG, '%{public}s', 'autoType=1');
      }
      // openAbout：冷启动后直接展开"关于"半模态（首页；带 detailWord 时为压栈的详情页。验收/截图用）
      if (want.parameters['openAbout'] === '1') {
        AppStorage.setOrCreate<string>(KEY_OPEN_ABOUT, '1');
        hilog.info(DOMAIN, TAG, '%{public}s', 'openAbout=1');
      }
      // devTools："关于"里直接展开开发者工具面板（绕过版本号连点，自动化验收用；需配合 openAbout）
      if (want.parameters['devTools'] === '1') {
        AppStorage.setOrCreate<string>(KEY_DEV_TOOLS, '1');
        hilog.info(DOMAIN, TAG, '%{public}s', 'devTools=1');
      }
    }
    // 材质查询值（手册 §5.2 第 4 点：启动时读取并打日志，供 VALIDATION / A2 证据引用）
    try {
      hilog.info(DOMAIN, TAG, '%{public}s', `uiMaterial_global_level=${uiMaterial.getGlobalMaterialLevel()}`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'getGlobalMaterialLevel failed: %{public}s', JSON.stringify(err));
    }
    try {
      hilog.info(DOMAIN, TAG, '%{public}s', `uiMaterial_immersive_supported=${uiMaterial.isImmersiveMaterialSupported()}`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'isImmersiveMaterialSupported failed: %{public}s', JSON.stringify(err));
    }
    try {
      const types = hdsMaterial.getSystemMaterialTypes().map((t: hdsMaterial.MaterialType): string => `${t}`);
      hilog.info(DOMAIN, TAG, '%{public}s', `hds_material_types=[${types.join(',')}]`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'getSystemMaterialTypes failed: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onWindowStageCreate');
    // 仅 debug 生效：--ps debugPage share|sharepage|query|repo|card 直达调试页 / 分享页预览，缺省进首页
    const target = this.debugPage === 'share' ? 'pages/DevShareHost'
      : this.debugPage === 'sharepage' ? 'pages/ShareLookup'
        : this.debugPage === 'query' ? 'pages/DevQueryCheck'
          : this.debugPage === 'repo' ? 'pages/DevRepoCheck'
            : this.debugPage === 'card' ? 'pages/DevCardCompare' : 'pages/Index';
    windowStage.loadContent(target, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '%{public}s', `loadContent ${target} ok`);
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'EntryAbility onBackground');
  }
}
