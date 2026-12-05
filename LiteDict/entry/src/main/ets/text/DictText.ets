/**
 * 输入归一化与文本切分纯函数（手册 §8.1 / §8.3–§8.5）。
 *
 * 不碰数据库、不碰 ArkUI。覆盖：
 *  - normalizeInput    8.1：trim + 合并空白 → 去首尾标点与去首尾空白交替剥到不变（不剥 -）→ 截 64 字符后再合并空白 + trim
 *  - isChineseMode     8.1 第 4 步：含至少一个汉字即中文模式
 *  - tokenizeShareText 8.5 第 3 步：英文词 [A-Za-z]+(?:['’-][A-Za-z]+)* 与汉字连续段
 *  - prefixUpperBound  8.3 / 8.4：前缀范围上界 = 前缀末字符码点 + 1（z 的下一个是 { ，NOCASE 排序里合法）
 *  - isLinkText        8.5 第 1 步 / 4.3 UNSUPPORTED：以 http(s):// 开头（大小写无关）
 */

/** 8.1 第 2 步：首尾要剥掉的标点（注意不含 -：库里有 422 个以 - 开头、1,620 个以 - 结尾的词条） */
const STRIP_CHARS = ",.;:!?'\"()[]{}<>" + '，。、；：！？“”‘’（）【】《》〈〉「」『』…·—–';

/** 8.1 第 3 步：归一化后长度上限 */
const MAX_INPUT_LEN = 64;

/** 连续空白（含全角空格等 Unicode 空白）合并为单个半角空格 */
const WS_RE = /\s+/g;

/** 8.1 第 4 步：汉字判定区间 */
const CJK_RE = /[\u4e00-\u9fff]/;

/** 8.5 第 3 步分词：英文词（内部允许 ' ’ - 连接）或汉字连续段 */
const TOKEN_RE = /[A-Za-z]+(?:['’-][A-Za-z]+)*|[\u4e00-\u9fff]+/g;

/** 8.5 第 1 步：链接判定（开头匹配，大小写无关） */
const LINK_RE = /^https?:\/\//i;

/**
 * 等价 Python str.strip(chars)：反复去掉首尾属于 chars 的字符（- 不在 chars 里，不会被剥）。
 */
function stripCharsBoth(s: string, chars: string): string {
  let start = 0;
  let end = s.length;
  while (start < end && chars.indexOf(s.charAt(start)) >= 0) {
    start++;
  }
  while (end > start && chars.indexOf(s.charAt(end - 1)) >= 0) {
    end--;
  }
  return s.substring(start, end);
}

/**
 * 8.1 输入归一化：
 * 1. trim + 合并连续空白；
 * 2. 去首尾标点与去首尾空白**交替进行到不再变化**（不剥 -，词内连字符与撇号保留；
 *    如 "paradigm ," 剥掉逗号后残留尾空格，需再去空白，最终归一成 paradigm）；
 * 3. 超过 64 字符截断，截断后再合并空白 + trim 一次；
 * 4. 归一化后为空 → 调用方视为空输入。
 */
export function normalizeInput(raw: string): string {
  let s = raw.replace(WS_RE, ' ').trim();
  while (true) {
    const t = stripCharsBoth(s, STRIP_CHARS).trim();
    if (t === s) {
      break;
    }
    s = t;
  }
  if (s.length > MAX_INPUT_LEN) {
    s = s.substring(0, MAX_INPUT_LEN).replace(WS_RE, ' ').trim();
  }
  return s;
}

/** 8.1 第 4 步：含至少一个汉字 → 中文模式（[\u4e00-\u9fff]） */
export function isChineseMode(s: string): boolean {
  return CJK_RE.test(s);
}

/** 8.5 第 3 步：分享文本分词，按出现顺序返回英文单词与汉字连续段（长度可为 0 个匹配） */
export function tokenizeShareText(text: string): string[] {
  const m = text.match(TOKEN_RE);
  return m === null ? [] : m;
}

/**
 * 8.3 / 8.4 范围查询上界：前缀末字符码点 + 1。
 * 调用方先自行 lower（英文），中文直接用；两个参数构成 [prefix, upper) 左闭右开区间。
 */
export function prefixUpperBound(prefix: string): string {
  if (prefix.length === 0) {
    return prefix;
  }
  const last = prefix.charCodeAt(prefix.length - 1);
  return prefix.substring(0, prefix.length - 1) + String.fromCharCode(last + 1);
}

/** 8.5：文本以 http(s):// 开头 → UNSUPPORTED（大小写无关，只看开头） */
export function isLinkText(text: string): boolean {
  return LINK_RE.test(text);
}
