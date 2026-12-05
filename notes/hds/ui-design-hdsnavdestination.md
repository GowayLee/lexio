# HdsNavDestination (导航子页面容器)

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

作为子页面的根容器，用于显示[HdsNavigation (导航根视图容器)](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的内容区，默认支持标题栏随内容区滚动的动态模糊样式。6.0.0(20)版本以后，推荐使用[bindToScrollable](#bindtoscrollable)、[bindToNestedScrollable](#bindtonestedscrollable)属性绑定导航组件和可滚动容器组件后，再使用导航组件滚动相关的功能，从而获得更优的体验。如滚动生效动态模糊样式，标题栏随内容区滚动动态显隐功能等。

**起始版本：** 5.1.0(18)
> 说明
>
> * HdsNavDestination组件推荐配合HdsNavigation使用，作为HdsNavigation目的页面的根节点。如果单独使用HdsNavDestination，只能作为普通容器组件，不具备路由相关属性能力。
> * 如果路由栈中间页面的生命周期发生变化，跳转之前的栈顶HdsNavDestination的生命周期(onWillShow, onShown, onHidden, onWillDisappear)与跳转之后的栈顶HdsNavDestination的生命周期(onWillShow, onShown, onHidden, onWillDisappear)均在最后触发。
> * 不支持在HdsNavDestination上添加[zIndex](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-z-order.md)的zindex章节属性，会覆盖掉系统设置的层级，可能导致出现显示异常。

## 导入模块

> phone | 2in1 | tablet | tv
> 说明
>
> * HdsNavDestinationAttribute是用于配置HdsNavDestination组件属性的关键接口。6.0.1(21)及之前版本，导入HdsNavDestination组件后需要开发者手动导入HdsNavDestinationAttribute，否则会编译报错。从6.0.2(22)版本开始，编译工具链识别到导入HdsNavDestination组件后，会自动导入HdsNavDestinationAttribute，无需开发者手动导入。
> * 如果开发者手动导入HdsNavDestinationAttribute，DevEco Studio会显示置灰，6.0.1(21)及之前版本删除会编译报错，从6.0.2(22)版本开始，删除对功能无影响。

6.0.1(21)及之前版本：

```typescript
import { HdsNavDestination, HdsNavDestinationAttribute } from '@kit.UIDesignKit';
```

6.0.2(22)及之后版本：

```typescript
import { HdsNavDestination } from '@kit.UIDesignKit';
```

## 子组件

> phone | 2in1 | tablet | tv

* 子组件类型：系统组件和自定义组件，支持渲染控制类型（[if/else](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-rendering-control-ifelse.md)、[ForEach](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-rendering-control-foreach.md)和[LazyForEach](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-rendering-control-lazyforeach.md)）。

* 子组件个数：多个。

## 接口

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

HdsNavDestination()

创建[HdsNavigation (导航根视图容器)](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)子页面的根容器。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

## 属性

> phone | 2in1 | tablet | tv

支持[通用属性](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-component-general-attributes.md)。

不推荐设置位置、大小等布局相关属性，可能会造成页面显示异常。

### titleBar

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

titleBar(options?: HdsNavigationTitleBarOptions)

设置HdsNavDestination组件titleBar区域（包括返回图标区域、标题区域、菜单区域、背景板）样式以及内容。

标题字符串超长时，如果不设置副标题，先缩小再换行（2行）最后以"..."截断。如果设置副标题，先缩小后以"..."截断。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:------|:-----------------------------------------------------------------------------------------------------------------------------------------------------|:-|:-------|
|options|[HdsNavigationTitleBarOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的hdsnavigationtitlebaroptions章节|否|标题栏配置信息。|

### hideTitleBar

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

hideTitleBar(hide: boolean, animated?: boolean)

设置是否隐藏标题栏，并且可设置在标题栏显示隐藏的状态变化中是否使用动画。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:-------|:------|:-|:------------------------------------------------------------------|
|hide|boolean|是|是否隐藏标题栏。 默认值：false。 - true：隐藏标题栏。 - false：显示标题栏。|
|animated|boolean|否|设置是否使用动画显隐标题栏。 默认值：false。 - true：使用动画显示隐藏标题栏。 - false：不使用动画显示隐藏标题栏。|

### hideBackButton

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

hideBackButton(value: boolean)

设置是否隐藏标题栏中的返回键。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:----|:------|:-|:----------------------------------------------------|
|value|boolean|是|是否隐藏标题栏中的返回键。 默认值：false。 - true：隐藏返回键。 - false：显示返回键。|

### mode

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

mode(value: NavDestinationMode)

设置HdsNavDestination类型，不支持动态修改。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:----|:--------------------------------------------------------------------------------------------------------------------------------------------------|:-|:----------------------------------------------------|
|value|[NavDestinationMode](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navdestinationmode枚举说明11章节|是|HdsNavDestination类型。 默认值：NavDestinationMode.STANDARD。|

### toolbarConfiguration

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

toolbarConfiguration(toolbarParam: Array<ToolbarItem> | CustomBuilder, options?: NavigationToolbarOptions)

设置工具栏内容。未调用本接口时不显示工具栏。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:-----------|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|toolbarParam|Array<[ToolbarItem](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的toolbaritem10章节> | [CustomBuilder](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的custombuilder8章节|是|工具栏内容。 使用Array<[ToolbarItem](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的toolbaritem10章节>写法设置的工具栏有如下特性： - 如果为[Stack](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationmode9枚举说明章节模式，不推荐使用该写法。推荐使用[CustomBuilder](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的custombuilder8章节配合[ToolBar](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-toolbar.md)组件写法，避免布局显示问题。 - 工具栏所有选项均分底部工具栏，在每个均分内容区布局文本和图标。 - 文本超长时，若工具栏选项个数小于5个，优先拓展选项的宽度，最大宽度与屏幕等宽，其次逐级缩小，缩小之后换行，最后截断。 - 最多支持显示5个图标，多余的图标会被放入自动生成的更多图标。 使用[CustomBuilder](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的custombuilder8章节写法为用户自定义工具栏选项，除均分底部工具栏外不具备以上功能。|
|options|[NavigationToolbarOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationtoolbaroptions11章节|否|工具栏选项。|

> 说明
>
> 不支持通过SymbolGlyphModifier对象的fontSize属性修改图标大小、effectStrategy属性修改动效、symbolEffect属性修改动效类型。

### hideToolBar

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

hideToolBar(hide: boolean, animated?: boolean)

设置是否隐藏工具栏，并且可设置在工具栏显示隐藏的状态变化中是否使用动画。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:-------|:------|:-|:------------------------------------------------------------------|
|hide|boolean|是|是否隐藏工具栏。 默认值：false。 - true：隐藏工具栏。 - false：显示工具栏。|
|animated|boolean|否|设置是否使用动画显隐工具栏。 默认值：false。 - true：使用动画显示隐藏工具栏。 - false：不使用动画显示隐藏工具栏。|

### ignoreLayoutSafeArea

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

ignoreLayoutSafeArea(types?: Array<LayoutSafeAreaType>, edges?: Array<LayoutSafeAreaEdge>)

控制组件的布局，使其扩展到非安全区域。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:----|:------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:--------------------------------------------------------------------|
|types|Array <[LayoutSafeAreaType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-expand-safe-area.md)的layoutsafeareatype12章节>|否|配置扩展安全区域的类型。 默认值：[LayoutSafeAreaType.SYSTEM]。|
|edges|Array <[LayoutSafeAreaEdge](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-expand-safe-area.md)的layoutsafeareaedge12章节>|否|配置扩展安全区域的方向。 默认值：[LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM]。|

> 说明
>
> 组件设置LayoutSafeArea之后生效的条件为：
>
> 设置LayoutSafeAreaType.SYSTEM时，组件的边界与非安全区域重合时组件能够延伸到非安全区域下。
>
> 例如：设备顶部状态栏高度100，组件在屏幕中纵向方位的绝对偏移需要在0到100之间。
>
> 若组件延伸到非安全区域内，此时在非安全区域里触发的事件（例如：点击事件）等可能会被系统拦截，优先响应状态栏等系统组件。

### systemBarStyle

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

systemBarStyle(originalStyle: Optional<SystemBarStyle>, scrollEffectStyle: Optional<SystemBarStyle>)

当HdsNavigation中显示当前HdsNavDestination时，设置对应系统状态栏的样式。若未与HdsNavigation配合使用，systemBarStyle属性可能不会生效，建议开发者在使用前确保已正确配置HdsNavigation组件。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:----------------|:--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:---------------------------------------------------------------------------|
|originalStyle|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[SystemBarStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-window-i.md)的systembarstyle12章节>|是|系统状态栏初始样式。未设置systemBarStyle属性时，颜色默认值同主标题栏字体颜色。|
|scrollEffectStyle|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[SystemBarStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-window-i.md)的systembarstyle12章节>|是|HdsNavDestination动态样式生效后，系统状态栏对应的最终动态样式。未设置systemBarStyle属性时，颜色默认值同主标题栏字体颜色。|

说明：

1. 必须配合HdsNavigation使用，作为其HdsNavigation目的页面的根节点时才能生效。

2. 其他使用限制请参考HdsNavigation对应的[systemBarStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的systembarstyle章节属性说明。

### recoverable

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

recoverable(recoverable: Optional<boolean>)

配置HdsNavDestination是否可恢复。如配置为可恢复，当应用进程异常退出并重新冷启动时，可自动创建该HdsNavDestination。该功能需HdsNavDestination对应的HdsNavigation也配置了可恢复属性使用。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

**参数：**

|参数名|类型|必填|说明|
|:----------|:---------------------------------------------------------------------------------------------------------------------------------------|:-|:-------------------------------------------------------------------------|
|recoverable|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<boolean>|是|HdsNavDestination是否可恢复，默认为不可恢复。 默认值：false。 - true：页面栈可恢复。 - false：页面栈不可恢复。|

### dynamicHideTitleBar

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

dynamicHideTitleBar(value: DynamicHideParams)

设置标题栏跟随内容区动态显隐配置，推荐搭配[bindToScrollable](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的bindtoscrollable章节/[bindToNestedScrollable](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的bindtonestedscrollable章节体验更佳的滑动效果。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:----|:-------------------------------------------------------------------------------------------------------------------------------|:-|:---------------------------------------------------------------------------------------------------------------|
|value|[DynamicHideParams](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的dynamichideparams章节|是|标题栏跟随内容区滚动动态显隐配置。 当配置了标题栏动态显隐时，不支持配置标题栏模式动态切换。 当标题栏模式为HdsNavDestinationTitleMode.MODAL时该接口设置无效。 不支持在显隐过程中动态切换属性。|

### bindToScrollable

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

bindToScrollable(scrollers: Array<Scroller>)

绑定导航组件和可滚动容器组件，动态显隐标题区域，状态栏及底部自定义区域，使能动态显隐更优体验。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:--------|:----------------------------------------------------------------------------------------------------------------|:-|:-----------|
|scrollers|Array<[Scroller](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-scroll.md)的scroller章节>|是|可滚动容器组件的控制器。|

### bindToNestedScrollable

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

bindToNestedScrollable(scrollers: Array<NestedScrollInfo>)

绑定导航组件和嵌套的可滚动容器组件，动态显隐标题区域，状态栏及底部自定义区域，使能动态显隐更优体验。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:--------|:------------------------------------------------------------------------------------------------------------------------------------|:-|:--------------|
|scrollers|Array<[NestedScrollInfo](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的nestedscrollinfo章节>|是|嵌套的可滚动容器组件的控制器。|

> 说明
>
> 当多个可滚动容器组件绑定了同一个导航组件时，滚动任何一个容器都会触发标题栏显示或隐藏效果。且当任何一个可滚动容器组件滑动到底部或顶部位置时，会立即触发标题栏显示动效。
>
> 因此，为了获得最佳用户体验，不建议同时触发多个可滚动容器组件的滚动事件。

### systemTransition

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

systemTransition(type: NavigationSystemTransitionType)

设置HdsNavDestination系统转场动画，支持分别设置系统标题栏动画和内容动画。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:---|:--------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:----------------------------------------------------|
|type|[NavigationSystemTransitionType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navigationsystemtransitiontype14枚举说明章节|是|系统转场动画类型。 默认值：NavigationSystemTransitionType.DEFAULT。|

### customTransition

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

customTransition(delegate: NavDestinationTransitionDelegate)

设置HdsNavDestination自定义转场动画。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:-------|:--------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:---------------------------|
|delegate|[NavDestinationTransitionDelegate](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navdestinationtransitiondelegate15章节|是|HdsNavDestination自定义动画的代理函数。|

### titleMode

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

titleMode(value: HdsNavDestinationTitleMode)

设置页面标题栏显示模式。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

**参数：**

|参数名|类型|必填|说明|
|:----|:--------------------------------------------------------|:-|:---------------------------------------------|
|value|[HdsNavDestinationTitleMode](#hdsnavdestinationtitlemode)|是|页面标题栏显示模式。默认值：HdsNavDestinationTitleMode.MINI。|

### withTheme

> phone 6.1.0(23)+ | 2in1 6.1.0(23)+ | tablet 6.1.0(23)+ | tv 6.1.0(23)+

withTheme(value: WithThemeOptions)

设置HdsNavDestination的[WithTheme](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-with-theme.md)能力。使用本功能时，需确保HdsNavDestination组件与对应的[HdsNavigation (导航根视图容器)](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)组件配置的[WithTheme](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-with-theme.md)属性保持一致。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.1.0(23)

|参数名|类型|必填|说明|
|:----|:-----------------------------------------------------------------------------------------------------------------------------|:-|:---------------|
|value|[WithThemeOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的withthemeoptions章节|是|WithTheme能力配置信息。|

## 事件

> phone | 2in1 | tablet | tv

### onShown

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onShown(callback: Callback<void>)

当显示HdsNavDestination页面时，触发onShown回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:-----------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination页面显示时触发的回调。|

### onShown

> phone 6.1.0(23)+ | 2in1 6.1.0(23)+ | tablet 6.1.0(23)+ | tv 6.1.0(23)+

onShown(callback: Callback<VisibilityChangeReason>)

当显示HdsNavDestination页面时，触发onShown回调。通过[VisibilityChangeReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的visibilitychangereason21章节说明触发的原因。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.1.0(23)

|参数名|类型|必填|说明|
|:-------|:---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:--------------------------------------------------------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<[VisibilityChangeReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的visibilitychangereason21章节>|是|当该HdsNavDestination页面显示时触发的回调。回调会提供入参VisibilityChangeReason以说明onShown触发的原因。|

### onHidden

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onHidden(callback: Callback<void>)

当隐藏HdsNavDestination页面时，触发onHidden回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:-----------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination页面隐藏时触发的回调。|

### onHidden

> phone 6.1.0(23)+ | 2in1 6.1.0(23)+ | tablet 6.1.0(23)+ | tv 6.1.0(23)+

onHidden(callback: Callback<VisibilityChangeReason>)

当隐藏HdsNavDestination页面时，触发onHidden回调。通过[VisibilityChangeReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的visibilitychangereason21章节说明触发的原因。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.1.0(23)

|参数名|类型|必填|说明|
|:-------|:---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:---------------------------------------------------------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<[VisibilityChangeReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的visibilitychangereason21章节>|是|当该HdsNavDestination页面隐藏时触发的回调。回调会提供入参VisibilityChangeReason以说明onHidden触发的原因。|

### onReady

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onReady(callback: Callback<NavDestinationContext>)

当HdsNavDestination即将构建子组件之前会触发此回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:----------------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<[NavDestinationContext](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navdestinationcontext11章节>|是|当该HdsNavDestination即将构建子组件之前会触发的回调。|

### onWillAppear

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onWillAppear(callback: Callback<void>)

当该HdsNavDestination挂载之前触发此回调。在该回调中允许修改页面栈，当前帧生效。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:----------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination挂载之前触发的回调。|

### onWillDisappear

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onWillDisappear(callback: Callback<void>)

当该HdsNavDestination卸载之前触发的生命周期（有转场动画时，在转场动画开始之前触发）。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:--------------------------------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination卸载之前触发的生命周期（有转场动画时，在转场动画开始之前触发）。|

### onWillShow

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onWillShow(callback: Callback<void>)

当该HdsNavDestination显示之前触发此回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:----------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination显示之前触发的回调。|

### onWillHide

> phone 5.1.0(18)+ | 2in1 5.1.0(18)+ | tablet 5.1.0(18)+ | tv 5.1.1(19)+

onWillHide(callback: Callback<void>)

当该HdsNavDestination隐藏之前触发此回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 5.1.0(18)

|参数名|类型|必填|说明|
|:-------|:------------------------------------------------------------------------------------------------------|:-|:----------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void>|是|当该HdsNavDestination隐藏之前触发的回调。|

### onBackPressed

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

onBackPressed(callback: Callback<void, boolean>)

当与HdsNavigation绑定的页面栈中存在内容时，此回调生效。当点击返回键时，触发该回调。

返回值为true时，表示重写返回键逻辑，返回值为false时，表示回退到上一个页面。不推荐同时设置返回键自定义事件与onBackPressed回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

|参数名|类型|必填|说明|
|:-------|:---------------------------------------------------------------------------------------------------------------|:-|:------------------------------------------|
|callback|[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<void, boolean>|是|当与HdsNavigation绑定的页面栈中存在内容时，并且点击返回键时，触发的回调。|

### onActive

> phone 6.0.1(21)+ | 2in1 6.0.1(21)+ | tablet 6.0.1(21)+ | tv 6.0.1(21)+

onActive(callback: Optional<Callback<NavDestinationActiveReason>>)

HdsNavDestination处于激活态（处于栈顶可操作，且上层无特殊组件遮挡）时，触发该回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.1(21)

|参数名|类型|必填|说明|
|:-------|:--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:------------------------------|
|callback|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<[NavDestinationActiveReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navdestinationactivereason17章节>>|是|HdsNavDestination由非激活态变为激活态的原因。|

### onInactive

> phone 6.0.1(21)+ | 2in1 6.0.1(21)+ | tablet 6.0.1(21)+ | tv 6.0.1(21)+

onInactive(callback: Optional<Callback<NavDestinationActiveReason>>)

HdsNavDestination处于非激活态（处于非栈顶不可操作，或处于栈顶时上层有特殊组件遮挡）时，触发该回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.1(21)

|参数名|类型|必填|说明|
|:-------|:--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:------------------------------|
|callback|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<[NavDestinationActiveReason](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navdestination.md)的navdestinationactivereason17章节>>|是|HdsNavDestination由激活态变为非激活态的原因。|

### onResult

> phone 26.0.0+ | 2in1 26.0.0+ | tablet 26.0.0+ | tv 26.0.0+

onResult(callback: Optional<Callback<ESObject>>)

HdsNavDestination返回时触发该回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 26.0.0

**参数：**

|参数名|类型|必填|说明|
|:-------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|callback|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<ESObject>>|是|页面返回回调。回调返回[pop](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的pop11章节、[popToName](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的poptoname11章节、[popToIndex](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的poptoindex11章节接口传入的result参数；如果不传该参数，回调返回为undefined。|

### onNewParam

> phone 26.0.0+ | 2in1 26.0.0+ | tablet 26.0.0+ | tv 26.0.0+

onNewParam(callback: Optional<Callback<ESObject>>)

当之前存在于栈中的HdsNavDestination页面通过[launchMode.MOVE_TO_TOP_SINGLETON](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的launchmode12枚举说明章节或[launchMode.POP_TO_SINGLETON](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的launchmode12枚举说明章节移动到栈顶时，触发该回调。
> 说明
>
> [replacePath](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的replacepath12章节、[replaceDestination](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的replacedestination18章节不会触发该回调。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 26.0.0

**参数：**

|参数名|类型|必填|说明|
|:-------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|:-|:--------------------------------------|
|callback|[Optional](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-custom-property.md)的optionalt章节<[Callback](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-types.md)的callback12章节<ESObject>>|是|onNewParam触发时的回调函数，回调返回路由跳转时传递到目标页面的数据。|

## HdsNavDestinationTitleMode

> phone 6.0.0(20)+ | 2in1 6.0.0(20)+ | tablet 6.0.0(20)+ | tv 6.0.0(20)+

标题栏显示模式枚举。

**模型约束：** 此接口仅可在Stage模型下使用。

**系统能力：** SystemCapability.UIDesign.HDSComponent.Core

**起始版本：** 6.0.0(20)

|名称|值|说明|
|:----|:--|:-----------------------------------------|
|MINI|100|固定为小标题模式。标题栏高度为56vp。|
|MODAL|101|固定为半模态模式。背板高度64vp，标题栏高度为56vp，上padding为8vp。|

## 示例

> phone | 2in1 | tablet | tv

通过titleBar属性，自定义设置标题栏随内容区滚动的动态模糊样式。

```typescript
import { HdsNavDestination, HdsNavDestinationAttribute, ScrollEffectType } from '@kit.UIDesignKit';
import { LengthMetrics } from '@kit.ArkUI';

const TITLE_BAR_HEIGHT_MINI: number = 56;

@Entry
@Component
struct PageOne {
  scroller: Scroller = new Scroller();

  build() {
    HdsNavDestination() {
      Scroll(this.scroller) {
        Column() {
          Blank().height(TITLE_BAR_HEIGHT_MINI)
          Image($r('app.media.scenery')).width('100%') // scenery为自定义资源，开发者需替换本地资源
        }
      }.edgeEffect(EdgeEffect.Spring).scrollBar(BarState.Off)
    }
    .titleBar({
      padding: {
        start: LengthMetrics.vp(2),
        end: LengthMetrics.vp(2)
      },
      style: {
        scrollEffectOpts: {
          enableScrollEffect: true,
          scrollEffectType: ScrollEffectType.COMMON_BLUR,
          blurEffectiveStartOffset: LengthMetrics.vp(0),
          blurEffectiveEndOffset: LengthMetrics.vp(20)
        },
        originalStyle: {
          backgroundStyle: {
            backgroundColor: $r('sys.color.ohos_id_color_background')
          },
          contentStyle: {
            titleStyle: { mainTitleColor: $r('sys.color.font_primary'), subTitleColor: $r('sys.color.font_secondary') },
            menuStyle: {
              backgroundColor: $r('sys.color.comp_background_tertiary'),
              iconColor: $r('sys.color.icon_primary')
            },
            backIconStyle: {
              backgroundColor: $r('sys.color.comp_background_tertiary'),
              iconColor: $r('sys.color.icon_primary')
            }
          }
        },
        scrollEffectStyle: {
          backgroundStyle: {
            backgroundColor: $r('sys.color.ohos_id_color_background_transparent')
          },
          contentStyle: {
            titleStyle: { mainTitleColor: $r('sys.color.font_primary'), subTitleColor: $r('sys.color.font_secondary') },
            menuStyle: {
              backgroundColor: $r('sys.color.comp_background_tertiary'),
              iconColor: $r('sys.color.icon_primary')
            },
            backIconStyle: {
              backgroundColor: $r('sys.color.comp_background_tertiary'),
              iconColor: $r('sys.color.icon_primary')
            }
          }
        }
      },
      content: {
        title: {
          mainTitle: 'PageOne',
        },
        menu: {
          value: [{
            content: {
              label: 'menu1',
              icon: 'resources/base/media/startIcon.png',
              isEnabled: true,
              action: () => {
                console.info('HdsNavDestination menu1');
              }
            }
          }, {
            content: {
              label: 'menu2',
              icon: 'resources/base/media/startIcon.png',
              isEnabled: true,
              action: () => {
                console.info('HdsNavDestination menu2');
              }
            }
          }]
        }
      }
    })
    .bindToScrollable([this.scroller])
    .systemBarStyle({ statusBarContentColor: '#0A59F7' }, { statusBarContentColor: '#C7C7CD' })
    .hideBackButton(false)
  }
}
```

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ef/v3/WmHMGgKjQSGojBLtSEChcw/zh-cn_image_0000002809052723.gif?HW-CC-KV=V1&HW-CC-Date=20261102T125506Z&HW-CC-Expire=31536000000&HW-CC-Sign=789CA21CAFE1E0E657B03A6213C90B53E560E0FA82BA010E587B18F825C17976)

HdsNavDestination更多示例可以参考HdsNavigation[示例](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ui-design-hdsnavigation.md)的示例章节。


