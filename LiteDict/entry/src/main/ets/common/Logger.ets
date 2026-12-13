/**
 * 统一日志出口：全部业务打点走 tag "Lexio"。
 * 数值/对象由调用方先格式化成字符串，这里只负责透传，避免 ArkTS 严格模式下的可变参数类型问题。
 */
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

/** hilog domain：Lexio 专用，避开模板默认的 0x0000 */
const DOMAIN = 0x0001;
/** 统一 tag，性能打点约定见手册 §10.2（db_provision_ms / db_open_ms / query_ms …） */
const TAG = 'Lexio';

/** 写一条 info 级日志 */
export function logInfo(msg: string): void {
  hilog.info(DOMAIN, TAG, '%{public}s', msg);
}

/** 写一条 error 级日志 */
export function logError(msg: string): void {
  hilog.error(DOMAIN, TAG, '%{public}s', msg);
}

/** 把 BusinessError 或普通 Error 压成单行诊断串，供日志与调试页统一输出 */
export function formatError(err: Object): string {
  const businessErr = err as BusinessError;
  if (businessErr.code !== undefined) {
    return `code=${businessErr.code} message=${businessErr.message}`;
  }
  if (businessErr.message !== undefined) {
    return `message=${businessErr.message}`;
  }
  return JSON.stringify(err);
}
