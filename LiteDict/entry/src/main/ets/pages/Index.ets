/**
 * 正式首页（手册 §4.1 / §5.1 + DESIGN §3 / §4.1 / §4.6 / §5.1，2026-12-05 三态悬浮搜索改版 v1.2）。
 *
 * 结构（路线 A：官方原生渐变模糊）：HdsNavigation 常驻一个透明标题栏，滚动模糊样式设为
 * ScrollEffectType.GRADIENT_BLUR（空间维度渐强渐弱、边界柔和的原生渐变模糊，maskExtraHeight 把
 * 模糊蒙层向下延伸出羽化过渡）；列表全屏滚动、行从标题栏下穿过被雾化——对标 AppGallery 搜索页
 * 顶端。搜索胶囊放在页面 Stack 顶层（HdsNavigation 之上，不被标题栏模糊），三态（DESIGN §4.1 / §5.1）：
 *   hero  — 空输入未获焦：搜索框悬在页面 61.8% 屏高（黄金比例），上方 Lexio 字标；
 *   docked— 获焦或有输入：搜索框飞到状态栏下（curves.springMotion 位移动画），悬浮在原生渐变
 *           模糊幕上；清空输入且失焦（点输入框外收起键盘）时回 hero 位。
 * 字标同时是"关于"半模态的入口（hero 态点按打开，外观不变；面板 view/AboutSheet 与详情页标题栏 ⓘ 共用）。
 * docked = searchFocused || 输入非空（@Computed 派生）。标题栏背景显式透明（API 26 起可配），
 * 只留纯模糊、无底色无分割线；hero 态顶端无内容，模糊不可见，等同于隐藏。
 * 键盘避让显式 RESIZE（默认 OFFSET 会把页面上移、与飞顶动画叠加抖动），页面顶部恒定不动。
 * 详情页压栈后 navBar 隐藏，悬浮层在 HdsNavigation 之外，用 onNavBarStateChange 同步隐藏。
 *
 * 状态（DESIGN §4.6）：hero 字标空态 / 空输入已获焦不显示 / 英文（置顶+联想 ≤12）/
 * 中文（英文候选 ≤12 → 分组小标题 → 中文词行 ≤8）/ 未收录 / 词库准备中 / 词库加载失败（重试）。
 * 提示块（准备中/失败/未收录）跟随搜索框：docked 时在玻璃条下 64，hero 时在搜索框下 64（同曲线动画）。
 *
 * 输入管线（手册 §7.3）：onChange → 60ms 防抖 → seq 竞态控制 → searchHome；
 * 打点 home_search_ms kind=search ms=N（tag Lexio）。
 *
 * 行点击进详情（T4b）：置顶行 / 联想行 / 中文候选英文行 → pushPathByName('WordDetail', word)；
 * 置顶行与键盘搜索键的精确命中分支都打开 pinnedWord(r)（词形回退时是输入的变化形本身，
 * 详情页重新 lookup 才能得到 formOf 提示条；resolveSubmit 不再用 r.exact.word）。
 * navDestination builder 注册 GlossWords（@Local glossTerm）与 WordDetail（builder 第二参数=路由参数）。
 *
 * 调试入口：EntryAbility --ps debugPage home|card|share|query|repo、--ps homeInput <文本>
 * （经 AppStorage 键 debug.homeInput 传入，预填并直接搜索，不抢焦点）、--ps detailWord <word>
 * （冷启动后直接压栈详情页）、--ps colorMode dark|light、--ps autoDetail <n>（词库就绪后自动循环
 * n 次进详情页，S16 稳定性 + detail_ready_ms 分布）、--ps autoType 1（模拟逐字输入打 home_render_ms）。
 * --ps openAbout 1（冷启动直接展开"关于"半模态；与 --ps detailWord 同给时让给压栈的详情页）。
 */
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { curves, display, window, KeyboardAvoidMode } from '@kit.ArkUI';
import {
  BlurStrategy,
  HdsNavigation,
  HdsNavigationTitleMode,
  ScrollEffectType
} from '@kit.UIDesignKit';
import { DictDb } from '../store/DictDb';
import { DictRepository } from '../store/DictRepository';
import { DictDbState, HomeResult, Suggestion } from '../model/DictTypes';
import { normalizeInput } from '../text/DictText';
import { fallbackGloss, squashSpaces } from '../text/DictParse';
import { logInfo, logError } from '../common/Logger';
import { GlossTermRow, SuggestionRow } from '../view/SuggestionRow';
import { AboutSheet, aboutSheetOptions } from '../view/AboutSheet';
import { GlossWords } from './GlossWords';
import { WordDetail } from './WordDetail';
import BuildProfile from 'BuildProfile';

/** 输入防抖（手册 §7.3：60ms） */
const SEARCH_DEBOUNCE_MS = 60;

/** 顶部胶囊上内边距：胶囊顶 = 状态栏下 8（与 56vp 标题栏内容区居中对齐，对标 AppGallery） */
const DOCK_INSET_TOP = 8;

/** HdsNavigation MINI 标题栏内容区高度（vp；标题栏总高 = 状态栏 + 该值） */
const TITLE_BAR_VP = 56;

/** 标题栏渐变模糊蒙层向下延伸的额外高度（vp）：越大羽化过渡越长、空间渐变越明显 */
const FOG_MASK_EXTRA_VP = 40;

/** 标题栏渐变模糊半径（取值范围 0–128）：越大雾越浓 */
const FOG_BLUR_RADIUS = 60;

/** hero 态搜索框中心相对屏高的比例（DESIGN §5.1：黄金比例） */
const GOLDEN_RATIO = 0.618;

/** 提示块与锚点（悬浮玻璃条下沿 / hero 搜索框下沿）的间距（DESIGN §4.6） */
const HINT_GAP = 64;

/** 状态栏高度兜底值（vp；aboutToAppear 里 getLastWindow 异步校正，悬浮层首次使用时早已就位） */
const FALLBACK_STATUS_BAR_VP = 39;

/**
 * --ps autoDetail 自动循环的词表（200 个常见词，硬编码）：覆盖 2–3 字母短词、超长词、
 * 规则与不规则变化形、连字符 / 撇号短语；不含中文。超出 n 时循环取用。
 */
const AUTO_DETAIL_WORDS: string[] = [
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

/** --ps autoType 模拟逐字输入的序列（手册 §12 S05 同款前缀） */
const AUTO_TYPE_SEQUENCES: string[][] = [
  ['p', 'pa', 'par', 'para', 'parad'],
  ['co', 'com', 'comp'],
  ['a', 'ab', 'aba']
];

/** autoType 渲染探针（arkts 禁止匿名对象字面量类型，显式声明） */
interface AutoTypeProbe {
  input: string;
  t0: number;
  resolve: () => void;
}

@ComponentV2
@Entry
struct Index {
  /** 导航栈：GlossWords 中文候选页压栈 */
  pathStack: NavPathStack = new NavPathStack();
  /** 联想列表 scroller（bindToScrollable + 滚回顶部） */
  private listScroller: Scroller = new Scroller();
  /** 搜索框内容（未归一化原文） */
  @Local input: string = '';
  /** Search 组件 value 参数的源。只在程序化填词（调试预填 / autoType）时写入；
   *  绝不能绑到 onChange 回写的 this.input——真机输入法是组合输入，value 随打字反复重施加会打断
   *  IME（2026-12-05 真机实测：!! 双向绑定输入 word 只进得去首字符，单向绑定也会吞后续 onChange）。
   *  用户打字只走 onChange，组件文本由 Search 自己持有。 */
  @Local boxText: string = '';
  /** 搜索框是否获焦（空输入态表现依赖它，DESIGN §4.6） */
  @Local searchFocused: boolean = false;
  /** 屏高 vp（黄金位基准；display 同步取，键盘 RESIZE 只压页面不改窗口尺寸，动画终点稳定） */
  @Local private pageH: number = 0;
  /** 状态栏高 vp（顶部胶囊定位用；getLastWindow 异步校正） */
  @Local private statusBarH: number = FALLBACK_STATUS_BAR_VP;
  /** navBar 是否显示（详情页压栈后为 false；悬浮层在 HdsNavigation 之外，需要同步隐藏） */
  @Local private navBarVisible: boolean = true;
  /** hero 态搜索框顶 y（框高 40，中心 = 0.618 × 屏高） */
  @Computed private get heroY(): number {
    return this.pageH * GOLDEN_RATIO - 20;
  }
  /** 三态核心：获焦或有输入 → 顶部悬浮；空输入且未获焦 → hero 黄金位 */
  @Computed private get docked(): boolean {
    return this.searchFocused || !this.isInputEmpty();
  }
  /** 渐变雾幕下沿 y = MINI 标题栏 + 蒙层延伸（蒙层从屏幕顶起画、本身已盖住状态栏，
   *  不能再叠加状态栏高度）；列表首行与提示块都以它为锚 */
  @Computed private get fogBottom(): number {
    return TITLE_BAR_VP + FOG_MASK_EXTRA_VP;
  }
  /** 提示块上边距：docked 挂在雾幕下沿，hero 挂在搜索框下沿（跟随搜索框移动） */
  @Computed private get hintTop(): number {
    return (this.docked ? this.fogBottom : this.heroY + 40) + HINT_GAP;
  }
  /** 词库状态（订阅 DictDb） */
  @Local dbState: DictDbState = DictDb.getInstance().getState();
  /** 最近一次 searchHome 结果；null = 无结果可显示（空输入或尚未返回） */
  @Local result: HomeResult | null = null;
  /** 待进入中文候选页的中文词（navDestination builder 读取） */
  @Local glossTerm: string = '';
  /** "关于"半模态可见性（入口：hero 字标；内容见 view/AboutSheet） */
  @Local aboutVisible: boolean = false;
  /** 词库未就绪时暂存的待搜词（READY 后执行） */
  private pendingSearch: string = '';
  /** 调试：--ps detailWord 暂存的待打开词（首页挂载后压栈详情页） */
  private pendingDetailWord: string = '';
  /** 调试：--ps autoDetail n（词库就绪后自动循环 n 次进详情页；0 = 未启用） */
  private pendingAutoDetail: number = 0;
  /** 调试：--ps autoType 1（词库就绪后模拟逐字输入） */
  private pendingAutoType: boolean = false;
  /** 调试：自动任务是否已启动（只启动一次） */
  private autoStarted: boolean = false;
  /** 调试：autoType 渲染探针。实测 this.input 程序化更新也会触发 Search.onChange（→ onInputChanged），
   *  所以 autoType 不自建防抖链（会互相 clear 掉定时器），而是直接走 onInputChanged 真实管线，
   *  由 runSearch 在结果落地后探针收尾：打 home_render_ms 并放行 await。 */
  private renderProbe: AutoTypeProbe | null = null;
  /** 竞态序号：每次输入 +1，返回结果过期则丢弃（手册 §7.3） */
  private seq: number = 0;
  /** 防抖定时器句柄 */
  private debounceTimer: number = -1;
  private dbListener?: (state: DictDbState) => void;

  aboutToAppear(): void {
    // 悬浮搜索几何与键盘避让：屏高同步取（黄金位首帧即可用），状态栏高异步校正；
    // 键盘显式 RESIZE——默认 OFFSET 会在键盘弹起时把整页上移，与搜索框飞顶动画叠加抖动
    this.pageH = this.getUIContext().px2vp(display.getDefaultDisplaySync().height);
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    const winCtx = this.getUIContext().getHostContext() as common.Context;
    window.getLastWindow(winCtx).then((w: window.Window) => {
      const area = w.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      this.statusBarH = this.getUIContext().px2vp(area.topRect.height);
    }).catch((err: BusinessError) => {
      logError(`home_last_window_failed code=${err.code} message=${err.message}`);
    });
    // 调试预填：EntryAbility 读 --ps homeInput 后写入 AppStorage，这里取出并直接搜索（不抢焦点）。
    // boxText 在挂载时经 value 施加进搜索框并触发 onChange（走真实管线）；pendingSearch 兜底，
    // 防止程序化 value 不触发 onChange 时预填不搜索
    const prefill = AppStorage.get<string>('debug.homeInput') ?? '';
    if (prefill !== '') {
      AppStorage.setOrCreate<string>('debug.homeInput', '');
      this.boxText = prefill;
      this.input = prefill;
      this.pendingSearch = prefill;
    }
    // 调试预填：--ps detailWord <word> 冷启动后直接压栈详情页
    const detailWord = AppStorage.get<string>('debug.detailWord') ?? '';
    if (detailWord !== '') {
      AppStorage.setOrCreate<string>('debug.detailWord', '');
      this.pendingDetailWord = detailWord;
    }
    // 调试预填：--ps openAbout 1 冷启动直接展开"关于"半模态（验收/截图用，读后清空）。
    // 与 --ps detailWord 同给时不在首页消费，留给压栈的详情页（保持"详情页直开关于"的原口径）
    if (BuildProfile.DEBUG && AppStorage.get<string>('debug.openAbout') === '1'
      && this.pendingDetailWord === '') {
      AppStorage.setOrCreate<string>('debug.openAbout', '');
      this.aboutVisible = true;
    }
    // 调试预填：--ps autoDetail n / --ps autoType 1（autoDetail 键不清——WordDetail 计数器要靠它判断开关）
    const autoDetailN = AppStorage.get<number>('debug.autoDetail') ?? 0;
    if (autoDetailN > 0) {
      this.pendingAutoDetail = autoDetailN;
    }
    if (AppStorage.get<string>('debug.autoType') === '1') {
      this.pendingAutoType = true;
    }
    this.dbListener = (state: DictDbState) => {
      this.dbState = state;
      if (state === DictDbState.READY && this.pendingSearch !== '') {
        const q = this.pendingSearch;
        this.pendingSearch = '';
        this.seq += 1;
        this.runSearch(q, this.seq, Date.now());
      }
      if (state === DictDbState.READY) {
        this.maybeStartAutoTasks();
      }
    };
    DictDb.getInstance().subscribe(this.dbListener);
    this.dbState = DictDb.getInstance().getState();
    // 调试：直接压栈详情页（NavPathStack 在 Navigation 挂载前收到的压栈会在挂载后生效）
    if (this.pendingDetailWord !== '') {
      const w = this.pendingDetailWord;
      this.pendingDetailWord = '';
      this.pathStack.pushPathByName('WordDetail', w);
      logInfo(`detail_debug_push word=${w}`);
    }
    // fire-and-forget：不阻塞首帧（手册 §6.5 / §10.3）
    const ctx = this.getUIContext().getHostContext() as common.Context;
    DictDb.getInstance().ensureReady(ctx).then(() => {
      // 已就绪且带着预填输入冷启动（READY 早于订阅的场合）
      if (DictDb.getInstance().getState() === DictDbState.READY && this.pendingSearch !== '') {
        const q = this.pendingSearch;
        this.pendingSearch = '';
        this.seq += 1;
        this.runSearch(q, this.seq, Date.now());
      }
      this.maybeStartAutoTasks();
    }).catch((err: BusinessError) => {
      logError(`home_ensure_ready_error code=${err.code} message=${err.message}`);
    });
  }

  // ===== 调试自动化（仅 debug 参数触发；手册 §12 S14 / S16 取数用）=====

  /** 词库就绪且有待跑的自动任务时启动一次（先 autoDetail 后 autoType；留 400ms 给 Navigation 挂载） */
  private maybeStartAutoTasks(): void {
    if (this.autoStarted) {
      return;
    }
    if (this.pendingAutoDetail === 0 && !this.pendingAutoType) {
      return;
    }
    if (DictDb.getInstance().getState() !== DictDbState.READY) {
      return;
    }
    this.autoStarted = true;
    setTimeout((): void => {
      this.runAutoTasks();
    }, 400);
  }

  private async runAutoTasks(): Promise<void> {
    if (this.pendingAutoDetail > 0) {
      await this.runAutoDetail(this.pendingAutoDetail);
    }
    if (this.pendingAutoType) {
      await this.runAutoType();
    }
  }

  private delayMs(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(resolve, ms);
    });
  }

  /** 轮询 debug.detailReadyCount 增长（WordDetail 在 detail_ready 打点处 +1），超时返回 false */
  private waitDetailReady(prev: number, timeoutMs: number): Promise<boolean> {
    return new Promise<boolean>((resolve: (ok: boolean) => void) => {
      const deadline = Date.now() + timeoutMs;
      const tick = (): void => {
        const c = AppStorage.get<number>('debug.detailReadyCount') ?? 0;
        if (c > prev) {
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
  private async runAutoDetail(n: number): Promise<void> {
    logInfo(`auto_detail_begin n=${n}`);
    let timeout = 0;
    for (let i = 0; i < n; i++) {
      const w = AUTO_DETAIL_WORDS[i % AUTO_DETAIL_WORDS.length];
      const prev = AppStorage.get<number>('debug.detailReadyCount') ?? 0;
      this.pathStack.pushPathByName('WordDetail', w);
      const ok = await this.waitDetailReady(prev, 5000);
      if (!ok) {
        timeout++;
        logInfo(`auto_detail_timeout i=${i + 1} word=${w}`);
      }
      this.pathStack.pop(false);
      await this.delayMs(30);
    }
    logInfo(`auto_detail_end done=${n} timeout=${timeout}`);
  }

  /** autoType 单步：挂上探针后走 onInputChanged 真实管线（seq → 防抖 60 → runSearch → 探针收尾）。
   *  boxText 同步让搜索框显示当前前缀（value 重施加会照旧触发一次 onChange 回环，与旧行为一致）。 */
  private autoTypeStep(prefix: string): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      this.renderProbe = { input: prefix, t0: 0, resolve: (): void => resolve() };
      this.boxText = prefix;
      this.onInputChanged(prefix);
    });
  }

  /** --ps autoType 1：3 轮 × 3 组前缀序列，步间 240ms、轮间 800ms（给 SP_daemon 采样留窗口） */
  private async runAutoType(): Promise<void> {
    logInfo(`auto_type_begin rounds=3 groups=${AUTO_TYPE_SEQUENCES.length}`);
    for (let round = 0; round < 3; round++) {
      for (const seq of AUTO_TYPE_SEQUENCES) {
        for (const prefix of seq) {
          await this.autoTypeStep(prefix);
          await this.delayMs(240);
        }
      }
      logInfo(`auto_type_round_done round=${round + 1}`);
      await this.delayMs(800);
    }
    logInfo(`auto_type_end`);
  }

  aboutToDisappear(): void {
    if (this.dbListener) {
      DictDb.getInstance().unsubscribe(this.dbListener);
      this.dbListener = undefined;
    }
    this.clearDebounce();
  }

  private clearDebounce(): void {
    if (this.debounceTimer >= 0) {
      clearTimeout(this.debounceTimer);
      this.debounceTimer = -1;
    }
  }

  /** 输入变化后列表滚回顶部（手册 §7.3）；列表未挂载时无需滚动 */
  private scrollToTop(): void {
    try {
      this.listScroller.scrollTo({ xOffset: 0, yOffset: 0 });
    } catch (e) {
      // 列表未挂载（空态 / 提示态）时忽略
    }
  }

  /**
   * onChange 入口：每次输入令 seq++（竞态控制），60ms 防抖后执行 searchHome。
   */
  private onInputChanged(v: string): void {
    this.input = v;
    this.seq += 1;
    const mySeq = this.seq;
    const t0 = Date.now();
    this.pendingSearch = '';
    this.clearDebounce();
    this.scrollToTop();
    if (normalizeInput(v) === '') {
      this.result = null;
      return;
    }
    if (DictDb.getInstance().getState() !== DictDbState.READY) {
      // 词库未就绪：先不查，READY 回调里用 pendingSearch 补执行
      this.pendingSearch = v;
      return;
    }
    this.debounceTimer = setTimeout(() => {
      this.debounceTimer = -1;
      this.runSearch(v, mySeq, t0);
    }, SEARCH_DEBOUNCE_MS);
  }

  /** 执行 searchHome；返回时比对 seq，过期结果直接丢弃（手册 §7.3）。
   *  autoType 探针：结果落地等一帧后打 home_render_ms（从本次 runSearch 入口起计时，不含固定 60ms 防抖） */
  private runSearch(raw: string, mySeq: number, t0: number): void {
    const probe = this.renderProbe;
    const probeT0 = probe !== null && probe.input === raw ? Date.now() : -1;
    DictRepository.getInstance().searchHome(raw).then((r: HomeResult) => {
      if (mySeq !== this.seq) {
        return;
      }
      this.result = r;
      logInfo(`home_search_ms kind=search query=${raw} ms=${Date.now() - t0}`);
      if (probe !== null && probeT0 >= 0) {
        this.renderProbe = null;
        setTimeout((): void => {
          logInfo(`home_render_ms input=${probe.input} ms=${Date.now() - probeT0}`);
          probe.resolve();
        }, 0);
      }
    }).catch((err: BusinessError) => {
      if (probe !== null && probeT0 >= 0) {
        this.renderProbe = null;
        probe.resolve();
      }
      logError(`home_search_failed code=${err.code} message=${err.message}`);
    });
  }

  /**
   * 键盘搜索键（手册 §4.1）：精确命中 → 打开；否则第一条联想 → 打开；都没有 → 保持无结果提示。
   * 提交后收起键盘（清除焦点）。
   *
   * 组合串兜底：部分输入法（含自动化注入）把尾部字符留在 IME 组合串里，onChange 收到的文本
   * 少于最终提交文本，导致 result 与提交内容不一致；此时以提交文本为准立即补搜一次再走打开逻辑。
   */
  private onSubmitAction(v: string): void {
    this.getUIContext().getFocusController().clearFocus();
    const submitted = normalizeInput(v);
    const r = this.result;
    if (submitted !== '' && (r === null || submitted !== r.input)) {
      // 提交文本与已搜索文本不一致：seq++ 后立即补搜，返回时打开
      this.seq += 1;
      const mySeq = this.seq;
      const t0 = Date.now();
      DictRepository.getInstance().searchHome(v).then((fresh: HomeResult) => {
        if (mySeq !== this.seq) {
          return;
        }
        this.result = fresh;
        logInfo(`home_search_ms kind=search ms=${Date.now() - t0}`);
        this.resolveSubmit(fresh);
      }).catch((err: BusinessError) => {
        logError(`home_search_failed code=${err.code} message=${err.message}`);
      });
      return;
    }
    if (r === null) {
      return;
    }
    this.resolveSubmit(r);
  }

  /** 提交打开逻辑：精确 → 首联想 → 中文首候选；都没有 → 保持无结果提示，不做跳转。
   *  精确分支打开 pinnedWord(r)：词形表回退时（如输入 anesthetised）是变化形本身，
   *  详情页重新 lookup 才能得到 formOf 提示条（主控 D 节裁决第 4 点）。 */
  private resolveSubmit(r: HomeResult): void {
    if (r.exact !== null) {
      this.openEnWord(this.pinnedWord(r));
      return;
    }
    if (r.suggestions.length > 0) {
      this.openEnWord(r.suggestions[0].word);
      return;
    }
    if (r.mode === 'zh' && r.glossWords.length > 0) {
      this.openEnWord(r.glossWords[0].word);
    }
  }

  /** 英文行点击：收起键盘、压栈详情页（词形回退时 word=变化形本身，详情页再查得到提示条）。
   *  悬浮层在 HdsNavigation 之外，压栈瞬间先隐藏（返回时由 onNavBarStateChange 恢复）。 */
  private openEnWord(word: string): void {
    logInfo(`home_open_word word=${word}`);
    this.getUIContext().getFocusController().clearFocus();
    this.navBarVisible = false;
    this.pathStack.pushPathByName('WordDetail', word);
  }

  /** 中文词行点击：进入该中文词的英文候选列表页（同上，先收键盘并隐藏悬浮层） */
  private openZhTerm(term: string): void {
    this.getUIContext().getFocusController().clearFocus();
    this.navBarVisible = false;
    this.glossTerm = term;
    this.pathStack.pushPathByName('GlossWords', term);
  }

  /** 重试词库准备（词库加载失败态） */
  private retryDb(): void {
    const ctx = this.getUIContext().getHostContext() as common.Context;
    DictDb.getInstance().ensureReady(ctx).catch((err: BusinessError) => {
      logError(`home_retry_ready_error code=${err.code} message=${err.message}`);
    });
  }

  // ===== 置顶行显示规则（DESIGN §5.1）=====

  /** 置顶行词目与输入（归一化，不分大小写）不同 → 词形表回退写法 */
  private pinnedIsFallback(r: HomeResult): boolean {
    if (r.exact === null || r.exactFormOf === null) {
      return false;
    }
    return r.exact.word.toLowerCase() !== r.input.toLowerCase();
  }

  private pinnedWord(r: HomeResult): string {
    if (this.pinnedIsFallback(r)) {
      return r.exactFormOf !== null ? r.exactFormOf.form : '';
    }
    return r.exact !== null ? r.exact.word : '';
  }

  private pinnedPhonetic(r: HomeResult): string {
    return this.pinnedIsFallback(r) ? '' : (r.exact !== null ? r.exact.phonetic : '');
  }

  /** 词形回退行 2：{原形}的{类型}；多值类型写成「过去式 / 过去分词」；类型为空写 {原形}的原形（text/DictParse.fallbackGloss，首页与分享页共用） */
  private pinnedGloss(r: HomeResult): string {
    if (!this.pinnedIsFallback(r)) {
      return r.exact !== null ? r.exact.gloss : '';
    }
    return fallbackGloss(r.exactFormOf);
  }

  // ===== 渲染 =====

  /** 输入归一化后为空 → 空输入态 */
  private isInputEmpty(): boolean {
    return normalizeInput(this.input) === '';
  }

  /**
   * 悬浮搜索胶囊：系统 Search，高 40、左右 16（DESIGN §4.1）。
   * 位于页面 Stack 顶层（HdsNavigation 之上）：docked 时悬浮在标题栏渐变模糊幕上，胶囊自身不被
   * 标题栏二次模糊；背景半透明 THIN 材质 + 自带模糊（对标 AppGallery 胶囊）。
   * y 由 docked 驱动：hero 黄金位 ↔ 顶部（状态栏下 8），springMotion 位移动画。
   * 详情页压栈（navBar 隐藏）时整层隐藏，避免悬浮在详情页之上。
   */
  @Builder
  searchCapsuleBuilder() {
    Row() {
      // value 只挂 boxText（程序化填词源），不挂 onChange 回写的 input：真机输入法组合输入下，
      // value 随打字重施加会打断 IME（见 boxText 注释）。组件文本平时由 Search 自己持有。
      Search({ value: this.boxText, placeholder: $r('app.string.home_search_placeholder') })
        .width('100%')
        .height(40)
        .backgroundColor(Color.Transparent)
        .backgroundBlurStyle(BlurStyle.Thin)
        .enterKeyType(EnterKeyType.Search)
        .enablePreviewText(false)
        .onChange((v: string) => this.onInputChanged(v))
        .onSubmit((v: string) => this.onSubmitAction(v))
        .onFocus(() => {
          this.searchFocused = true;
        })
        .onBlur(() => {
          this.searchFocused = false;
        })
    }
    .width('100%')
    .height(40)
    .padding({ left: 16, right: 16 })
    .position({ y: this.docked ? this.statusBarH + DOCK_INSET_TOP : this.heroY })
    .visibility(this.navBarVisible ? Visibility.Visible : Visibility.Hidden)
    .animation({ curve: curves.springMotion() })
  }

  /** hero 态品牌字标：搜索框上方 24；获焦/输入（docked）时整个分支移除，挂透明度转场淡出。
   *  字标同时是"关于"半模态的入口（DESIGN §4.1 v1.6）：透明 Button 包字标，外观与纯文字一致；
   *  热区 = 字标 + 左右 16 / 上下 9（总高 48，§8.2），按压态走系统 Button 默认反馈，
   *  读屏文案「关于 Lexio」。外层 Row 全宽、只负责水平居中且自身不可点——点到字标两侧的空白
   *  仍穿到内容层的失焦逻辑。位置：行高 30 + 上内边距 9 → 顶 y = heroY - 63，字面仍在搜索框上 24。 */
  @Builder
  brandHeroBuilder() {
    Row() {
      Button() {
        Text($r('app.string.app_name'))
          .fontSize(24)
          .lineHeight(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
      }
      .type(ButtonType.Normal)
      .backgroundColor(Color.Transparent)
      .borderRadius(0)
      .padding({ left: 16, right: 16, top: 9, bottom: 9 })
      .constraintSize({ minHeight: 48 })
      .accessibilityText($r('app.string.a11y_home_about'))
      .onClick((): void => {
        logInfo('home_about_open');
        this.aboutVisible = true;
      })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .position({ y: this.heroY - 63 })
    .transition(TransitionEffect.OPACITY.animation({ curve: curves.springMotion() }))
  }

  /** "关于"半模态内容：与详情页标题栏 ⓘ 共用 view/AboutSheet（DESIGN §5.5），参数见 aboutSheetOptions */
  @Builder
  aboutBuilder() {
    AboutSheet()
  }

  /** navDestination builder：注册中文候选页（@Local glossTerm）与词条详情页（第二参数=路由参数，词目字符串） */
  @Builder
  navDestinations(name: string, param: Object) {
    if (name === 'GlossWords') {
      GlossWords({ term: this.glossTerm, pathStack: this.pathStack })
    } else if (name === 'WordDetail') {
      WordDetail({ word: param as string, pathStack: this.pathStack })
    }
  }

  /** 未收录「xxx」：跟随搜索框锚点（DESIGN §4.6：xxx 一级色 Medium，其余二级色）。
   *  注意：不能把 xxx 作为 @Builder 的参数按值传入——ArkUI 按值传参时状态变化不会刷新 builder 内 UI，
   *  会出现「输入框已改、提示文字还停在上一词」的假死（2026-12-05 真机实测）；这里直接读 this.result。 */
  @Builder
  notFoundState() {
    Column() {
      Text() {
        Span($r('app.string.home_not_found_prefix'))
          .fontColor($r('sys.color.font_secondary'))
        Span(this.result !== null ? this.result.input : '')
          .fontColor($r('sys.color.font_primary'))
          .fontWeight(FontWeight.Medium)
        Span($r('app.string.home_not_found_suffix'))
          .fontColor($r('sys.color.font_secondary'))
      }
      .fontSize(14)
      .lineHeight(20)
      .fontWeight(FontWeight.Regular)
      .textAlign(TextAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: this.hintTop })
    .animation({ curve: curves.springMotion() })
  }

  /** 词库准备中：LoadingProgress 20 → 8 → 文案 14/20 二级色，顶部对齐、上边距 64（DESIGN §4.6） */
  @Builder
  preparingState() {
    Column() {
      Row() {
        LoadingProgress()
          .width(20)
          .height(20)
          .color($r('sys.color.font_secondary'))
        Text($r('app.string.home_db_preparing'))
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('sys.color.font_secondary'))
          .margin({ left: 8 })
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: this.hintTop })
    .animation({ curve: curves.springMotion() })
  }

  /** 词库加载失败：文案 + 重试按钮，样式照准备中（主控补充状态） */
  @Builder
  failedState() {
    Column() {
      Text($r('app.string.home_db_failed'))
        .fontSize(14)
        .lineHeight(20)
        .fontColor($r('sys.color.font_secondary'))
      Button($r('app.string.home_retry'))
        .height(40)
        .constraintSize({ minWidth: 96 })
        .margin({ top: 12 })
        .onClick(() => this.retryDb())
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: this.hintTop })
    .animation({ curve: curves.springMotion() })
  }

  /** 英文模式行：置顶精确命中（如有）+ 联想，总行数 ≤ 12（DESIGN §5.1）；
   *  gloss 只在渲染前 squashSpaces 压连续空白（显示层，不改查询输出）。
   *  注意：不能把 this.result 作为参数传入——@Builder 按值传参拿到的是快照引用，
   *  this.result 换新对象时内部仍渲染旧对象（列表停在第一次搜索结果，2026-12-05 真机实测，
   *  与 notFoundState 同根源）；直接读 this.result，null 防护见首行 if。 */
  @Builder
  enItems() {
    if (this.result !== null && this.result.mode === 'en') {
      if (this.result.exact !== null) {
        ListItem() {
          SuggestionRow({
            word: this.pinnedWord(this.result),
            phonetic: this.pinnedPhonetic(this.result),
            gloss: squashSpaces(this.pinnedGloss(this.result)),
            showDivider: this.result.suggestions.length > 0,
            onTap: (): void => this.openEnWord(this.pinnedWord(this.result!))
          })
        }
      }
      ForEach(this.result.suggestions, (s: Suggestion, idx: number) => {
        ListItem() {
          SuggestionRow({
            word: s.word,
            phonetic: s.phonetic,
            gloss: squashSpaces(s.gloss),
            showDivider: idx < this.result!.suggestions.length - 1,
            onTap: (): void => this.openEnWord(s.word)
          })
        }
      }, (s: Suggestion, idx: number) => `${idx}_${s.word}`)
    }
  }

  /** 中文模式行：英文候选（≤12）→ 分组小标题（仅当有前缀命中）→ 中文词行（≤8，DESIGN §5.1 / §4.3）。
   *  同 enItems：直接读 this.result，不按值传参（快照引用不随新结果刷新）。 */
  @Builder
  zhItems() {
    if (this.result !== null) {
      ForEach(this.result.glossWords, (s: Suggestion, idx: number) => {
        ListItem() {
          SuggestionRow({
            word: s.word,
            phonetic: s.phonetic,
            gloss: squashSpaces(s.gloss),
            showDivider: idx < this.result!.glossWords.length - 1 || this.result!.prefixTerms.length > 0,
            onTap: (): void => this.openEnWord(s.word)
          })
        }
      }, (s: Suggestion, idx: number) => `en_${idx}_${s.word}`)
      if (this.result.prefixTerms.length > 0) {
        ListItem() {
          Text($r('app.string.zh_prefix_group', this.result.input))
            .fontSize(14)
            .lineHeight(19)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_tertiary'))
            .padding({ left: 16, right: 16, top: 12, bottom: 4 })
            .width('100%')
        }
        ForEach(this.result.prefixTerms, (t: string, idx: number) => {
          ListItem() {
            GlossTermRow({
              term: t,
              showDivider: idx < this.result!.prefixTerms.length - 1,
              onTap: (): void => this.openZhTerm(t)
            })
          }
        }, (t: string, idx: number) => `zh_${idx}_${t}`)
      }
    }
  }

  /** 是否处于"词库不可用"状态（NOT_READY 只在 ensureReady 生效前的极短窗口出现，同按准备中显示） */
  private isDbBusy(): boolean {
    return this.dbState === DictDbState.NOT_READY || this.dbState === DictDbState.PREPARING;
  }

  build() {
    // 页面顶层 Stack：HdsNavigation（内容 + 常驻透明标题栏的渐变雾幕）在下，搜索胶囊悬浮层在上
    Stack() {
      HdsNavigation(this.pathStack) {
        Stack() {
          // ===== 内容层：提示块跟随搜索框锚点；结果列表全屏滚动（行从标题栏下穿过被雾化） =====
          if (this.isDbBusy()) {
            this.preparingState()
          } else if (this.dbState === DictDbState.FAILED) {
            this.failedState()
          } else if (this.isInputEmpty()) {
            if (!this.searchFocused) {
              this.brandHeroBuilder()
            }
            // 空输入 · 搜索框已获焦：什么都不显示（DESIGN §4.6）
          } else if (this.result !== null && this.result.mode === 'en') {
            if (this.result.exact === null && this.result.suggestions.length === 0) {
              this.notFoundState()
            } else {
              this.suggestionList()
            }
          } else if (this.result !== null && this.result.mode === 'zh') {
            if (this.result.glossWords.length === 0 && this.result.prefixTerms.length === 0) {
              this.notFoundState()
            } else {
              this.suggestionList()
            }
          }
          // 输入非空但结果尚未返回：保持页面底色，等待结果
        }
        .width('100%')
        .height('100%')
        .alignContent(Alignment.Top)
        .onClick(() => this.getUIContext().getFocusController().clearFocus())
      }
      .width('100%')
      .height('100%')
      // 常驻透明标题栏 = 原生渐变雾幕（DESIGN §4.1 v1.2）：GRADIENT_BLUR 空间渐变，
      // 蒙层向标题栏下多伸 40vp 做羽化；不跟滚动量过渡（enableScrollEffect=false），雾幕常驻。
      .titleBar({
        style: {
          scrollEffectOpts: {
            enableScrollEffect: false,
            scrollEffectType: ScrollEffectType.GRADIENT_BLUR
          },
          originalStyle: {
            backgroundStyle: {
              // 纯模糊无底色（API 26 起支持自定义；不设会是 #99000000 的暗底）
              backgroundColor: Color.Transparent,
              maskExtraHeight: FOG_MASK_EXTRA_VP,
              blurRadius: FOG_BLUR_RADIUS
            }
          },
          // 默认 ADAPTIVE 会跟随系统性能档位，只有"精美"档才生效；这里显式打开保证一致性
          blurStrategy: BlurStrategy.ENABLE
        },
        content: {
          // 零宽空格占位：保证标题栏存在（无标题且无返回键时系统可能不渲染标题栏）
          title: { mainTitle: '\u200B' }
        }
      })
      .titleMode(HdsNavigationTitleMode.MINI)
      .hideBackButton(true)
      // 顶：让内容从屏幕顶开始（被雾幕盖住）；底：让列表铺到屏幕物理底边（导航条只作悬浮指示条压在上面）
      .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
      .navDestination(this.navDestinations)
      .backgroundColor($r('sys.color.background_primary'))
      .onNavBarStateChange((visible: boolean) => {
        this.navBarVisible = visible;
      })

      // ===== 悬浮层（在 HdsNavigation 之上，不被标题栏模糊）：搜索胶囊 =====
      this.searchCapsuleBuilder()
    }
    .width('100%')
    // 页面默认只占安全区（去掉状态栏与导航条后 731vp）；ignoreLayoutSafeArea 只改位置不改尺寸，
    // 所以高度显式给整屏 pageH，块体才能一路铺到屏幕物理底边（导航条只作悬浮指示条压在上面）
    .height(this.pageH)
    .alignContent(Alignment.Top)
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    // "关于"半模态（入口：hero 字标）：挂在页面根 Stack 上，参数与详情页同一份
    .bindSheet(this.aboutVisible!!, this.aboutBuilder(),
      aboutSheetOptions((): void => {
        this.aboutVisible = false;
      }))
  }

  /** 结果列表：全屏滚动，首行上沿正好贴住雾幕下沿（羽化带外沿），块体一路铺到屏幕底边；
   *  上滑行从标题栏下穿过被渐变模糊（DESIGN §3 / §4.1）。
   *  顶部留白必须做成滚动内容里的第一个空 item——ArkUI 的 List.padding 是视口内缩（内容会被
   *  硬裁在留白下沿，永远滚不到标题栏下面），会让原生渐变模糊没有东西可糊。
   *  底部同理（v1.3 边界规则）：视口不做 padding 内缩，末尾滚动留白做成最后一个空 item，
   *  列表块体一路铺到屏幕物理底边（导航指示条只作悬浮条压在上面）。 */
  @Builder
  suggestionList() {
    List({ scroller: this.listScroller }) {
      ListItem() {
        Column().width('100%').height(this.fogBottom)
      }
      if (this.result !== null && this.result.mode === 'en') {
        this.enItems()
      } else if (this.result !== null) {
        this.zhItems()
      }
      ListItem() {
        Column().width('100%').height(32)
      }
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }
}
