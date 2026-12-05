/**
 * 对照输出的对象形状与转换（阶段 C；与 tools/oracle_query.py 的 lookup_dump / view_dump / home / resolve /
 * hit 函数逐字段一致：字段名、类型、数组顺序一致，空值一律 null——undefined 会被 JSON.stringify 丢键）。
 *
 * 仅查询自检页（pages/DevRepoCheck）使用；形状定义以 tools/oracle_query.py 为准，改一边必须同步另一边。
 */
import { LookupResult, EntryView, HomeResult, ShareResolution, Suggestion, DefCard, FormItem, ExamTag, FormOf } from '../model/DictTypes';
import { normalizeInput } from '../text/DictText';

/** lookup / view 未命中：只有 input 与 found 两个键 */
export interface LookupDumpMiss {
  input: string;
  found: boolean;
}

/** oracle lookup_dump 命中形状（Q5 路径 hitWord 为 null） */
export interface LookupDumpHit {
  input: string;
  found: boolean;
  hitWord: string | null;
  word: string;
  phonetic: string;
  collins: number;
  oxford: number;
  tag: string;
  rank: number;
  exchange: string;
  formOf: FormOf | null;
}

/** oracle view_dump 命中形状 */
export interface ViewDumpHit {
  input: string;
  found: boolean;
  word: string;
  phonetic: string;
  collins: number;
  oxford: number;
  zhCards: DefCard[];
  enCards: DefCard[];
  forms: FormItem[];
  tags: ExamTag[];
}

/** oracle home 形状（空输入 mode 为 null） */
export interface HomeDump {
  input: string;
  mode: string | null;
  exact: Suggestion | null;
  suggestions: Suggestion[];
  glossWords: Suggestion[];
  prefixTerms: string[];
}

/** oracle hit 形状（resolve 列表项的精简形状） */
export interface HitDump {
  text: string;
  hitWord: string | null;
  word: string;
  rank: number;
  kind: string | null;
  zh: string | null;
}

/** oracle resolve 形状 */
export interface ResolveDump {
  state: string;
  single: LookupDumpHit | null;
  hits: HitDump[];
  missing: string[];
  missingTotal: number;
}

/** LookupResult → oracle lookup_dump 命中形状的值；未命中返回 null */
export function lookupDumpValue(input: string, r: LookupResult): LookupDumpHit | null {
  if (!r.found || r.entry === null) {
    return null;
  }
  const e = r.entry;
  const v: LookupDumpHit = {
    input: normalizeInput(input),
    found: true,
    hitWord: r.hit !== null ? r.hit.word : null,
    word: e.word,
    phonetic: e.phonetic,
    collins: e.collins,
    oxford: e.oxford,
    tag: e.tag,
    rank: e.rank,
    exchange: e.exchange,
    formOf: r.formOf
  };
  return v;
}

/** LookupResult → JSON（未命中输出 {input, found:false}，不带任何多余键） */
export function lookupDumpJson(input: string, r: LookupResult): string {
  const norm = normalizeInput(input);
  const v = lookupDumpValue(input, r);
  if (v === null) {
    const miss: LookupDumpMiss = { input: norm, found: false };
    return JSON.stringify(miss);
  }
  return JSON.stringify(v);
}

/** EntryView → JSON（oracle view_dump） */
export function viewDumpJson(input: string, v: EntryView | null): string {
  const norm = normalizeInput(input);
  if (v === null) {
    const miss: LookupDumpMiss = { input: norm, found: false };
    return JSON.stringify(miss);
  }
  const e = v.entry;
  const o: ViewDumpHit = {
    input: norm,
    found: true,
    word: e.word,
    phonetic: e.phonetic,
    collins: e.collins,
    oxford: e.oxford,
    zhCards: v.zhCards,
    enCards: v.enCards,
    forms: v.forms,
    tags: v.tags
  };
  return JSON.stringify(o);
}

/** HomeResult → JSON（空输入的 mode 输出 null，与参照一致） */
export function homeDumpJson(h: HomeResult): string {
  const o: HomeDump = {
    input: h.input,
    mode: h.mode === '' ? null : h.mode,
    exact: h.exact,
    suggestions: h.suggestions,
    glossWords: h.glossWords,
    prefixTerms: h.prefixTerms
  };
  return JSON.stringify(o);
}

/** ShareResolution → JSON（hits 精简为 oracle hit 形状；single 转成 lookup_dump 形状） */
export function resolveDumpJson(input: string, res: ShareResolution): string {
  const hits: HitDump[] = [];
  for (const h of res.hits) {
    const hd: HitDump = {
      text: h.text,
      hitWord: h.hit !== null ? h.hit.word : null,
      word: h.entry.word,
      rank: h.entry.rank,
      kind: h.formOf !== null ? h.formOf.kind : null,
      zh: h.zhTerm
    };
    hits.push(hd);
  }
  const single = res.single !== null ? lookupDumpValue(input, res.single) : null;
  const o: ResolveDump = {
    state: res.state,
    single: single,
    hits: hits,
    missing: res.missing,
    missingTotal: res.missingTotal
  };
  return JSON.stringify(o);
}
