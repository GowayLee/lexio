/**
 * 隐藏开发者工具面板（仅 DEBUG 构建挂载在 AboutSheet 底部）：
 * 屏幕刷新率诊断、120Hz DisplaySync 请求测试与 4 个自测页入口。
 */
import { display } from '@kit.ArkUI';
import { displaySync } from '@kit.ArkGraphics2D';
import { BusinessError } from '@kit.BasicServicesKit';
import { formatError, logError, logInfo } from '../common/Logger';

/** 120Hz 帧率探针目标帧率（Hz）与自动停止时长（ms） */
const FPS_PROBE_EXPECTED_HZ = 120;
const FPS_PROBE_DURATION_MS = 10000;

@ComponentV2
export struct DevToolsPanel {
  /** 当前屏幕刷新率（Hz；0 = 未取到） */
  @Local private screenRefreshRate: number = 0;
  /** 120Hz 请求测试是否进行中 */
  @Local private fpsProbeRunning: boolean = false;
  /** 120Hz 请求测试已触发的帧数 */
  @Local private fpsProbeFrames: number = 0;
  /** 帧率探针的轻量绘制驱动（0/1 交替，保证每帧有真实绘制请求） */
  @Local private fpsProbeTick: number = 0;
  /** 帧率探针 DisplaySync 实例与自动停止定时器 */
  private fpsSync: displaySync.DisplaySync | undefined = undefined;
  private fpsProbeTimer: number = -1;

  aboutToAppear(): void {
    this.loadScreenRefreshRate();
  }

  aboutToDisappear(): void {
    this.stopFpsProbe();
  }

  /** 读当前屏幕刷新率（Hz）；失败保持 0 */
  private loadScreenRefreshRate(): void {
    try {
      this.screenRefreshRate = display.getDefaultDisplaySync().refreshRate;
    } catch (err) {
      this.screenRefreshRate = 0;
      logError(`dev_refresh_rate_failed ${formatError(err)}`);
    }
  }

  /** 以 120Hz 期望帧率起一个 10 秒 DisplaySync 探针：用于实测系统是否采纳应用的 120Hz 请求 */
  private startFpsProbe(): void {
    if (this.fpsSync !== undefined) {
      return;
    }
    try {
      const sync = displaySync.create();
      sync.setExpectedFrameRateRange({ expected: FPS_PROBE_EXPECTED_HZ, min: 0, max: FPS_PROBE_EXPECTED_HZ });
      sync.on('frame', (_info: displaySync.IntervalInfo) => {
        this.fpsProbeFrames++;
        this.fpsProbeTick = this.fpsProbeTick === 0 ? 1 : 0;
      });
      sync.start();
      this.fpsSync = sync;
      this.fpsProbeRunning = true;
      this.fpsProbeFrames = 0;
      this.fpsProbeTimer = setTimeout(() => this.stopFpsProbe(), FPS_PROBE_DURATION_MS);
      logInfo(`fps_probe_start expected=${FPS_PROBE_EXPECTED_HZ} max=${FPS_PROBE_EXPECTED_HZ} tick=${this.fpsProbeTick}`);
    } catch (err) {
      logError(`fps_probe_start_failed ${formatError(err)}`);
    }
  }

  private stopFpsProbe(): void {
    const wasRunning = this.fpsSync !== undefined || this.fpsProbeRunning;
    if (this.fpsProbeTimer >= 0) {
      clearTimeout(this.fpsProbeTimer);
      this.fpsProbeTimer = -1;
    }
    if (this.fpsSync !== undefined) {
      this.fpsSync.stop();
      this.fpsSync = undefined;
    }
    this.fpsProbeRunning = false;
    if (wasRunning) {
      logInfo(`fps_probe_stop frames=${this.fpsProbeFrames}`);
    }
  }

  /** 开发者工具里的自测页入口（走 UIContext 的 Router，全局 router 模块已废弃） */
  @Builder
  devEntryRow(label: Resource, url: string) {
    Row() {
      Text(label)
        .fontSize(15)
        .fontWeight(FontWeight.Regular)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Text('›')
        .fontSize(18)
        .fontColor($r('sys.color.font_tertiary'))
    }
    .width('100%')
    .height(44)
    .padding({ left: 12, right: 12 })
    .borderRadius(10)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .margin({ bottom: 8 })
    .onClick((): void => {
      this.getUIContext().getRouter().pushUrl({ url: url })
        .catch((err: BusinessError) => {
          logError(`dev_entry_open_failed url=${url} ${formatError(err)}`);
        });
    })
  }

  build() {
    Column() {
      Text($r('app.string.dev_tools_title'))
        .fontSize(14)
        .lineHeight(19)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .margin({ bottom: 8 })
      Text($r('app.string.dev_tools_note'))
        .fontSize(11)
        .lineHeight(16)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
        .margin({ bottom: 8 })
      Row() {
        Text($r('app.string.dev_tools_refresh_rate', `${this.screenRefreshRate}`))
          .fontSize(13)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Text($r('app.string.dev_tools_refresh'))
          .fontSize(13)
          .fontColor($r('sys.color.font_emphasize'))
          .onClick((): void => this.loadScreenRefreshRate())
      }
      .width('100%')
      .height(40)
      .padding({ left: 12, right: 12 })
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(10)
      .margin({ bottom: 8 })
      Row() {
        Text(this.fpsProbeRunning
          ? $r('app.string.dev_tools_fps_running', `${this.fpsProbeFrames}`)
          : $r('app.string.dev_tools_fps_start'))
          .fontSize(13)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .height(40)
      .padding({ left: 12, right: 12 })
      .backgroundColor($r('sys.color.comp_background_list_card'))
      .borderRadius(10)
      .margin({ bottom: 8 })
      .onClick((): void => {
        if (this.fpsProbeRunning) {
          this.stopFpsProbe();
        } else {
          this.startFpsProbe();
        }
      })
      // 不可见驱动节点：DisplaySync 回调改值触发真实绘制，让 120Hz 请求反映为实际帧
      Text(`${this.fpsProbeTick}`)
        .fontSize(1)
        .width(1)
        .height(1)
        .opacity(0)
        .position({ x: 0, y: 0 })
      this.devEntryRow($r('app.string.menu_debug_share'), 'pages/DevShareHost')
      this.devEntryRow($r('app.string.menu_debug_query'), 'pages/DevQueryCheck')
      this.devEntryRow($r('app.string.menu_debug_repo'), 'pages/DevRepoCheck')
      this.devEntryRow($r('app.string.menu_debug_card'), 'pages/DevCardCompare')
    }
    .width('100%')
    .margin({ top: 24 })
  }
}
