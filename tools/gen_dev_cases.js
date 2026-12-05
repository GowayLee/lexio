#!/usr/bin/env node
/**
 * 把 tools/dump_cases.json 生成为设备端的对照用例表（ArkTS），供查询自检页输出对照数据。
 *
 * 用法（在 lite-dict/ 目录下）：
 *     node tools/gen_dev_cases.js > LiteDict/entry/src/main/ets/common/DevCases.ets
 *
 * 只用 Node 内置模块。生成的文件是纯数据，不含任何逻辑。
 */
const fs = require('fs');
const path = require('path');

const casesPath = path.join(__dirname, 'dump_cases.json');
const cases = JSON.parse(fs.readFileSync(casesPath, 'utf8'));
const KINDS = ['lookup', 'view', 'home', 'resolve'];

let out = '';
out += '/**\n';
out += ' * 查询层对照用例（设备端）。【自动生成，勿手改】\n';
out += ' * 重新生成：node tools/gen_dev_cases.js > LiteDict/entry/src/main/ets/common/DevCases.ets\n';
out += ' * 用途与比对方法见 tools/README.md "查询层对照工具"。\n';
out += ' */\n\n';
out += "export type DumpCaseKind = 'lookup' | 'view' | 'home' | 'resolve';\n\n";
out += 'export interface DumpCase {\n';
out += '  id: string;\n';
out += '  kind: DumpCaseKind;\n';
out += '  /** lookup / view / home 的输入原文；resolve 的分享文本（repeat 已展开） */\n';
out += '  input: string;\n';
out += '  /** 仅 resolve 用：分享数据的 utd 是否为链接类型 */\n';
out += '  link: boolean;\n';
out += '}\n\n';
out += 'export const DUMP_CASES: DumpCase[] = [\n';
let count = 0;
for (const kind of KINDS) {
  for (const c of cases[kind] || []) {
    let input;
    if (kind === 'resolve') {
      input = c.repeat ? c.repeat[0].repeat(c.repeat[1]) : (c.text || '');
    } else {
      input = c.in;
    }
    out += `  { id: ${JSON.stringify(c.id)}, kind: '${kind}', input: ${JSON.stringify(input)}, link: ${c.link ? 'true' : 'false'} },\n`;
    count++;
  }
}
out += '];\n';
process.stdout.write(out);
process.stderr.write(`已生成 ${count} 条用例。\n`);
