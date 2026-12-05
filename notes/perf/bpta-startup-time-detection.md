# 启动耗时类问题检测方法

## 启动时延检测

启动耗时事件用于度量应用在系统可感知阶段的启动过程耗时。应用订阅此事件后，每次启动都会返回启动耗时的数据，其中包括点击时间和动效结束时间。可通过大数据分析这些数据来判断启动耗时是否处于健康状态。启动耗时检测的原理详见[启动耗时事件检测](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/perf-detection.md)的启动耗时事件检测章节。此外，订阅者可以自行设置结束时间，以获取定制化的启动耗时数据。具体事件定义请参阅[启动耗时事件介绍](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/hiappevent-watcher-app-launch-event.md)。开发者可以通过HiAppEvent接口[订阅启动耗时事件（ArkTS）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/hiappevent-watcher-app-launch-arkts.md)，以获取维护和测试所需的信息。


