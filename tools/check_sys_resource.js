// 校验系统资源名是否存在于 SDK 资源表: node checkres.js <段> <名字>... ; 段 = color|float|symbol|string|media
const root = '/home/haurynlee/00-workspace/hm/command-line-tools/sdk/default/';
const oh = require(root + 'openharmony/ets/build-tools/ets-loader/sysResource.js').sys;
const hms = require(root + 'hms/ets/sysResource.js').sys;
const [seg, ...names] = process.argv.slice(2);
const has = (o, n) => o[seg] && Object.prototype.hasOwnProperty.call(o[seg], n);
if (names.length === 0) {
  const keys = new Set([...Object.keys(oh[seg] || {}), ...Object.keys(hms[seg] || {})]);
  console.log([...keys].sort().join('\n'));
} else {
  for (const n of names) {
    const a = has(oh, n), b = has(hms, n);
    console.log(`${seg}.${n}: ${a || b ? '✓' : '✗ MISSING'}${a ? ' oh' : ''}${b ? ' hms' : ''}`);
  }
}
