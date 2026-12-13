/**
 * 调试参数键与调试工具共用定义（仅 DEBUG 构建路径使用）。
 *
 * 集中管理 EntryAbility --ps 参数写入的 AppStorage 键，避免在多个页面散落硬编码字符串；
 * 同时托管自动化压测词表与调试页共用确认框，让业务页面保持轻量。
 */
import { logInfo } from './Logger';

/** 首页预填输入（Index.aboutToAppear 读取后清空） */
export const DEBUG_KEY_HOME_INPUT = 'debug.homeInput';
/** 冷启动直开详情页词目（Index.aboutToAppear 读取后压栈并清空） */
export const DEBUG_KEY_DETAIL_WORD = 'debug.detailWord';
/** 详情页 compact 渲染标记（WordDetail.aboutToAppear 读取） */
export const DEBUG_KEY_COMPACT = 'debug.compact';
/** 分享页预览文本（ShareLookup.aboutToAppear 读取后清空） */
export const DEBUG_KEY_SHARE_TEXT = 'debug.shareText';
/** 分享页预览按链接处理标记（ShareLookup.aboutToAppear 读取） */
export const DEBUG_KEY_SHARE_IS_LINK = 'debug.shareIsLink';
/** 分享页预览 LOADING 停留时长，单位毫秒字符串（ShareLookup.aboutToAppear 读取） */
export const DEBUG_KEY_SHARE_DELAY_MS = 'debug.shareDelayMs';
/** 自动详情循环次数，number 类型（Index 读取，WordDetail 通过其是否存在判定开关） */
export const DEBUG_KEY_AUTO_DETAIL = 'debug.autoDetail';
/** 详情就绪计数器，number 类型（WordDetail 递增，Index 轮询） */
export const DEBUG_KEY_DETAIL_READY_COUNT = 'debug.detailReadyCount';
/** 自动逐字输入开关（'1'；Index 读取） */
export const DEBUG_KEY_AUTO_TYPE = 'debug.autoType';
/** 冷启动直开"关于"半模态标记（'1'；首页或详情页消费后清空） */
export const DEBUG_KEY_OPEN_ABOUT = 'debug.openAbout';
/** "关于"页内直开开发者工具标记（'1'；AboutSheet 消费后清空） */
export const DEBUG_KEY_DEV_TOOLS = 'debug.devTools';

/** autoType 渲染探针 */
export interface AutoTypeProbe {
  input: string;
  resolve: () => void;
}

/**
 * --ps autoDetail 自动循环词表（200 词）：覆盖 2–3 字母短词、超长词、
 * 规则与不规则变化形、连字符 / 撇号短语；不含中文。超出长度时循环取用。
 */
export const AUTO_DETAIL_WORDS: string[] = [
  'ran', 'run', 'walking', 'walked',
  'studies', 'studied', 'children', 'child',
  'happier', 'happy', 'best', 'better',
  'went', 'mice', 'mouse', 'feet',
  'geese', 'goose', 'worse', 'taken',
  'gone', 'written', 'wrote', 'sang',
  'sung', 'eat', 'ate', 'eaten',
  'buy', 'bought', 'teach', 'taught',
  'think', 'thought', 'bring', 'brought',
  'catch', 'caught', 'build', 'built',
  'go', 'in', 'on', 'at',
  'up', 'us', 'we', 'he',
  'it', 'me', 'no', 'so',
  'do', 'if', 'by', 'my',
  'of', 'or', 'an', 'as',
  'be', 'am', 'ax', 'hi',
  'who', 'why', 'how', 'all',
  'any', 'new', 'now', 'old',
  'out', 'well-known', "don't", 'hello-world',
  'mother-in-law', 'self-control', 'paradigm', 'paradigmatic',
  'antidisestablishmentarianism', 'serendipity', 'watermelon', 'brotherhood',
  'friendship', 'leadership', 'partnership', 'unbelievable',
  'extraordinary', 'time', 'person', 'year',
  'way', 'day', 'thing', 'man',
  'world', 'life', 'hand', 'part',
  'eye', 'woman', 'place', 'work',
  'week', 'case', 'point', 'government',
  'company', 'number', 'group', 'problem',
  'fact', 'water', 'room', 'mother',
  'area', 'money', 'story', 'month',
  'right', 'study', 'book', 'word',
  'business', 'issue', 'kind', 'head',
  'house', 'service', 'friend', 'father',
  'power', 'hour', 'game', 'line',
  'end', 'member', 'law', 'car',
  'city', 'community', 'name', 'team',
  'minute', 'idea', 'kid', 'body',
  'information', 'question', 'school', 'state',
  'family', 'student', 'country', 'people',
  'example', 'night', 'war', 'history',
  'result', 'change', 'morning', 'reason',
  'research', 'moment', 'air', 'teacher',
  'force', 'education', 'foot', 'boy',
  'age', 'policy', 'process', 'music',
  'market', 'sense', 'nation', 'plan',
  'college', 'interest', 'death', 'experience',
  'effect', 'class', 'control', 'care',
  'field', 'development', 'role', 'effort',
  'rate', 'heart', 'drug', 'show',
  'leader', 'light', 'voice', 'wife'
];

/** --ps autoType 模拟逐字输入的前缀序列 */
export const AUTO_TYPE_SEQUENCES: string[][] = [
  ['p', 'pa', 'par', 'para', 'parad'],
  ['co', 'com', 'comp'],
  ['a', 'ab', 'aba']
];

function delayMs(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => {
    setTimeout(resolve, ms);
  });
}

/** 轮询 debug.detailReadyCount 增长（WordDetail 在 detail_ready 打点处 +1），超时返回 false */
function waitDetailReady(prev: number, timeoutMs: number): Promise<boolean> {
  return new Promise<boolean>((resolve: (ok: boolean) => void) => {
    const deadline = Date.now() + timeoutMs;
    const tick = (): void => {
      const count = AppStorage.get<number>(DEBUG_KEY_DETAIL_READY_COUNT) ?? 0;
      if (count > prev) {
        resolve(true);
        return;
      }
      if (Date.now() > deadline) {
        resolve(false);
        return;
      }
      setTimeout(tick, 20);
    };
    tick();
  });
}

/** --ps autoDetail n：压栈详情 → 等 detail_ready 计数器 +1 → 弹栈，循环 n 次 */
export async function runAutoDetailLoop(pathStack: NavPathStack, count: number): Promise<void> {
  logInfo(`auto_detail_begin n=${count}`);
  let timeout = 0;
  for (let i = 0; i < count; i++) {
    const word = AUTO_DETAIL_WORDS[i % AUTO_DETAIL_WORDS.length];
    const prev = AppStorage.get<number>(DEBUG_KEY_DETAIL_READY_COUNT) ?? 0;
    pathStack.pushPathByName('WordDetail', word);
    const ok = await waitDetailReady(prev, 5000);
    if (!ok) {
      timeout++;
      logInfo(`auto_detail_timeout i=${i + 1} word=${word}`);
    }
    pathStack.pop(false);
    await delayMs(30);
  }
  logInfo(`auto_detail_end done=${count} timeout=${timeout}`);
}

/** --ps autoType 1：3 轮 × 3 组前缀序列，步间 240ms、轮间 800ms（给 SP_daemon 采样留窗口） */
export async function runAutoTypeLoop(step: (prefix: string) => Promise<void>): Promise<void> {
  logInfo(`auto_type_begin rounds=3 groups=${AUTO_TYPE_SEQUENCES.length}`);
  for (let round = 0; round < 3; round++) {
    for (const seq of AUTO_TYPE_SEQUENCES) {
      for (const prefix of seq) {
        await step(prefix);
        await delayMs(240);
      }
    }
    logInfo(`auto_type_round_done round=${round + 1}`);
    await delayMs(800);
  }
  logInfo('auto_type_end');
}

/**
 * 调试页破坏性操作统一确认框（DevQueryCheck / DevRepoCheck 共用）：
 * 次按钮「取消」设为 defaultFocus，回车或误触不会直接执行破坏性操作。
 */
export function confirmDestructiveAction(uiContext: UIContext, message: string, onConfirm: () => void): void {
  uiContext.showAlertDialog({
    title: '确认执行破坏性操作？',
    message: message,
    primaryButton: {
      value: '确认执行',
      fontColor: $r('sys.color.warning'),
      action: (): void => onConfirm()
    },
    secondaryButton: {
      value: '取消',
      defaultFocus: true,
      action: (): void => {
        logInfo('devtest_confirm_cancel');
      }
    },
    cancel: (): void => {
      logInfo('devtest_confirm_cancel');
    }
  });
}
