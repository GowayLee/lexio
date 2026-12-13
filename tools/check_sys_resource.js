#!/usr/bin/env node
// 校验系统资源名是否存在于 SDK 资源表：node tools/check_sys_resource.js <color|float|symbol|string|media> [名字...]
const path = require('path');

const [segment, ...names] = process.argv.slice(2);
if (!segment) {
  console.error('用法: node tools/check_sys_resource.js <color|float|symbol|string|media> [名字...]');
  process.exit(2);
}

const sdkHome = process.env.DEVECO_SDK_HOME
  || (process.env.DEVECO_CLI_CLT_PATH ? path.join(process.env.DEVECO_CLI_CLT_PATH, 'sdk') : '');
if (!sdkHome) {
  console.error('错误: 请先设置环境变量 DEVECO_SDK_HOME 或 DEVECO_CLI_CLT_PATH');
  process.exit(2);
}

const defaultSdkDir = path.join(sdkHome, 'default');
const ohResources = require(path.join(defaultSdkDir, 'openharmony/ets/build-tools/ets-loader/sysResource.js')).sys;
const hmsResources = require(path.join(defaultSdkDir, 'hms/ets/sysResource.js')).sys;
const hasResource = (table, name) => Boolean(table[segment]) && Object.prototype.hasOwnProperty.call(table[segment], name);

if (names.length === 0) {
  const keys = new Set([...Object.keys(ohResources[segment] || {}), ...Object.keys(hmsResources[segment] || {})]);
  console.log([...keys].sort().join('\n'));
} else {
  for (const name of names) {
    const inOh = hasResource(ohResources, name);
    const inHms = hasResource(hmsResources, name);
    console.log(`${segment}.${name}: ${inOh || inHms ? '✓' : '✗ MISSING'}${inOh ? ' oh' : ''}${inHms ? ' hms' : ''}`);
  }
}
