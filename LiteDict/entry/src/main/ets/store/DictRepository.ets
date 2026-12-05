/**
 * 查询层单例（手册 §8.1–§8.5，阶段 C）：唯一入口 DictRepository.getInstance()。
 *
 * 取数只走 DictDb.getInstance().query(sql, bindArgs)；SQL 与手册 §8.2–§8.4 一字不差，
 * 参数一律 ? 绑定；每个 ResultSet 用完立即 close。生产路径不打逐条查询日志
 * （query_ms 基准打点只在 pages/DevRepoCheck 自检页里做）。
 *
 * 三种入口（首页 / 分享页 / 详情页点词）共用同一个 lookup（§8.2）：
 *   hit   = 命中的词条本身（列表行、首页置顶行显示它，如 ran · run 的过去式）；
 *   entry = 要展示的词条（命中是纯变化形时跳原形，否则就是 hit）；
 *   formOf= 存在时详情页顶部显示提示条。
 * Q5 路径没有 hit（未命中变化形词条，直接给出原形）。
 */
import { relationalStore } from '@kit.ArkData';
import { DictDb } from './DictDb';
import {
  DictEntry, FormOf, LookupResult, Suggestion, HomeResult,
  EntryView, ShareHit, ShareResolution
} from '../model/DictTypes';
import { normalizeInput, isChineseMode, prefixUpperBound, isLinkText, tokenizeShareText } from '../text/DictText';
import { firstLine, oneLineGloss, parseCards, parseForms, parseTags, decodeKindCode } from '../text/DictParse';

/** 8.2 Q1 精确（主键 NOCASE；列序固定 0–10） */
const Q1_SQL = 'SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank '
  + 'FROM dict WHERE word = ? LIMIT 1';

/** 8.3 Q2 前缀 + 常见度（第一个 ? = 小写前缀，第二个 ? = 前缀末字符码点 +1） */
const Q2_SQL = 'SELECT word, phonetic, translation, rank FROM dict '
  + 'WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12';

/** 8.4 Q3 中文精确：输入词与"输入词 + 的"合并去重后统一按词频排（两个 ? 依次是 输入、输入 || '的'） */
const Q3_SQL = 'SELECT d.word, d.phonetic, d.translation, d.rank '
  + 'FROM gloss g JOIN dict d ON d.word = g.word '
  + 'WHERE g.term IN (?, ?) '
  + 'GROUP BY d.word '
  + 'ORDER BY (MIN(CASE WHEN g.frq > 0 THEN g.frq END)) IS NULL, '
  + 'MIN(CASE WHEN g.frq > 0 THEN g.frq END), '
  + '(MIN(CASE WHEN g.bnc > 0 THEN g.bnc END)) IS NULL, '
  + 'MIN(CASE WHEN g.bnc > 0 THEN g.bnc END), '
  + 'd.word LIMIT 12';

/** 8.4 Q4 中文前缀（DISTINCT 去重 + term != 输入；三个 ? 依次是 输入、上界、输入） */
const Q4_SQL = 'SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ? '
  + 'ORDER BY length(term), term LIMIT 8';

/** 8.2 Q5 词形回退（不加 LIMIT：一个变化形可能对应多个原形，按 forms 主键顺序逐个试探） */
const Q5_SQL = 'SELECT lemma, kind FROM forms WHERE form = ?';

/** 8.2 第 2 步：forms (form, lemma) 行的 kind（跳原形时优先用它，取不到再解码 1: 类型码） */
const FORM_KIND_SQL = 'SELECT kind FROM forms WHERE form = ? AND lemma = ?';

/** 8.3 联想行数上限（含置顶精确命中） */
const SUGGEST_LIMIT = 12;
/** 8.4 中文候选上限 */
const GLOSS_LIMIT = 12;
/** 8.4 中文前缀词上限 */
const PREFIX_LIMIT = 8;
/** 8.5 第 6 步：分享列表最多条数 */
const SHARE_LIMIT = 20;
/** 8.5 第 4 步：最长短语匹配的词数 */
const PHRASE_MAX = 3;
/** 8.5 第 7 步：分享文本最多处理前 2000 字符 */
const SHARE_MAX_CHARS = 2000;

/** 读出 Q1 的一行（列序 0–10 与 Q1_SQL 一致；各列 NOT NULL，无需判空） */
function readEntry(rs: relationalStore.ResultSet): DictEntry {
  const e: DictEntry = {
    word: rs.getString(0),
    phonetic: rs.getString(1),
    definition: rs.getString(2),
    translation: rs.getString(3),
    exchange: rs.getString(4),
    collins: rs.getLong(5),
    oxford: rs.getLong(6),
    tag: rs.getString(7),
    bnc: rs.getLong(8),
    frq: rs.getLong(9),
    rank: rs.getLong(10)
  };
  return e;
}

/** Q2 / Q3 的一行 → Suggestion（这两条 SQL 不取 definition，gloss 只看 translation 第一行） */
function rowSuggestion(word: string, phonetic: string, translation: string, rank: number): Suggestion {
  const s: Suggestion = { word: word, phonetic: phonetic, gloss: firstLine(translation), rank: rank };
  return s;
}

/** 8.2 第 2 步跳原形的结果（原形词条 + 提示信息） */
interface FormRedirect {
  entry: DictEntry;
  formOf: FormOf;
}

export class DictRepository {
  private static instance?: DictRepository;

  static getInstance(): DictRepository {
    if (!DictRepository.instance) {
      DictRepository.instance = new DictRepository();
    }
    return DictRepository.instance;
  }

  private constructor() {
  }

  // ===== 基础查询 =====

  /** Q1：精确查一个词条（NOCASE 大小写无关）；未命中返回 null */
  private async q1(word: string): Promise<DictEntry | null> {
    const rs = await DictDb.getInstance().query(Q1_SQL, [word]);
    let e: DictEntry | null = null;
    if (rs.goToFirstRow()) {
      e = readEntry(rs);
    }
    rs.close();
    return e;
  }

  /** Q5：一个变化形对应的全部 (lemma, kind) 行，按 forms 主键 (form, lemma) 顺序 */
  private async q5(form: string): Promise<FormOf[]> {
    const rs = await DictDb.getInstance().query(Q5_SQL, [form]);
    const out: FormOf[] = [];
    while (rs.goToNextRow()) {
      const f: FormOf = { form: form, lemma: rs.getString(0), kind: rs.getString(1) };
      out.push(f);
    }
    rs.close();
    return out;
  }

  /** 8.2 Q2：前缀联想行（prefix 必须已 lower；LIMIT 固定 12，见 Q2_SQL） */
  private async q2Rows(prefixLower: string): Promise<Suggestion[]> {
    const args: Array<relationalStore.ValueType> = [prefixLower, prefixUpperBound(prefixLower)];
    const rs = await DictDb.getInstance().query(Q2_SQL, args);
    const out: Suggestion[] = [];
    while (rs.goToNextRow()) {
      out.push(rowSuggestion(rs.getString(0), rs.getString(1), rs.getString(2), rs.getLong(3)));
    }
    rs.close();
    return out;
  }

  // ===== 8.2 英文精确查询与词形回退 =====

  /**
   * 8.2 全流程。归一化原样 Q1（大小写无关）→ 未命中且含 - 换空格再查 → 含空格换 - 再查
   * （命中后同样过"纯变化形跳原形"）→ 仍未命中走 Q5 → 都没有 → found=false。
   */
  async lookup(raw: string): Promise<LookupResult> {
    const notFound: LookupResult = { found: false, hit: null, entry: null, formOf: null };
    const w = normalizeInput(raw);
    if (w === '') {
      return notFound;
    }
    let e = await this.q1(w);
    if (e === null && w.indexOf('-') >= 0) {
      e = await this.q1(w.replace(/-/g, ' '));
    }
    if (e === null && w.indexOf(' ') >= 0) {
      e = await this.q1(w.replace(/ /g, '-'));
    }
    if (e !== null) {
      const redirect = await this.formRedirect(e);
      if (redirect !== null) {
        const hitRes: LookupResult = { found: true, hit: e, entry: redirect.entry, formOf: redirect.formOf };
        return hitRes;
      }
      const plain: LookupResult = { found: true, hit: e, entry: e, formOf: null };
      return plain;
    }
    // Q5：先丢掉 lemma 与输入仅大小写不同的行；再按主键顺序取第一个 lemma 在库里的行（孤儿原形跳过）
    const cands = await this.q5(w);
    for (const c of cands) {
      if (c.lemma.toLowerCase() === w.toLowerCase()) {
        continue;
      }
      const le = await this.q1(c.lemma);
      if (le !== null) {
        const q5Res: LookupResult = {
          found: true,
          hit: null,
          entry: le,
          formOf: { form: w, lemma: le.word, kind: c.kind }
        };
        return q5Res;
      }
    }
    return notFound;
  }

  /**
   * 8.2 第 2 步：命中的词条是纯变化形（exchange 含 0:原形）时，三条全部满足才跳原形：
   * 原形 ≠ 词目（自指不算）；collins=0 且 oxford=0（自身无独立词条分量，better/gone 照常展示自己）；
   * 原形在 dict 里存在（孤儿原形照常展示自己）。
   * 返回 entry.formOf.form 取词条库内原文大小写；kind 优先取 forms (form, lemma) 行，取不到再解码 1: 码。
   */
  private async formRedirect(e: DictEntry): Promise<FormRedirect | null> {
    const parts = e.exchange.split('/');
    let lemma: string | null = null;
    let codes = '';
    for (const p of parts) {
      if (lemma === null && p.startsWith('0:')) {
        lemma = p.substring(2);
      }
      if (p.startsWith('1:')) {
        codes += p.substring(2);
      }
    }
    if (lemma === null || lemma.toLowerCase() === e.word.toLowerCase() || e.collins > 0 || e.oxford === 1) {
      return null;
    }
    const le = await this.q1(lemma);
    if (le === null) {
      return null;
    }
    let kind = await this.formsKind(e.word, lemma);
    if (kind === '') {
      kind = decodeKindCode(codes);
    }
    const res: FormRedirect = {
      entry: le,
      formOf: { form: e.word, lemma: le.word, kind: kind }
    };
    return res;
  }

  /** forms (form, lemma) 行的 kind；无行或空串返回 '' */
  private async formsKind(form: string, lemma: string): Promise<string> {
    const rs = await DictDb.getInstance().query(FORM_KIND_SQL, [form, lemma]);
    let kind = '';
    if (rs.goToFirstRow()) {
      kind = rs.getString(0);
    }
    rs.close();
    return kind;
  }

  // ===== 展示视图（纯派生）=====

  /** 词条详情页数据：释义卡 / 词形 / 标签全部从词条字段派生（§8.7，text/DictParse）；未命中返回 null */
  toEntryView(r: LookupResult): EntryView | null {
    if (!r.found || r.entry === null) {
      return null;
    }
    const e = r.entry;
    const v: EntryView = {
      entry: e,
      formOf: r.formOf,
      zhCards: parseCards(e.translation),
      enCards: parseCards(e.definition),
      forms: parseForms(e.exchange),
      tags: parseTags(e.tag)
    };
    return v;
  }

  // ===== 8.3 英文联想 =====

  /**
   * 8.3 联想（不含精确命中）：Q2 按常见度取 12 行，去掉与精确命中同词的行（不分大小写），
   * 再截到 12 - (有精确命中 ? 1 : 0)，保证总行数 ≤ 12。最短前缀 2 字符，1 字符不出联想。
   */
  async suggest(prefix: string, limit: number = SUGGEST_LIMIT): Promise<Suggestion[]> {
    const s = normalizeInput(prefix);
    if (s.length < 2 || isChineseMode(s)) {
      return [];
    }
    const exact = await this.q1(s);
    const rows = await this.q2Rows(s.toLowerCase());
    const filtered = exact !== null
      ? rows.filter((x: Suggestion): boolean => x.word.toLowerCase() !== exact.word.toLowerCase())
      : rows;
    const cap = SUGGEST_LIMIT - (exact !== null ? 1 : 0);
    return filtered.slice(0, cap).slice(0, limit);
  }

  // ===== 8.4 中文反查 =====

  /**
   * 8.4 Q3：输入词与"输入词 + 的"两参数合并（IN (?, ?)），SQL 内统一按词频排（词频优先不用 rank，
   * MIN(CASE) 取同词在两词下最小的正词频），前端不再排序。gloss 只看 translation 第一行。
   */
  async glossCandidates(term: string, limit: number = GLOSS_LIMIT): Promise<Suggestion[]> {
    const args: Array<relationalStore.ValueType> = [term, term + '的'];
    const rs = await DictDb.getInstance().query(Q3_SQL, args);
    const out: Suggestion[] = [];
    while (rs.goToNextRow()) {
      out.push(rowSuggestion(rs.getString(0), rs.getString(1), rs.getString(2), rs.getLong(3)));
    }
    rs.close();
    return out.slice(0, limit);
  }

  /** 8.4 Q4：以输入词开头的中文词（DISTINCT 去重；排除输入词自己；短在前） */
  async glossPrefixTerms(term: string, limit: number = PREFIX_LIMIT): Promise<string[]> {
    const args: Array<relationalStore.ValueType> = [term, prefixUpperBound(term), term];
    const rs = await DictDb.getInstance().query(Q4_SQL, args);
    const out: string[] = [];
    while (rs.goToNextRow()) {
      out.push(rs.getString(0));
    }
    rs.close();
    return out.slice(0, limit);
  }

  // ===== 首页 =====

  /**
   * 首页搜索（8.1–8.4）。英文：精确命中置顶（Q1 命中显示词条本身，Q5 路径显示原形）+
   * 联想（≥2 字符才查），总行数 ≤ 12；中文：glossWords = Q3 前 12，prefixTerms = Q4 前 8。
   * 空输入 mode='' 且各数组为空。
   */
  async searchHome(raw: string): Promise<HomeResult> {
    const s = normalizeInput(raw);
    const out: HomeResult = {
      input: s, mode: '', exact: null, exactFormOf: null,
      suggestions: [], glossWords: [], prefixTerms: []
    };
    if (s === '') {
      return out;
    }
    if (isChineseMode(s)) {
      out.mode = 'zh';
      out.glossWords = await this.glossCandidates(s);
      out.prefixTerms = await this.glossPrefixTerms(s);
      return out;
    }
    out.mode = 'en';
    const r = await this.lookup(s);
    if (r.found) {
      // 置顶行显示命中的词条本身（ran 的情况显示 ran 而不是 run）；Q5 路径没有 hit，显示原形
      const disp = r.hit !== null ? r.hit : (r.entry !== null ? r.entry : null);
      if (disp !== null) {
        const ex: Suggestion = {
          word: disp.word,
          phonetic: disp.phonetic,
          gloss: oneLineGloss(disp.translation, disp.definition),
          rank: disp.rank
        };
        out.exact = ex;
      }
      // 置顶词的词形回退信息（跳原形 / Q5 路径有值），供 UI 显示 "ran · run的过去式"；不进对照形状
      out.exactFormOf = r.formOf;
    }
    if (s.length >= 2) {
      const rows = await this.q2Rows(s.toLowerCase());
      const ex = out.exact;
      const filtered = ex !== null
        ? rows.filter((x: Suggestion): boolean => x.word.toLowerCase() !== ex.word.toLowerCase())
        : rows;
      out.suggestions = filtered.slice(0, SUGGEST_LIMIT - (ex !== null ? 1 : 0));
    }
    return out;
  }

  // ===== 8.5 分享文本解析 =====

  /**
   * 8.5 分享文本解析。isLink = utd 为链接类型（直接 UNSUPPORTED）；
   * 文本以 http(s):// 开头同样 UNSUPPORTED；先截前 2000 字符再 strip。
   */
  async resolveText(text: string, isLink: boolean): Promise<ShareResolution> {
    const res: ShareResolution = { state: 'EMPTY', single: null, hits: [], missing: [], missingTotal: 0 };
    if (isLink) {
      res.state = 'UNSUPPORTED';
      return res;
    }
    const t = text.substring(0, SHARE_MAX_CHARS).trim();
    if (t === '') {
      return res;
    }
    if (isLinkText(t)) {
      res.state = 'UNSUPPORTED';
      return res;
    }
    const units = tokenizeShareText(t);
    // ≤ 4 个词且不含汉字：整串当短语先精确查一次（含 - ↔ 空格互换与跳原形）
    if (units.length >= 1 && units.length <= 4 && !isChineseMode(t)) {
      const r = await this.lookup(t);
      if (r.found) {
        res.state = 'SINGLE';
        res.single = r;
        return res;
      }
    }
    // 整段是一个 ≤ 10 字汉字段：中文精确命中 → SINGLE（首位英文候选的词条，hits 里带 zh）
    if (units.length === 1 && isChineseMode(units[0]) && units[0].length <= 10) {
      const c = await this.glossCandidates(units[0]);
      if (c.length > 0) {
        res.state = 'SINGLE';
        res.hits.push(await this.zhHit(units[0], c[0]));
        return res;
      }
    }
    // 主循环：英文从 3 词窗口到 1 词逐级试（窗口内不得含汉字段），命中跳相应词数；
    // 未命中的单词记 missing（按出现顺序、不分大小写去重）；汉字段 ≤ 10 字查 Q3。
    const hits: ShareHit[] = [];
    const missing: string[] = [];
    const seen = new Set<string>();
    let i = 0;
    while (i < units.length) {
      const u = units[i];
      if (!isChineseMode(u)) {
        let done = false;
        for (let k = PHRASE_MAX; k >= 1; k--) {
          if (i + k <= units.length && !this.windowHasChinese(units, i, k)) {
            const phrase = units.slice(i, i + k).join(' ');
            const r = await this.lookup(phrase);
            if (r.found) {
              hits.push(this.enHit(phrase, r, null));
              i += k;
              done = true;
              break;
            }
          }
        }
        if (!done) {
          const key = u.toLowerCase();
          if (!seen.has(key)) {
            seen.add(key);
            missing.push(u);
          }
          i += 1;
        }
        continue;
      }
      if (u.length <= 10) {
        const c = await this.glossCandidates(u);
        if (c.length > 0) {
          hits.push(await this.zhHit(u, c[0]));
        } else if (!seen.has(u)) {
          seen.add(u);
          missing.push(u);
        }
      }
      // 超过 10 字的汉字段：既不算命中也不进 missing（§8.5 第 3 步）
      i += 1;
    }
    // 第 6 步去重：同一表面词只算一条（不分大小写，保留首次写法）
    const uniq: ShareHit[] = [];
    const surface = new Set<string>();
    for (const h of hits) {
      const key = h.text.toLowerCase();
      if (surface.has(key)) {
        continue;
      }
      surface.add(key);
      uniq.push(h);
    }
    // 汉字段命中的首位英文候选已被展示则丢弃；英文词之间不去重（good 与 best→good 都保留）
    const shown = new Set<string>();
    const kept: ShareHit[] = [];
    for (const h of uniq) {
      if (h.zhTerm !== null && shown.has(h.entry.word.toLowerCase())) {
        continue;
      }
      shown.add(h.entry.word.toLowerCase());
      kept.push(h);
    }
    // 按要展示词条的 rank 降序（生僻词在前；is 按 be 的 rank 排）；JS sort 稳定
    kept.sort((a: ShareHit, b: ShareHit): number => b.entry.rank - a.entry.rank);
    res.hits = kept.slice(0, SHARE_LIMIT);
    res.missing = missing;
    res.missingTotal = missing.length;
    res.state = kept.length > 0 ? 'LIST' : 'EMPTY';
    return res;
  }

  /** 短语窗口 units[i, i+k) 内是否含汉字段（含则该窗口不参与英文短语匹配） */
  private windowHasChinese(units: string[], i: number, k: number): boolean {
    for (let x = i; x < i + k; x++) {
      if (isChineseMode(units[x])) {
        return true;
      }
    }
    return false;
  }

  /** 英文命中项：hit/entry/formOf 直接来自 lookup */
  private enHit(text: string, r: LookupResult, zh: string | null): ShareHit {
    const entry = r.entry !== null ? r.entry : (r.hit !== null ? r.hit : emptyEntry());
    const h: ShareHit = { text: text, hit: r.hit, entry: entry, formOf: r.formOf, zhTerm: zh };
    return h;
  }

  /** 汉字段命中项：展示 Q3 首位候选的词条（gloss JOIN dict 保证词条存在）；hit 与 formOf 均为空 */
  private async zhHit(text: string, top: Suggestion): Promise<ShareHit> {
    let e = await this.q1(top.word);
    if (e === null) {
      // 理论不可达（Q3 已 JOIN dict）；兜底避免空引用
      e = emptyEntry();
      e.word = top.word;
      e.phonetic = top.phonetic;
      e.rank = top.rank;
    }
    const h: ShareHit = { text: text, hit: null, entry: e, formOf: null, zhTerm: text };
    return h;
  }
}

// ===== 空词条兜底（仅在数据异常时出现，正常路径不可达）=====

function emptyEntry(): DictEntry {
  const e: DictEntry = {
    word: '', phonetic: '', definition: '', translation: '', exchange: '',
    collins: 0, oxford: 0, tag: '', bnc: 0, frq: 0, rank: 0
  };
  return e;
}
