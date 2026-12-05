# UI Design Kit简介

UI Design Kit（UI设计套件）是华为提供的符合HarmonyOS Design System规范的UI界面开发套件集合。通过提供多样式的扩展组件、丰富的光影效果，支撑开发者高效构建高端精致的界面（参见[HarmonyOS设计理念](https://developer.huawei.com/consumer/cn/doc/doccenter-ux-design/design-concepts-0000001795698445.md)），确保应用在HarmonyOS全场景设备上达成一致的视觉体验与设计品质，遵循[HarmonyOS设计规范](https://developer.huawei.com/consumer/cn/doc/doccenter-ux-design/general_overview-0000001929599380.md)。

|**扩展组件**|**光影效果**|**多设备适配**|
|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/73/v3/Is9vKR5iSxymGqMtd90eJg/zh-cn_image_0000002779690682.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=AEAB18B086206920F48052BE6786E3FB2E523FFCFC4BC0F70A014B72E4EE036A) 多样化的组件样式|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/55/v3/qx99xlKtTFm4kqice3VGxQ/zh-cn_image_0000002809010303.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=51CE6E7EB98F8010EDBA80C8010D81F412D4EBD925E297B3AD55836A632FE6E2) 丰富UI界面光影|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/f0/v3/OOAOAs41TSmJlU9BXFLWKw/zh-cn_image_0000002809050217.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=AD4BC0271049BF73C51F61331CB7AB7087B7F54070A5FCCD48D9D54215A07782) 全场景一致体验|

## 功能全景

### 增强型UI组件

|组件分类|组件描述|
|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-------------------------------------------------------------------------------------|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/cf/v3/WJ1n7167T4K6VU3DEX_PBg/zh-cn_image_0000002779850652.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=E53FE0A9C01DB424B861FF8856D0E812D7C1CE79BCA1180134B27365E38279F5) **[组件导航（HdsNavigation/HdsNavDestination）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-navigation-dynamic-blur.md)**|提供HdsNavigation组件作为路由导航的根视图容器，HdsNavDestination作为子页面的根容器，实现灵活跳转操作；扩展标题栏交互，支持动态模糊与菜单气泡。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/3e/v3/JXQ60SSyT8eN6HwTWXJnfg/zh-cn_image_0000002779690684.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=B203ADFCFC922E4331D6E522B399558CD52504E5B94A9B1BF8AA82A1BE1824BF) **[侧边栏（HdsSideBar）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-sidebar-overlay-mode.md)与[侧边栏菜单（HdsSideMenu）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-side-menu.md)**|侧边栏：提供可显隐的侧边栏容器，支持自定义内容区。 侧边栏菜单：配套菜单组件支持一、二级菜单样式及新消息红点提醒。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/61/v3/_j_-0tqARIqSK9ag3qyjyQ/zh-cn_image_0000002809010305.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=EB96939AF9AAFD3690889DE04B3F0CA1BF2EC2E18E369AB7746C41F987498A76) **[底部页签（HdsTabs）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-tabs-split-line.md)**|支持视图切换，提供分割线动态显隐、背景模糊、图标出血及半屏居中布局等增强样式。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/89/v3/-YkSMJjGTTixU288y2ZPqQ/zh-cn_image_0000002809050219.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=2535435C75AAE595D94F95352E97FCA0C1730BA0B02A7C4418EDE738304A390B) **[即时操作（HdsSnackBar）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-snackbar-resident-notification.md)与[核心操作栏（HdsActionBar）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-actionbar-main-buttons.md)**|即时操作：提供非模态通知组件，支持图文展示与快速操作按钮，用于轻量化交互反馈。 核心操作栏：组合多个按钮，支持主按钮展开/收起的联动动效。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/6f/v3/lqwZePQsSL-jWfxO-m7FXg/zh-cn_image_0000002779850654.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=38AE268FBB9BA128C1CC5A3CD6209FF5FFB126C5BE4A36F85AB4EAC1D4E90B6D) **[列表（HdsListItem）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-set-hds-slide-horizon-listitem.md)**|封装高端卡片样式，内置横滑删除动效，适配多设备系统风格。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/0/v3/6jfkV3CLTGWbqAE1el6qbg/zh-cn_image_0000002779690686.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=92BD3CC7778037605603670E6B2D9D42A4E224C1FBCB44EE5456406723DF4E40) **[应用内多窗（MultiWindowEntryInAPP）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-multiwindowentryinapp.md)**|单应用多窗口入口，支持自定义图标、背板颜色与大小，实现多窗并行。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/10/v3/U8ZpoKGsT5Sknjh7H_w7Cw/zh-cn_image_0000002809010307.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=A4D5A439F3AAAA71D30370007C0D396C5E9EBD04B0DE0F26674426051BA58358) **[颜色选择器（HdsColorPicker）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-color-picker-favorites.md)**|提供颜色选择与收藏管理功能的组件，支持网格、光谱和滑块三种颜色选择模式。|

### HDS沉浸视效

|光效功能|功能描述|
|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:------------------------------------------------------|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/86/v3/W0cmj-kCRI2BPcB0cfuyNg/zh-cn_image_0000002809050221.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=955F6DA1693E1DC95918FA8EA22923523A02A5592EC3E5602F431E620CB5395E) **[物理光感系统](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-visual-effect-point-light.md)**|提供点光源、边缘流光及背景流光。特有"自带背景双边流光"接口，完美适配胶囊组件与屏幕边缘发光场景。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/88/v3/psj9AKYNRuu5KbLerKNa_w/zh-cn_image_0000002779850656.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=7FDA056D6389B6A5F06CC8C6577DD9926B95C0E4B026075F8324252D611049A5) **[按压交互阴影](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-visual-effect-background-color.md)**|提供按压阴影接口，自动计算组件在按压交互时的背景色变化效果，增强触控真实感。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/3b/v3/j-wmUIjOTHSX9oc4EsySvw/zh-cn_image_0000002779690688.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=43ECD6F99BF873ADE672A7954DC15258A2130793D92E6F7BE78DABF06F495AC3) **[沉浸光感材质](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-component-material.md)**|提供HDS标题栏组件和底部页签组件的沉浸光感材质能力。提升组件层次感和空间感，带来更具沉浸式的视觉和交互反馈。|

### 资源与图标能力

|能力分类|能力说明|
|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:---------------------------------------|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/40/v3/5TsRpAdNRI2fDEnbviitnw/zh-cn_image_0000002809010309.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=95554414F71CDF008A862DA3558852B2FEF9E3F22E59ECBD7BB5D8CBD3BC5374) **[应用图标处理](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-layered-process.md)**|支持单层或分层图标的合成、剪切、缩放及描边，提供高效的批量处理能力。|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/c6/v3/lrFM3JLIRsy5vs0R6_Unpw/zh-cn_image_0000002809050223.png?HW-CC-KV=V1&HW-CC-Date=20261102T125432Z&HW-CC-Expire=31536000000&HW-CC-Sign=9A975ADE7ED9B8F1FE869F4B0D60064BB8FB2A75BCF2BBC6E777B927BA5B6EE2) **[自定义 Symbol](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-custom-symbol-res-register.md)**|支持注册应用侧图标与动效资源，配合 ArkUI 组件展示，保持系统级视觉一致性。|

## 与ArkUI基础能力的关系

UI Design Kit的导航、页签、列表、光效、应用交互等能力是基于ArkUI以下能力维度的扩展。

|能力维度|ArkUI基础能力|UI Design Kit能力|
|:-------|:--------|:-------------------------------------------|
|组件导航|基础跳转|**沉浸式体验**：动态模糊标题栏、半模态样式、标题栏自定义区域、文字/图片双类型图标等|
|底部页签|基础切换|**视觉增强**：分割线动态显隐、页签栏模糊、图标出血设计、半屏居中对齐|
|列表交互|普通展示|**高端动效：** 内置横滑删除、统一样式卡片、多设备适配|
|光影视觉|基础平面/材质|**增强视效**：提供点光源、流光、按压阴影等系统级沉浸渲染能力|
|应用交互|单窗口|**多窗并行**：提供应用内多窗组件，支持自定义背板、图标与文字样式|
|Symbol图标|依赖系统预置|**解耦灵活：** 应用内注册自定义Symbol，不需提前预置系统|

## 约束与限制

### 支持的国家和地区

UI Design Kit当前仅支持中国境内（香港特别行政区、澳门特别行政区、中国台湾除外）。

### 支持的设备

|UI Design Kit提供的能力|支持的设备类型|
|:------------------------------------------------------------------------------------------------------------------|:-------------------------------|
|[图标处理](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-layered-process.md)|Phone、Tablet、PC/2in1、TV|
|[组件导航](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-navigation-dynamic-blur.md)|Phone、Tablet、PC/2in1、TV|
|[侧边栏样式](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-sidebar-overlay-mode.md)|Phone、Tablet、PC/2in1、TV|
|[侧边栏菜单样式](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-side-menu.md)|Phone、Tablet、PC/2in1、TV|
|[底部页签](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-tabs-split-line.md)|Phone、Tablet、PC/2in1|
|[即时操作](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-snackbar-resident-notification.md)|Phone、Tablet、PC/2in1、TV|
|[核心操作栏](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-actionbar-main-buttons.md)|Phone、Tablet、PC/2in1、TV|
|[列表](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-set-hds-slide-horizon-listitem.md)|Phone、Tablet、PC/2in1、Wearable、TV|
|[应用加载自定义Symbol](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-custom-symbol-res-register.md)|Phone、Tablet、PC/2in1|
|[HDS视效](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-visual-effect-point-light.md)|Phone、Tablet、PC/2in1|
|[应用内多窗](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-multiwindowentryinapp.md)|Phone、Tablet|
|[沉浸光感材质](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-component-material.md)|Phone、Tablet|
|[颜色选择器](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-color-picker-favorites.md)|Phone、Tablet|

### 能力限制

**HdsNavigation/HdsNavDestination：** 横屏且导航栏为[Stack模式](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationmode9枚举说明章节时，不支持合并工具栏到菜单栏。标题栏默认采用层叠布局（位于内容区上层）。

### 规格限制

* **图标批量处理接口：** 最大并发数为 10，单次最大处理量 500 个。
* **Symbol资源注册接口：** 仅支持注册 1 组图标资源与动效参数资源，最大支持 10 个自定义图标与动效参数资源注册。

## 模拟器支持情况

本Kit支持模拟器开发，但与真机存在部分能力差异，具体差异如下：

* 通用差异：请参见"[模拟器与真机的差异](https://developer.huawei.com/consumer/cn/doc/doccenter-deveco-studio/ide-emulator-specification.md)"。
* 不支持HDS沉浸视效，包括点光源效果、按压阴影、双边边缘流光、背景流光、自带背景的双边流光和沉浸光感材质。


