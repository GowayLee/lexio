/**
 * 分享会话暂存（模块级单例，手册 §9.2）：ShareLookupAbility.onSessionCreate 把 want 与 session
 * 暂存到这里，嵌入页 pages/ShareLookup 读取后异步解析分享数据；onSessionDestroy 清空。
 * 分享扩展是独立进程，本暂存只在分享进程内生效。
 */
import { Want, UIExtensionContentSession } from '@kit.AbilityKit';

/** 分享会话暂存器 */
export class ShareSessionHolder {
  /** 拉起分享详情页的 want（含分享数据引用） */
  static want?: Want;
  /** 扩展界面会话（loadContent / terminateSelfWithResult 用） */
  static session?: UIExtensionContentSession;
  /** onSessionCreate 进入时刻（ms），首屏耗时打点基准 */
  static sessionCreateAt: number = 0;

  /** 暂存 want 与 session（每会话覆盖式写入） */
  static attach(want: Want, session: UIExtensionContentSession): void {
    ShareSessionHolder.want = want;
    ShareSessionHolder.session = session;
    ShareSessionHolder.sessionCreateAt = Date.now();
  }

  /** 会话销毁时清空引用，防泄漏 */
  static detach(): void {
    ShareSessionHolder.want = undefined;
    ShareSessionHolder.session = undefined;
  }
}
