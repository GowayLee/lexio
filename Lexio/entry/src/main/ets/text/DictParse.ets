/**
 * 展示用解析纯函数（手册 §8.6 一行释义、§8.7 释义卡 / 词形 / 标签 / 音标；DESIGN.md 2.5）。
 *
 * 详情页、首页列表行、分享页共用。不碰数据库、不碰 ArkUI。覆盖：
 *  - firstLine      8.6：第一个非空行（跳过空白行）
 *  - oneLineGloss   8.6：translation 第一行，为空取 definition 第一行
 *  - fallbackGloss  词形回退行第 2 行文案（首页置顶行 / 分享列表行共用）
 *  - splitPos       8.7：词性前缀拆分（前缀后必须有正文，否则整行按无前缀处理）
 *  - parseCards     8.7：释义卡分组（相邻且词性相同的行归同一张卡）
 *  - parseForms     8.7：词形变化（忽略 0:/1: 与空词形，按固定类型顺序）
 *  - parseTags      8.7：考试标签（固定八个，按固定顺序）
 *  - decodeKindCode 8.2：exchange 里 1: 类型码 → "过去式/过去分词" 这类多值 kind
 *  - wrapPhonetic   DESIGN 2.5：音标包成 /音标/；已以 / 或 [ 开头原样；空串返回空串
 *  - splitDefTokens 8.7：英文释义一行切词（可点词 / 不可点片段；详情页与分享页共用）
 *  - squashSpaces   显示层：连续空白压成一个半角空格（只在 Text 渲染前调用，不参与查询与对照比对）
 */

import { DefCard, FormItem, ExamTag, FormOf } from '../model/DictTypes';

/** 8.7 词性前缀：comb.form 或 1–8 段 `xxx.`（可带 / 连接，如 vt./vi.）；前缀后不强制空格（vt.打倒） */
const POS_RE = /^(?:comb\.form|[A-Za-z]{1,8}\.(?:\/[A-Za-z]{1,8}\.)*)\s*/;

/** 类型码的固定显示顺序（与 forms.kind 多值的连接顺序一致，tools/README 五-1） */
const CODE_ORDER: string[] = ['p', 'i', 'd', 's', '3', 'r', 't'];

/** 考试标签的固定顺序与文案（8.7） */
const TAG_LABELS: string[][] = [
  ['zk', '中考'], ['gk', '高考'], ['cet4', '四级'], ['cet6', '六级'],
  ['ky', '考研'], ['ielts', '雅思'], ['toefl', '托福'], ['gre', 'GRE']
];

/** exchange 类型码 → 中文类型名（不认识的码返回空串） */
function codeToKind(code: string): string {
  switch (code) {
    case 'p':
      return '过去式';
    case 'i':
      return '现在分词';
    case 'd':
      return '过去分词';
    case 's':
      return '复数';
    case '3':
      return '第三人称单数';
    case 'r':
      return '比较级';
    case 't':
      return '最高级';
    default:
      return '';
  }
}

/** 8.6：第一个非空行（trim 后非空；没有则空串） */
export function firstLine(text: string): string {
  const lines = text.split('\n');
  for (const line of lines) {
    const t = line.trim();
    if (t !== '') {
      return t;
    }
  }
  return '';
}

/** 8.6 一行释义：translation 第一行，为空取 definition 第一行（保留词性前缀） */
export function oneLineGloss(translation: string, definition: string): string {
  const t = firstLine(translation);
  return t !== '' ? t : firstLine(definition);
}

/**
 * 词形回退行的第 2 行文案（首页置顶行 / 分享列表行共用，DESIGN §5.1 / §5.4）：
 * `{原形}的{类型}`；kind 可多值（"过去式/过去分词"）显示为「过去式 / 过去分词」；kind 为空 → `{原形}的原形`。
 * formOf 为 null 返回空串（调用方此时不该用本函数）。
 */
export function fallbackGloss(formOf: FormOf | null): string {
  if (formOf === null) {
    return '';
  }
  const kind = formOf.kind.split('/').join(' / ');
  return kind !== '' ? `${formOf.lemma}的${kind}` : `${formOf.lemma}的原形`;
}

/**
 * 8.7 词性前缀拆分：返回 [词性列, 正文]。
 * 匹配到前缀且后面还有正文 → 词性 = 前缀原文（trim），正文 = 余下部分（trim）；
 * 没匹配到、或前缀后没有正文（整行只有一个 "wife." 参见词）→ 词性为空串，正文 = 整行。
 */
export function splitPos(line: string): string[] {
  const m = line.match(POS_RE);
  if (m !== null) {
    const rest = line.substring(m[0].length);
    if (rest.trim() !== '') {
      return [m[0].trim(), rest.trim()];
    }
  }
  return ['', line];
}

/** 8.7 释义卡分组：按行拆、去空白、丢空行；相邻且词性相同的行归入同一张卡，保持原顺序 */
export function parseCards(text: string): DefCard[] {
  const cards: DefCard[] = [];
  const lines = text.split('\n');
  for (const raw of lines) {
    const line = raw.trim();
    if (line === '') {
      continue;
    }
    const parts = splitPos(line);
    const pos = parts[0];
    const body = parts[1];
    if (cards.length > 0 && cards[cards.length - 1].pos === pos) {
      cards[cards.length - 1].lines.push(body);
    } else {
      const card: DefCard = { pos: pos, lines: [body] };
      cards.push(card);
    }
  }
  return cards;
}

/**
 * 8.7 词形变化：exchange 按 / 拆成 `类型码:词形`。
 * 忽略 0:、1:（变化形词条的回指标记）与空词形；同一类型码取第一个；按固定顺序输出。
 */
export function parseForms(exchange: string): FormItem[] {
  const got = new Map<string, string>();
  const parts = exchange.split('/');
  for (const part of parts) {
    const idx = part.indexOf(':');
    if (idx <= 0) {
      continue;
    }
    const code = part.substring(0, idx);
    const word = part.substring(idx + 1).trim();
    if (word !== '' && codeToKind(code) !== '' && !got.has(code)) {
      got.set(code, word);
    }
  }
  const out: FormItem[] = [];
  for (const c of CODE_ORDER) {
    const w = got.get(c);
    if (w !== undefined) {
      const item: FormItem = { kind: codeToKind(c), word: w };
      out.push(item);
    }
  }
  return out;
}

/** 8.7 标签：tag 按空白拆，只认八个固定码，输出顺序与文案固定 */
export function parseTags(tag: string): ExamTag[] {
  const codes = tag.split(/\s+/);
  const out: ExamTag[] = [];
  for (const pair of TAG_LABELS) {
    if (codes.indexOf(pair[0]) >= 0) {
      const t: ExamTag = { code: pair[0], label: pair[1] };
      out.push(t);
    }
  }
  return out;
}

/**
 * 8.2 第 2 步：exchange 的 1: 类型码 → 多值 kind。
 * 码串是所有 1: 段的拼接（如 "1:p" + "1:d" → "pd"）；按固定顺序取包含的码，用 / 连接（如 "过去式/过去分词"）。
 */
export function decodeKindCode(code: string): string {
  const kinds: string[] = [];
  for (const c of CODE_ORDER) {
    if (code.indexOf(c) >= 0) {
      kinds.push(codeToKind(c));
    }
  }
  return kinds.join('/');
}

/**
 * 显示层专用：连续空白（ASCII 空白 / Tab / 全角空格 U+3000 等，JS \s 全集）压成一个半角空格，并 trim 首尾。
 * 只在把字符串交给 Text 之前调用（Index 联想行 / ShareLookup 列表行 / WordEntryView 释义行与词形）；
 * 不改 oneLineGloss / firstLine / Repository 的任何输出，不影响 223 条对照比对
 * （背景：全库 2,368 条一行释义含连续空白，如 rebbe，列表行会露出大空隙——VALIDATION 待办 16）。
 */
export function squashSpaces(s: string): string {
  return s.replace(/\s+/g, ' ').trim();
}

/** DESIGN 2.5 音标展示：包成 /音标/；已以 / 或 [ 开头的原样；空串返回空串（整行不占位） */
export function wrapPhonetic(p: string): string {
  if (p === '') {
    return '';
  }
  if (p.startsWith('/') || p.startsWith('[')) {
    return p;
  }
  return '/' + p + '/';
}

// ===== 8.7 英文释义切词（可点词）=====

/** 英文释义切词的一个片段：word=true 时是可点词（点击后走 8.2 lookup），false 时是普通片段 */
export interface DefToken {
  text: string;
  word: boolean;
}

/** 是否为英文字母（只认 A–Z a–z） */
function isAsciiLetter(c: string): boolean {
  return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
}

/** 词内连接符：'（直撇）’（弯撇）-（连字符），只允许出现在词内部（两侧都是字母） */
function isWordJoiner(c: string): boolean {
  return c === '\'' || c === '\u2019' || c === '-';
}

/**
 * 8.7 英文释义一行切词：连续英文字母是一个词，词内部允许用 ' ’ - 连接
 * （don't / well-known / e-mail 整体是一个词）；其余字符（标点、数字、空格、其他文字）是不可点片段。
 * 连接符后面跟的不是字母时（如行尾的 "well-"、双连字符 "--"），连接符归前一个词之后的普通片段。
 */
export function splitDefTokens(line: string): DefToken[] {
  const out: DefToken[] = [];
  let plain = '';
  let word = '';
  const flushPlain = (): void => {
    if (plain !== '') {
      out.push({ text: plain, word: false });
      plain = '';
    }
  };
  const flushWord = (): void => {
    if (word !== '') {
      out.push({ text: word, word: true });
      word = '';
    }
  };
  // word 末尾挂着的连接符退回 plain（连接符两侧必须都是字母才算词内连接）
  const stripTrailingJoiners = (): void => {
    let tail = '';
    while (word !== '' && isWordJoiner(word[word.length - 1])) {
      tail = word[word.length - 1] + tail;
      word = word.substring(0, word.length - 1);
    }
    if (tail !== '') {
      plain = tail + plain;
    }
  };
  for (let i = 0; i < line.length; i++) {
    const ch = line[i];
    if (isAsciiLetter(ch)) {
      if (word === '') {
        flushPlain();
      }
      word += ch;
    } else if (isWordJoiner(ch) && word !== '' && i + 1 < line.length && isAsciiLetter(line[i + 1])) {
      // 词内连接：连接符两侧都是字母（don't / well-known）；先挂到词上，之后遇到非字母时再决定去留
      word += ch;
    } else {
      stripTrailingJoiners();
      flushWord();
      plain += ch;
    }
  }
  stripTrailingJoiners();
  flushWord();
  flushPlain();
  return out;
}
