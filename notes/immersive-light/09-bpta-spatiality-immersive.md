# 沉浸光感

## 概述

空间化（Spatial UI）是HarmonyOS系统在视觉体验层面的一次重要升级。它通过沉浸光感材质与悬浮组件两大核心能力，让应用界面呈现出精致、通透、有层次的视觉效果，同时配合[智感握姿](https://developer.huawei.com/consumer/cn/doc/doccenter-advanced-features/bpta-smart-reach.md)等智能交互，提升UX的精致程度。

[沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense.md)是空间化视觉的基石，为组件（标题栏、导航栏、工具栏等）提供三种视觉效果：内容相关的毛玻璃模糊、按压状态的弹性光效反馈、以及滑动过程的透明度渐变。悬浮组件则是空间化的交互载体，底部导航栏从传统的贴底色块变为悬浮圆角胶囊，配合MiniBar折叠展开、智感握姿左右跟随等能力，让交互更加自然流畅。空间化的效果如下所示：

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/c9/v3/vlxTaFaDSPa3bwNUinsZIA/zh-cn_image_0000002594475428.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=7230692684CB71190B2CECDCBDCAC9301BAB786C7957702FCE65A7952B07D96E "点击放大")

本文将从沉浸光感的基础概念切入，重点围绕首眼沉浸光感、自适应悬浮导航与智感握姿智能交互三大应用场景，系统介绍如何在HarmonyOS应用中快速接入沉浸光感能力。

## 沉浸光感介绍

### 什么是沉浸光感

沉浸光感是一套高品质视觉与动效体系。通过模拟真实物理光照模型，在UI组件内部产生细腻的光晕、反射和折射效果，从而打造出通透玻璃质感，提升应用的视觉沉浸感和交互反馈的真实度。它赋予组件以下视觉特性：

|**特性**|**说明**|
|:---------|:---------------------------------|
|**通透材质**|组件背景呈现毛玻璃效果，内容可透过组件隐约可见，营造层次感与通透感。|
|**渐变模糊**|标题栏随页面滑动产生渐变模糊效果，从透明到模糊平滑过渡。|
|**按压弹性反馈**|用户按压组件时产生弹性缩放动画，提供触觉层面的反馈。|
|**按压点光源**|按压时在触点位置产生光晕扩散效果，增强交互的视觉反馈。|
|**材质流光**|组件表面呈现微妙的流光效果，随视角和状态变化，提升精致感。|
|**智能反色**|当底层内容颜色与组件前景色接近时，自动调整前景色以保证可读性。|

沉浸光感视觉示意图如下所示：

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/78/v3/tRWzQdS7T9GyQoegKQSZeA/zh-cn_image_0000002594053198.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=85AB5EDFC32C39D4A1FB46DF30E8F67A7644A86F9D693605199B5480AF62BA05 "点击放大")

### 沉浸光感的档位

为应对不同设备的性能差异，沉浸光感提供了多个档位供开发者选择：

|**档位**|**[MaterialLevel](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的materiallevel章节枚举**|**说明**|
|:---------|:---------------------------------------------------------------------------------------------------------------------------|:----------------------------|
|**强**|EXQUISITE|完整的沉浸光感效果，包含所有视觉特性，适合高性能设备。|
|**均衡（默认）**|GENTLE|适度的沉浸光感效果，在视觉效果与性能之间取得平衡。|
|**弱**|SMOOTH|轻量级沉浸光感效果，仅保留核心视觉特性，适合低性能设备。|
|**系统自适应**|ADAPTIVE|由系统根据设备性能自动选择合适的档位，推荐大多数场景使用。|

> 说明
>
> 在绝大多数场景下，建议使用ADAPTIVE（自适应）模式。系统会根据当前设备的算力和性能状态，自动选择最佳的光效表现，在保证流畅度的同时达到最优视觉效果。如果对视觉效果有极高要求，可以手动指定材质类型和级别，例如强制使用EXQUISITE（精致）级别。但必须注意设备兼容性，因为并非所有设备都支持高级沉浸光感。强行在低端设备上开启可能导致卡顿和发热。因此，需要[getSystemMaterialTypes](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的getsystemmaterialtypes章节先查询设备支持的能力，再进行优雅降级。沉浸光感代表了HarmonyOS在空间、光影与交互设计上的新思考，合理运用能显著提升应用质感。
>
> **注意事项与限制**
>
> * **同层渲染场景限制** ：在API 23及以前版本的SDK中，[同层渲染场景下控件使能沉浸光感效果变透明](https://developer.huawei.com/consumer/cn/doc/doccenter-dev-faq/faqs-arkweb-100.md)（如Web组件内嵌ArkUI控件）。此时建议在对应控件上关闭沉浸光感效果，或关闭同层渲染。
> * **设计原则** ：在实际应用中，应遵循"内容为先、体验至上、灵动交互"的原则，确保沉浸光感增强UI的同时不牺牲操作效率。
> * **适配多种场景** ：沉浸光感可以扩展到音量条、搜索框、各种按钮等更多控件，打造全场景一致的高级视觉体验。但在亮色模式下，EXQUISITE材质可能会覆盖白色叠层，若底色为非白纯色，可考虑切换至GENTLE材质。

## 沉浸光感适配方案

沉浸光感的适配要从框架层面整体规划，核心策略是：

* 采用HDS系列组件替代传统组件以直接获得沉浸效果，具体请参考[UI Design Kit（UI设计套件）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-kit-guide.md)下的[沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-component-material.md)。
* 普通ArkUI组件通过应用级开启或者组件级开启方式[开启沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-enable.md)，具体请参考[UI开发（ArkTS声明式开发范式）](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-ui-development.md)下的[沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense.md)。

为有效实现沉浸光感效果，应遵循"从整体到局部"的适配原则：首先通过整体框架适配确立应用的基础视觉规范，为后续工作奠定基础；在此基础上，针对标题栏、底部导航及内容区域组件进行针对性调整，以确保视觉风格统一与交互体验连贯。

### 整体框架适配

1. 采用HDS系列组件 应用需要将传统的Navigation、Tabs等组件替换为HDS系列组件：

   * **HDS导航（[HdsNavigation](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)/[HdsNavDestination](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavdestination.md)）** ：通过设置[TitleBarStyleOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的titlebarstyleoptions章节的systemMaterialEffect参数，可为标题栏按钮设置沉浸光感视效。
   * **HDS底部页签（[HdsTabs](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)）** ：通过设置[HdsTabsFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的hdstabsfloatingstyle章节的systemMaterialEffect参数，可为底部页签设置沉浸光感视效。

   已采用HDS系列组件的应用，即可通过systemMaterialEffect属性配置沉浸光感效果，且始终跟随最新规范，大大减少了适配工作量。
2. 普通组件开启沉浸光感 组件开启沉浸光感可以查看[组件适配沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-component-adaptation.md)，系统介绍各组件如何通过应用级开关与组件级配置开启沉浸光感，涵盖沉浸光感的视觉效果、设置方法及适配要点，帮助开发者快速完成沉浸光感的组件适配。

   本文通过组件级开启方式设置沉浸式系统材质，设置方式分三种方式开启：
   * 通过通用属性设置 通过设置组件的[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性来开启新材质效果。该属性本身是一个开关：

     1. **开启效果**：.systemMaterial(new uiMaterial.ImmersiveMaterial())或者.systemMaterial(undefined)
     2. **关闭效果**：.systemMaterial(uiMaterial.Material.empty)
   * 通过组件专属接口设置 当前支持设置的组件包括：Select下拉菜单的[menuSystemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的menusystemmaterial章节、Navigation标题栏的[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationtitleoptions11章节。

   * 弹窗类组件通过options参数中的systemMaterial字段设置。

   > 说明
   > * 开启沉浸光感，要确保应用的[targetAPIVersion](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/app-configuration-file.md)不低于26.0.0。如果低版本适配，适配指导请参考[ArkTS API兼容性保护](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/arkts-api-compatibility-warning-elim.md)。
   > * 沉浸光感开启后，除了弹窗类组件或方法、Slider、Toggle，其他组件仅在以下区域中生效：Navigation/NavDestination标题栏，或横向Tabs中barPosition为BarPosition.End的底部TabBar中。 弹窗类组件或方法包括：Popup、Tips、Menu、BindSheet、showActionMenu、AlertDialog、CustomDialog、ActionSheet、CalendarPickerDialog、DatePickerDialog、TextPickerDialog、TimePickerDialog、Toast、Select、AlphabetIndexer气泡弹窗、Text设置copyOption后长按或双击触发的文本菜单、SelectionMenu（结合bindSelectionMenu一起使用）。
   >
   > * 沉浸光感开启后，需要大量GPU资源，具体的使用指导请参考[沉浸光感功耗优化](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-constraints.md)，其余开启后的常见问题请参考[沉浸光感常见问题](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-faq.md)。

### 标题栏适配

标题栏是沉浸光感最直观的体现。沉浸光感标题栏示意图如下图所示：

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/24/v3/NFNUoeVARme0CcbybU1eGg/zh-cn_image_0000002624492723.gif?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=E69E8DA42C1B0C47FFC57BCE5CCA0E9A5FCCC6A2B0ED8779A278C16822739265 "点击放大")

* 标题栏使用材质 通过HdsNavigation或HdsNavDestination的[titleBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的titlebar章节属性，可以配置标题栏的滚动效果与材质效果。

  关键属性值说明：

  |**属性**|**说明**|
  |:-----------------------------------------------------------------------------------------------------------------------------|:----------------------|
  |[ScrollEffectType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的scrolleffecttype章节|渐变模糊效果，标题栏随滑动从透明渐变为模糊。|
  |[MaterialType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的materialtype章节|自适应材质类型，系统根据场景自动选择材质风格。|
  |[MaterialLevel](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的materiallevel章节|自适应材质强度，系统根据设备性能自动选择档位。|

  > 说明
  >
  > 渐变模糊效果对比：
  > * IMMERSIVE_GRADIENT_BLUR（沉浸光感渐变模糊）：标题栏从完全透明渐变到模糊，模糊区域更大，过渡更自然，沉浸感更强。配合材质效果，呈现通透的视觉体验。
  > * GRADIENT_BLUR（渐变模糊）：标题栏从半透明渐变到模糊，过渡相对克制。配合材质效果，在通透与信息密度之间取得平衡。
  >
  > 两种效果都需要配合systemMaterialEffect材质属性使用，才能呈现完整的沉浸光感效果.
* 标题栏和状态栏适配滑动显隐 在沉浸光感页面中，标题栏和状态栏支持滑动隐藏，具体可参考[标题栏动态显隐](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-navigation-dynamic-display-and-hiding.md)。具体实现方案如下：

  1. 通过[dynamicHideTitleBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的dynamichidetitlebar章节属性的hideTitleArea和hideStatusBar分别启动标题栏、状态栏的动态显隐功能。
  2. 通过[dynamicHideTitleBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的dynamichidetitlebar章节属性的mode设置动态显隐模式，[HideMode](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的hidemode章节支持三种模糊模式（SCROLL_UP_TO、SCROLL_UP、SCROLL_DOWN）以及混合模式（SCROLL_UP_TO_BLEND_SCROLL_UP）。
  3. 调用[bindToScrollable](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的bindtoscrollable章节接口绑定内容区滚动组件，实现标题栏和状态栏模糊度与透明度的同步变化。

### 底部导航适配

* 设置悬浮导航 设置[barOverlap](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的baroverlap章节(true)以启用悬浮模糊背景，通过[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barfloatingstyle章节配置悬浮样式，可将HdsTabs切换为悬浮胶囊形态，并通过barBottomMargin调整与内容区域的间距，增强视觉轻盈感。

  悬浮导航示意图如下：

  ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/6d/v3/n1csVKijTyiiDRj4kAbIGQ/zh-cn_image_0000002594213114.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=876C1C27CC026D50F44FC79869AA09AF0D2B554485AC78D2EF63D0D13046CE85 "点击放大")
* 设置沉浸光感效果 悬浮导航栏的沉浸光感效果可通过barFloatingStyle中的systemMaterialEffect属性进行配置，其中materialType用于定义材质风格，materialLevel则控制材质强度。

  沉浸光感示意图如下：

  ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/e4/v3/tdMoMf5yQwKY7SzffdpGcg/zh-cn_image_0000002624612573.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=F17864DE4F49A18A678392ED65D17EEF0ABBA8587CCF1BF23873D895936FE73E "点击放大")
* 沉浸式MiniBar 针对悬浮导航的多功能场景，例如音乐播放等需同时展示底部导航和播放控制的场景，HdsTabs提供了MiniBar能力，即在底部导航栏中嵌入一个可折叠展开的[迷你栏](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/ui-design-hds-tabs-bar-floating.md)的迷你栏章节。

  1. 设置HdsTabs布局位置[barPosition](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barposition章节和层级叠加[barOverlap](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的baroverlap章节之后，通过[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barfloatingstyle章节方法的miniBar属性允许开发者自定义一个悬浮于屏幕底部的迷你控制中心。
  2. miniBarBuilder的配置通过[@Builder装饰器：自定义构建函数](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-builder.md)来创建自定义的迷你栏。

  MiniBar示意图如下图所示：

  ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ba/v3/PQU_AsrCS9GDxzj2BKmG5Q/zh-cn_image_0000002594053200.gif?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=3F754B481FA0B455DADDE428A7E65E219AE2ACCD9A54FAF2D90D8A67217B0497)

### 内容区域组件适配

对于内容区域中的普通组件，可通过设置其[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性为ImmersiveMaterial实例来启用新材质效果。支持三个关键参数配置：

* **style** : 用于定义材质视觉样式，可选值详见[ImmersiveStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersivestyle章节枚举。
* **interactive**：控制是否启用交互形变效果。
* **lightEffect**：用于配置光感交互反馈效果。

> 说明
>
> 沉浸光感开启后，除了弹窗类组件或方法、Slider、Toggle，其他组件仅在以下区域中生效：Navigation/NavDestination标题栏，或横向Tabs中barPosition为BarPosition.End的底部TabBar中。

效果示意图如下图所示：

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/86/v3/nZdlMbLGT7mi853jARvUxw/zh-cn_image_0000002624492725.gif?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=00794F86CBD21EB40058AA76E314D9815BAF9F186E3368F9BB0CAE0FB5E7E433)

## 场景一：应用首眼沉浸光感

应用首眼是用户打开应用的第一印象，沉浸光感能让首眼效果焕然一新。基于HDS提供的HdsNavigation与HdsTabs组件，通过配置沉浸光感材质，即可打造精致的首眼视觉效果。

|**首眼沉浸效果-强**|**首眼沉浸效果-均衡**|**首眼沉浸效果-弱**|
|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/b7/v3/F-M7Il4bRRWERq503qWVQA/zh-cn_image_0000002594213116.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=62FD2851D2AA1742A7C8F7AEB971757182C6DB4D3DDF173E28102FC7D496F342 "点击放大")|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/e4/v3/NKwMhW7EQRal4KcDQrij9g/zh-cn_image_0000002624612575.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=B0E9115998E5CE285578162187362985A29A2162EB3A486F43C98D2EAFB7B1A6 "点击放大")|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/77/v3/2jOSRrvNTBylTN2z2kQhgw/zh-cn_image_0000002594053202.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=215D2809D78A8DE14594DF54E44287813BFB96DAE1DA04ECAB9EA6F93B2F9415 "点击放大")|

### 列表标题栏适配光感

* 标题栏使用材质 沉浸光感标题栏的实现通过设置titleBar.style.systemMaterialEffect以启用材质效果，设置titleBar.style.scrollEffectOpts以配置标题栏的滚动效果。

  ```typescript
  import {
    hdsMaterial,
    HdsNavigation,
    HdsNavigationMenuContentOptions,
    HdsNavigationTitleMode,
    HideMode,
    ScrollEffectType,
    TextStyleMode,
  } from '@kit.UIDesignKit';
  // ...
      HdsNavigation() {
        // ...
      }
      // ...
      .titleBar({
        // ...
        style: {
          scrollEffectOpts: {
            enableScrollEffect: true,
            scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
            // ...
          },
          systemMaterialEffect: {
            materialType: hdsMaterial.MaterialType.ADAPTIVE,
            materialLevel: this.customMaterialLevel.level,
          },
        },
        // ...
      })
      // ...
  ```

  > 说明
  >
  > [MaterialLevel](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的materiallevel章节使用了this.customMaterialLevel.level，这意味着用户可以通过菜单动态切换沉浸光感的强度档位。
* 标题栏和状态栏适配滑动隐藏 实现方案如下：

  1. 通过[dynamicHideTitleBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的dynamichidetitlebar章节属性的hideTitleArea和hideStatusBar分别设置为true，以启动标题栏、状态栏的动态显隐功能。
  2. 通过[dynamicHideTitleBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的dynamichidetitlebar章节属性的mode设置为HideMode.SCROLL_UP_TO，上滑到固定位置隐藏，下滑到固定位置显示。
  3. 调用[bindToScrollable](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的bindtoscrollable章节接口绑定内容区滚动组件，实现标题栏和状态栏模糊度与透明度的同步变化。

  ```typescript
  .hideBackButton(false)
  .titleMode(HdsNavigationTitleMode.MINI)
  .dynamicHideTitleBar({
    hideTitleArea: true,
    hideStatusBar: true,
    mode: HideMode.SCROLL_UP_TO,
  })
  // ...
  .bindToScrollable([this.scroller])
  ```

### 首页底部导航适配

1. 使用悬浮导航 首页底部导航可通过HdsTabs悬浮模式实现，配置[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barfloatingstyle章节属性可自定义悬浮栏样式，包括圆角、背景色及位置偏移等参数，适配多设备布局需求。

   ```typescript
   HdsTabs({ controller: this.controller }) {
     // ...
   }
   .scrollable(false)
   .barOverlap(true)
   .vertical(false)
   .barPosition(BarPosition.End)
   .onAttach(() => {
     try {
       this.controller.preloadItems([0, 1, 2, 3, 4]);
     } catch (error) {
       Logger.error(TAG, `OnAttach preloadItems failed`);
     }
   })
   .barFloatingStyle({
     barBottomMargin: this.globalInfoModel.naviIndicatorHeight > 0 ? this.globalInfoModel.naviIndicatorHeight :
       $r('sys.float.padding_level8'),
     adaptToHandedness: true,
     systemMaterialEffect: {
       materialType: hdsMaterial.MaterialType.ADAPTIVE,
       materialLevel: this.customMaterialLevel.level,
     }
   })
   ```

   > 说明
   >
   > [MaterialLevel](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsmaterial.md)的materiallevel章节使用了this.customMaterialLevel.level，这意味着用户可以通过菜单动态切换沉浸光感的强度档位。
2. 适配新材质 悬浮导航栏的材质效果通过统一配置systemMaterialEffect的参数[SystemMaterialParams](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的systemmaterialparams章节，让标题栏与悬浮导航栏呈现出协调一致的光感视觉风格。

   ```typescript
   HdsNavigation() {
     // ...
   }
   // ...
   .titleBar({
     // ...
     style: {
       // ...
       systemMaterialEffect: {
         materialType: hdsMaterial.MaterialType.ADAPTIVE,
         materialLevel: this.customMaterialLevel.level,
       },
     },
     // ...
   })
   // ...
   ```

### 菜单栏适配沉浸光感

菜单栏沉浸光感适配的核心是通过封装版本兼容的材质工具类，实现API级别的平滑过渡。菜单栏沉浸光感效果如下图所示：

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/1f/v3/orBEbEPuRuyOaqt5hflbNA/zh-cn_image_0000002624951609.gif?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=497B7CAB0DAC7E78F0C2BD2176038AB656AA85B04BC308DCA6565A4A1F8304E6 "点击放大")

* 材质工具类封装

  ```typescript
  import { uiMaterial } from '@kit.ArkUI';
  import { deviceInfo } from '@kit.BasicServicesKit';
  import { hdsMaterial } from '@kit.UIDesignKit';

  export class MaterialUtil {
    // ...

    public static getMaterialOptions<T>(option: T): MaterialOptions<T> | T {
      if (deviceInfo.apiAvailable('26.0.0') && hdsMaterial.getSystemMaterialTypes().length > 0) {
        const materialOptions = option as MaterialOptions<T>;
        materialOptions.systemMaterial = new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THICK,
          interactive: true,
          lightEffect: { color: undefined }
        });
        return materialOptions;
      }
      return option;
    }
  }

  interface MaterialOptions<T> extends ThisType<T> {
    systemMaterial?: SystemUiMaterial;
  }
  ```


* 菜单栏具体实现

  ```typescript
  private menuId: string = 'MaterialLevelMenu' + this.currentIndex;
  private menus: HdsNavigationMenuContentOptions = {
    value: [
      {
        content: {
          label: $r('app.string.level'),
          icon: $r('sys.symbol.house_fill'),
          type: TextStyleMode.NORMAL,
          componentId: this.menuId,
          action: () => {
            try {
              const uiContext = this.getUIContext();
              const promptAction = this.getUIContext().getPromptAction();
              const contentNode = new ComponentContent(uiContext, wrapBuilder(materialLevelMenu))
              promptAction.openMenu(contentNode, { id: this.menuId }, MaterialUtil.getMaterialOptions<MenuOptions>(
                { mask: false, backgroundBlurStyle: BlurStyle.COMPONENT_THICK }) as MenuOptions)
                .catch((error: BusinessError) => {
                  Logger.error(TAG, `Show menu failed. cause code: ${error.code}, msg: ${error.message}`);
                });
            } catch (error) {
              Logger.error(TAG, `Show menu failed. cause msg: ${error.message}`);
            }
          }
        }
      }
    ],
  };
  ```

## 场景二：自适应悬浮导航

自适应悬浮导航作为空间化核心交互能力，可通过HdsTabs的悬浮模式和MiniBar配置快速实现多设备适配，提升用户操作效率。效果示意如下图：

|**自适应悬浮-展开**|**自适应悬浮-折叠1**|**自适应悬浮-折叠2**|
|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------:|
|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/96/v3/et3DiySBSPyVVPbLAYnnPQ/zh-cn_image_0000002594213118.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=98A112AB2889BF181A2777A77201BC3137B4C31FD938FA88F521600A132E50EE "点击放大")|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/72/v3/cTkjLNYeRdeBtdT2uhrteg/zh-cn_image_0000002624612577.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=392F4F3DAB5392D06BA933687E3F8B361F310E9372515BC15F36912AA444F673 "点击放大")|![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/52/v3/CczsZveLQiOes-XH38cGbw/zh-cn_image_0000002594053206.png?HW-CC-KV=V1&HW-CC-Date=20261102T125900Z&HW-CC-Expire=31536000000&HW-CC-Sign=30D2C3424A4CE4460CE60A965DA3083F3067010B490B7883B95B265ABEE4911C "点击放大")|

### 沉浸式迷你栏

在音乐播放场景中，采用主HdsTabs与可折叠MiniBar的组合方案。MiniBar作为嵌入HdsTabs的迷你控制栏，可灵活切换折叠/展开状态。示例效果折叠时呈现紧凑播放控制条，展开时展示完整播放信息与控制按钮，实现空间高效利用与操作便捷性的统一。

1. 设置悬浮导航布局位置与层级叠加
   * 设置[barPosition](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barposition章节为BarPosition.End且[vertical](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的vertical章节为false，使页签栏置于容器底部。
   * 设置[barOverlap](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的baroverlap章节为true，使页签栏悬浮于内容之上。
2. 设置沉浸光感 设置[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barfloatingstyle章节的materialType材质效果与materialLevel材质等级均为自适应（ADAPTIVE）模式。

3. 设置迷你栏 通过[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdstabs.md)的barfloatingstyle章节方法的miniBar属性自定义迷你栏。

```typescript
import {
  HdsBarStyle,
  hdsMaterial,
  HdsNavDestination,
  HdsTabs,
  HdsTabsController,
  ScrollEffectType,
} from '@kit.UIDesignKit';
// ...
  private controller: HdsTabsController = new HdsTabsController();
  @Local globalInfoModel: GlobalInfoModel =
    AppStorageV2.connect(GlobalInfoModel, StorageKey.GLOBAL_INFO) ?? new GlobalInfoModel();
  @Local isMiniBar: boolean = true;

  @Builder
  miniBarBuilder() {
    Row() {
      // ...
    }
  }
  // ...
      HdsTabs({ controller: this.controller }) {
        // ...
      }
      .barOverlap(true)
      .vertical(false)
      .barPosition(BarPosition.End)
      .barFloatingStyle({
        barBottomMargin: this.globalInfoModel.naviIndicatorHeight > 0 ? this.globalInfoModel.naviIndicatorHeight :
          $r('sys.float.padding_level8'),
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.IMMERSIVE,
          materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
        },
        miniBar: {
          miniBarBuilder: () => this.miniBarBuilder(),
          onBarStyleChange: (miniBarStyle: HdsBarStyle) => {
            this.isMiniBar = miniBarStyle === HdsBarStyle.COLLAPSE
          }
        }
      })
      // ...
```

### 多设备左右栏适配

MiniBar可根据设备宽度自动适配展开/折叠状态：宽屏设备（如平板）默认展开，窄屏设备（如手机）默认折叠，无需开发者手动干预。

## 场景三：智感握姿，智能交互

智感握姿是空间化在交互层面的核心能力。在宽屏设备上，基于智能感知用户握持，底部悬浮导航栏会自动跟随握持手左右切换位置，提供智能化交互体验。具体开发者请查看[智感握姿](https://developer.huawei.com/consumer/cn/doc/doccenter-advanced-features/bpta-smart-reach.md)。

## 示例代码

* [沉浸光感开发案例](https://gitcode.com/HarmonyOS_Samples/Spatialization)


