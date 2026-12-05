/**
 * 分享详情页 Ability（阶段 A3 探针，手册 §9.2）：
 * onSessionCreate 暂存 want 与 session 后立即 loadContent，分享数据解析由页面异步做。
 */
import { ShareExtensionAbility, UIExtensionContentSession, Want } from '@kit.AbilityKit';
import { process } from '@kit.ArkTS';
import { ShareSessionHolder } from './ShareSessionHolder';
import { logInfo, logError } from '../common/Logger';

export default class ShareLookupAbility extends ShareExtensionAbility {
  onSessionCreate(want: Want, session: UIExtensionContentSession): void {
    ShareSessionHolder.attach(want, session);
    logInfo(`share_on_session_create pid=${process.pid} want_type=${want.type ?? ''} want_uri=${want.uri ?? ''}`);
    try {
      session.loadContent('pages/ShareLookup');
    } catch (err) {
      logError(`share_load_content_failed ${JSON.stringify(err)}`);
    }
  }

  onSessionDestroy(): void {
    logInfo(`share_on_session_destroy pid=${process.pid}`);
    ShareSessionHolder.detach();
  }
}
