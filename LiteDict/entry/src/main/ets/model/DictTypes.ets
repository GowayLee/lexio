/**
 * 数据层与查询层公共类型（手册 §7.1 / §8）。
 */

/** 词库就绪状态（手册 §7.2：notReady / preparing / ready / failed） */
export enum DictDbState {
  /** 尚未开始准备 */
  NOT_READY = 0,
  /** 正在落盘 / 打开 */
  PREPARING = 1,
  /** 可查询 */
  READY = 2,
  /** 准备失败（自愈后仍失败） */
  FAILED = 3
}

/** 词库落盘方式：copy=首次拷贝 / reuse=复用已有文件 / ''=尚未落盘 */
export type ProvisionMode = 'copy' | 'reuse' | '';

/** 首页搜索模式：en=英文 / zh=中文 / ''=空输入 */
export type SearchMode = 'en' | 'zh' | '';

/** meta 表一行（key-value） */
export interface MetaRow {
  key: string;
  value: string;
}

/** 一类查询的基准统计（毫秒） */
export interface BenchStat {
  /** 打点种类：exact / suggest / gloss / glossPrefix / forms */
  kind: string;
  /** 次数 */
  count: number;
  /** 平均耗时 */
  mean: number;
  /** 中位数 */
  p50: number;
  /** 95 分位 */
  p95: number;
  /** 最小 / 最大，便于观察抖动 */
  min: number;
  max: number;
}

/** 状态枚举的中文标签（首页 / 自检页共用） */
export function dictStateLabel(state: DictDbState): string {
  switch (state) {
    case DictDbState.NOT_READY:
      return '未开始';
    case DictDbState.PREPARING:
      return '词库准备中…';
    case DictDbState.READY:
      return '词库就绪';
    case DictDbState.FAILED:
      return '词库准备失败';
    default:
      return '未知';
  }
}

/** dict 表一行（Q1 的全部列，手册 §6.2；列序见 DictRepository.Q1_SQL） */
export interface DictEntry {
  /** 词目（库内原文，大小写混存；比较一律不区分大小写） */
  word: string;
  /** 音标（不带括号的旧式 DJ；展示时经 wrapPhonetic 包 /…/） */
  phonetic: string;
  /** 英文释义（换行分隔） */
  definition: string;
  /** 中文释义（换行分隔） */
  translation: string;
  /** 词形变化原始串，如 p:ran/d:run/0:run/1:d */
  exchange: string;
  /** 柯林斯星级 0–5 */
  collins: number;
  /** 牛津 0/1 */
  oxford: number;
  /** 空格分隔的考试标签 */
  tag: string;
  /** BNC 词频 */
  bnc: number;
  /** 当代词频 */
  frq: number;
  /** 常见度序号，越小越常见 */
  rank: number;
}

/** 词形回退提示（8.2）：ran 是 run 的过去式 */
export interface FormOf {
  /** 变化形：Q1 命中跳原形时 = 库内词条原文；Q5 路径 = 归一化后的输入 */
  form: string;
  /** 原形（dict 库内原文） */
  lemma: string;
  /** 变化类型，可多值如 "过去式/过去分词"；可能为空串 */
  kind: string;
}

/** 8.2 查找结果：hit = 命中的词条本身（列表行显示它）；entry = 要展示的词条；found=false 时全 null */
export interface LookupResult {
  found: boolean;
  hit: DictEntry | null;
  entry: DictEntry | null;
  formOf: FormOf | null;
}

/** 联想 / 候选行（8.3 / 8.4）：gloss 为一行核心义（8.6） */
export interface Suggestion {
  word: string;
  phonetic: string;
  gloss: string;
  rank: number;
}

/** 首页搜索结果（8.1–8.4） */
export interface HomeResult {
  input: string;
  mode: SearchMode;
  exact: Suggestion | null;
  /** 置顶词的词形回退信息：纯变化形跳原形 / Q5 回退时有值（DESIGN §5.1 置顶行 "ran /ræn/ run的过去式" 用）；不进对照形状 */
  exactFormOf: FormOf | null;
  suggestions: Suggestion[];
  glossWords: Suggestion[];
  prefixTerms: string[];
}

/** 释义卡（8.7）：相邻且词性相同的行归一张卡；无词性前缀时 pos 为空串 */
export interface DefCard {
  pos: string;
  lines: string[];
}

/** 词形变化一项（8.7）：kind 如 "过去式"，word 如 "ran" */
export interface FormItem {
  kind: string;
  word: string;
}

/** 考试标签一项（8.7） */
export interface ExamTag {
  code: string;
  label: string;
}

/** 词条详情页数据（toEntryView 的产物，纯派生，手册 §8.7） */
export interface EntryView {
  entry: DictEntry;
  formOf: FormOf | null;
  zhCards: DefCard[];
  enCards: DefCard[];
  forms: FormItem[];
  tags: ExamTag[];
}

/** 分享列表一个命中项（8.5）：hit 为命中的词条本身（Q5 路径为 null）；entry 为要展示的词条 */
export interface ShareHit {
  text: string;
  hit: DictEntry | null;
  entry: DictEntry;
  formOf: FormOf | null;
  /** 汉字段命中的中文词（行内显示如 "瀑布 → waterfall"），英文词为 null */
  zhTerm: string | null;
}

/** 分享解析状态（4.3 页面状态机的数据来源） */
export type ShareState = 'SINGLE' | 'LIST' | 'EMPTY' | 'UNSUPPORTED';

/** 8.5 resolveText 的结果。single：英文整串短语命中时的查找结果；中文整串命中时在 hits 里 */
export interface ShareResolution {
  state: ShareState;
  single: LookupResult | null;
  hits: ShareHit[];
  /** 未收录词（按出现顺序去重，不分大小写） */
  missing: string[];
  /** 未收录词的去重个数 */
  missingTotal: number;
}
