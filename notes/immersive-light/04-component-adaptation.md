# 组件适配沉浸光感

本文按导航类、弹窗类、按钮与选择类、其余组件四大场景分类，系统介绍各组件如何通过应用级开关与组件级配置开启沉浸光感，涵盖沉浸光感的视觉效果、设置方法及适配要点，帮助开发者快速完成沉浸光感的组件适配。

## 导航类组件

导航类组件包括Navigation标题栏、底部页签、索引条，是页面导航与内容定位的辅助元素，通常固定在页面顶部或底部。沉浸光感为导航类组件赋予了通透的悬浮质感，让导航栏在滚动内容之上呈现轻盈的分层效果，底层内容透过材质层自然透出，建立导航区域与内容之间的视觉层次。导航类组件通常使用较薄的材质样式（ULTRA_THIN或THIN），在保持背景通透的同时避免过度遮挡内容。

### Navigation标题栏

Navigation标题栏支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，Navigation标题栏默认开启沉浸光感，沉浸式系统材质样式默认取值为ULTRA_THIN；在非ENABLE模式下，沉浸光感不生效。

组件级开启：Navigation标题栏支持通过[NavigationTitleOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationtitleoptions11章节中的systemMaterial字段设置沉浸光感效果。

* 推荐将沉浸光感限定在顶部标题栏等需要凸显的局部区域，控制使用面积与层数，详见[沉浸光感功耗优化](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-constraints.md)。
* 沉浸光感针对标题栏生效的范围是：返回键、非自定义Menu。
* systemMaterial为undefined时，[MaterialState](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节开关配置为DEFAULT时标题栏无材质效果；配置为ENABLE时标题栏生效系统默认的沉浸式材质效果。
* 建议设置沉浸光感时，使用[barStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationtitleoptions11章节为STACK样式，以便Navigation内容区延伸至标题栏区域，获得沉浸光感的最佳体验。

组件开启沉浸光感的效果请参见[示例20（设置systemMaterial开启标题栏材质效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的示例20设置systemmaterial开启标题栏材质效果章节。

### 底部页签（Tabs）

底部页签支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，底部页签不会默认开启沉浸光感；设置[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的barfloatingstyle章节属性并生效底部页签的悬浮样式时，底部页签默认开启沉浸光感，沉浸式系统材质样式默认取值为THIN。

组件级开启：底部页签支持通过[barFloatingStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的barfloatingstyle章节属性中[FloatingTabBarStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的floatingtabbarstyle章节的systemMaterial字段，设置TabBar背板的沉浸光感效果。

* 悬浮样式仅在[barOverlap](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的baroverlap10章节为true、[vertical](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的vertical章节为false、[barPosition](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的barposition9章节为BarPosition.End时生效，三个条件需同时满足，否则systemMaterial设置不生效。
* 设置悬浮材质后，不建议再通过[barBackgroundColor](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的barbackgroundcolor10章节、[barBackgroundBlurStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的barbackgroundblurstyle11章节为TabBar设置背景色或背景模糊，避免遮挡材质效果。
* TabContent不支持设置沉浸光感。

组件开启沉浸光感的效果请参见[示例24（TabBar悬浮样式）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-tabs.md)的示例24tabbar悬浮样式章节。

### 索引条（AlphabetIndexer）

索引条提示弹窗支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，索引条提示弹窗默认开启沉浸光感，沉浸式系统材质样式默认取值为THICK。

组件级开启：索引条参数[popupBackground](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-alphabet-indexer.md)的popupbackground章节和[popupBackgroundBlurStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-alphabet-indexer.md)的popupbackgroundblurstyle12章节均未主动设置（或参数value传入undefined）时，提示弹窗默认开启沉浸光感，默认材质样式为THICK。

* 高算力、中算力设备默认显示为沉浸光感THICK样式，低算力设备不显示沉浸光感效果，显示为白色背景。
* popupBackground、popupBackgroundBlurStyle属性和沉浸光感能力互斥。主动设置popupBackground或popupBackgroundBlurStyle后无沉浸光感效果。

组件开启沉浸光感的效果请参见[示例4（设置提示弹窗的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-alphabet-indexer.md)的示例4设置提示弹窗的沉浸光感效果章节。

## 弹窗类组件

弹窗类组件包括Toast、Popup、Tips、Menu和Dialog（包含AlertDialog、CustomDialog及各类PickerDialog）。这些组件是浮层元素，在内容之上建立视觉层次。沉浸式系统材质让弹窗背景呈现轻盈通透的质感，底层内容透过材质层自然透出，配合折射、高光、阴影等多层效果，使弹窗在内容之上建立清晰的视觉层次。沉浸式空间动效为弹窗和菜单的弹出过程增添形变、流光等动态表现，使弹出过程灵动自然。弹窗类组件通常使用较厚的材质样式（THICK或ULTRA_THICK），以获得更强的背景模糊效果，确保弹窗内容与背景内容之间有清晰的视觉分离。沉浸光感开启后，主动设置的背景色、背景模糊等自定义样式属性不生效。

### 即时反馈（Toast）

Toast支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，Toast默认开启沉浸光感，沉浸式系统材质样式默认取值为THICK。

组件级开启：Toast支持通过[ShowToastOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/js-apis-promptaction.md)的showtoastoptions章节中的systemMaterial字段设置沉浸光感效果。如果未主动设置背景色、背景模糊等自定义样式属性且未设置systemMaterial字段，弹出框沉浸式系统材质样式ImmersiveStyle默认取值为ImmersiveStyle.THICK。

组件开启沉浸光感的效果请参见[showToast](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uicontext-promptaction.md)的showtoast章节。

### 气泡提示（Popup和Tips）

Popup和Tips支持通过组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，气泡提示不会默认开启沉浸光感。

组件级开启：气泡支持通过[PopupOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-popup.md)的popupoptions类型说明章节中的systemMaterial字段设置沉浸光感效果；悬浮提示通过[TipsOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-tips.md)的tipsoptions类型说明章节中的systemMaterial字段设置。

组件开启沉浸光感的效果请参见[示例9（设置Popup的沉浸光感视觉效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-popup.md)的示例9设置popup的沉浸光感视觉效果章节和[示例3（设置悬浮气泡的沉浸光感视效）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-tips.md)的示例3设置悬浮气泡的沉浸光感视效章节。

### 菜单（Menu）

菜单支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，菜单默认开启沉浸光感，沉浸式系统材质样式默认取值为THICK。

组件级开启：菜单支持通过[ContextMenuOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-menu.md)的contextmenuoptions10章节中的systemMaterial字段设置沉浸光感效果。

组件开启沉浸光感的效果请参见[示例24（设置菜单的沉浸光感）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-menu.md)的示例24设置菜单的沉浸光感章节。

### 弹出框（Dialog）

弹出框支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，弹出框默认开启沉浸光感，沉浸式系统材质样式默认取值为ULTRA_THICK。

组件级开启：弹出框支持通过弹出框options参数中的systemMaterial字段设置沉浸光感效果，如[CustomDialogControllerOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-custom-dialog-box.md)的customdialogcontrolleroptions对象说明章节、[AlertDialogParam](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-alert-dialog-box.md)的alertdialogparam对象说明章节、[ActionSheetOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-action-sheet.md)的actionsheetoptions对象说明章节等。如果未主动设置背景色、背景模糊等自定义样式属性且未设置systemMaterial字段，弹出框沉浸式系统材质样式ImmersiveStyle默认取值为ImmersiveStyle.ULTRA_THICK。

* 大面积的弹出框开启沉浸光感效果，会带来更多的动效绘制开销，不建议开启。详见[控制弹窗尺寸](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-constraints.md)的控制弹窗尺寸章节中的尺寸建议。
* [CalendarPicker](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-calendarpicker.md)组件拉起的弹出框目前暂不支持开启沉浸光感效果，通过通用属性设置的沉浸光感效果会体现在CalendarPicker组件本身。
* [CalendarPickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-calendarpicker-dialog.md)、[DatePickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-datepicker-dialog.md)、[TextPickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-textpicker-dialog.md)、[TimePickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-timepicker-dialog.md)组件沉浸光感效果同CustomDialog相同。

组件开启沉浸光感的效果请参见[示例9（设置弹窗的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-alert-dialog-box.md)的示例9设置弹窗的沉浸光感效果章节、[示例14（设置弹窗的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-custom-dialog-box.md)的示例14设置弹窗的沉浸光感效果章节和[示例9（设置弹窗的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-action-sheet.md)的示例9设置弹窗的沉浸光感效果章节。

### 半模态（bindSheet）

bindSheet半模态转场仅支持通过组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，bindSheet半模态转场不会默认开启沉浸光感。

组件级开启：bindSheet支持通过[SheetOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-sheet-transition.md)的sheetoptions章节中的systemMaterial字段设置沉浸光感效果。systemMaterial默认值为undefined，无默认沉浸光感效果，需显式设置后生效。设置systemMaterial后，其影响的背景色[backgroundColor](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-background.md)的backgroundcolor章节、边框颜色[borderColor](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-border.md)的bordercolor章节、边框宽度[borderWidth](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-border.md)的borderwidth章节、阴影[shadow](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的shadow章节等属性不再生效，不建议与上述属性一起使用。

组件开启沉浸光感的效果请参见[示例10（半模态设置系统材质）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-sheet-transition.md)的示例10半模态设置系统材质章节。

## 按钮与选择类组件

按钮与选择类组件包括Button、Select、Toggle、Slider、ChipGroup/ChipGroupV2和SegmentButton/SegmentButtonV2，是内嵌于内容流中的交互元素，用户通过它们进行选择和操作。沉浸光感为选择类组件提供了细腻的交互反馈与通透的视觉质感：沉浸式系统材质通常使用较薄的材质样式（ULTRA_THIN或THIN），在保持组件背景通透的同时，通过[ImmersiveOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersiveoptions章节中的交互形变（interactive）和光感交互反馈（lightEffect）为按压、触摸等操作提供灵动的视觉反馈，替代组件默认的按压态和悬浮态效果。

### 按钮（Button）

按钮支持通过组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，按钮不会默认开启沉浸光感。

组件级开启：按钮支持通过[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性为[Button](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-button.md)组件设置沉浸光感效果。

* 本组件沉浸光感效果仅在Navigation/NavDestination标题栏或横向Tabs中barPosition为BarPosition.End的底部TabBar中生效。在其他区域中设置沉浸光感效果不生效。
* 材质样式为THIN或ULTRA_THIN时，[fontColor](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-button.md)的fontcolor章节使用系统预定义的可反色颜色资源，可随材质自动反色。
* 当沉浸光感启用了光感交互反馈效果（[lightEffect](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersiveoptions章节）时，按钮默认的点击态和悬浮态视觉反馈不再展示，由材质的光感交互反馈效果替代。
* 配置沉浸光感但未设置[buttonStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-button.md)的buttonstyle11章节、[backgroundColor](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-background.md)的backgroundcolor章节等颜色相关属性且未设置材质颜色时，默认生效Button主题色的材质样式。

组件开启沉浸光感的效果请参见[示例9（设置按钮的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-button.md)的示例9设置按钮的沉浸光感效果章节。

### 下拉按钮（Select）

下拉按钮支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，下拉按钮与下拉菜单默认开启沉浸光感。下拉按钮沉浸式系统材质样式默认取值为ULTRA_THIN，并默认开启交互形变（[interactive](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersiveoptions章节）与光感交互反馈（[lightEffect](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersiveoptions章节）；下拉菜单沉浸式系统材质样式默认取值为THICK。

组件级开启：下拉按钮支持通过[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性设置沉浸光感效果；下拉菜单通过独立的[menuSystemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的menusystemmaterial章节接口设置沉浸光感效果。

* 下拉按钮与下拉菜单的沉浸光感相互独立，可分别开启或关闭；如需单独关闭沉浸光感，应设置[uiMaterial.Material.empty](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的empty章节，而非将systemMaterial设置为undefined。
* 当下拉按钮的沉浸光感启用了光感交互反馈效果（[lightEffect](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的immersiveoptions章节）时，下拉按钮默认的按压态和悬浮态视觉反馈不再展示，由材质的光感交互反馈效果替代。

组件开启沉浸光感的效果请参见[示例11（设置Select和下拉菜单沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的示例11设置select和下拉菜单沉浸光感效果章节。

### 开关（Toggle）

开关支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，Toggle默认开启沉浸光感。

组件级开启：开关支持通过[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性设置沉浸光感效果。

* 不同[ToggleType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-toggle.md)的toggletype枚举说明章节下沉浸光感效果存在差异：
  * ToggleType.Checkbox：当前未适配沉浸光感效果，设置后无沉浸光感效果。
  * ToggleType.Switch：传入的材质参数仅作为开启沉浸光感的开关标记，不影响实际视觉效果，实际使用组件内部预设的视觉参数，主要影响滑块大小、滑块样式、阴影等；材质效果随设备算力档位变化。
  * ToggleType.Button：效果与[Button](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-button.md)组件设置沉浸光感相同，主要影响背景颜色、边框、阴影等视觉属性。

组件开启沉浸光感的效果请参见[示例4（Toggle沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-toggle.md)的示例4toggle沉浸光感效果章节。

### 滑动条（Slider）

滑动条支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，滑动条默认开启沉浸光感。

组件级开启：滑动条支持通过[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节属性设置沉浸光感效果。

* 传入的材质参数仅作为开启沉浸光感的开关标记，不影响实际视觉效果，实际使用组件内部预设的视觉参数，主要影响滑块大小、滑块样式、阴影等；传入undefined时沉浸光感不生效，恢复为原先的Slider样式。
* 沉浸光感的交互反馈效果仅在滑块形状为[SliderBlockType](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-slider.md)的sliderblocktype10枚举说明章节.DEFAULT且[SliderStyle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-slider.md)的sliderstyle枚举说明章节不为NONE时生效。

组件开启沉浸光感的效果请参见[示例10（设置滑动条的沉浸光感效果）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-slider.md)的示例10设置滑动条的沉浸光感效果章节。

### 子页签（ChipGroup/ChipGroupV2）

子页签支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，子页签默认开启沉浸光感，沉浸式系统材质样式默认取值为ULTRA_THIN。

组件级开启：子页签支持通过[ChipGroup](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-chipgroup.md)、[ChipGroupV2](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-chipgroupv2.md)的backgroundSystemMaterial、selectedBackgroundSystemMaterial（选中状态）和iconBackgroundSystemMaterial（图标）字段设置沉浸光感效果。

* 本组件沉浸光感效果仅在Navigation/NavDestination标题栏或横向Tabs中barPosition为BarPosition.End的底部TabBar中生效。在其他区域中设置沉浸光感效果不生效。
* 需要文字、图标颜色随材质自动反色时，颜色应使用系统预定义的可反色颜色资源（如$r('sys.color.font_primary')），硬编码颜色值不会触发自动反色，详见[设置沉浸式系统材质反色](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-common-capability.md)的设置沉浸式系统材质反色章节。

组件开启沉浸光感的效果请参见[示例6（设置系统材质样式）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-chipgroup.md)的示例6设置系统材质样式章节和[示例7（设置组件选中状态的系统材质样式）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-chipgroup.md)的示例7设置组件选中状态的系统材质样式章节。

### 分段按钮（SegmentButton/SegmentButtonV2）

分段按钮支持通过应用级开启、组件级开启方式开启沉浸光感。

应用级开启：应用级开关处于[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节模式下，分段按钮默认开启沉浸光感，沉浸式系统材质样式默认取值为THIN。

组件级开启：[SegmentButton](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbutton.md)支持通过SegmentButtonOptions中的backgroundSystemMaterial字段设置沉浸光感效果；[SegmentButtonV2](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbuttonv2.md)通过各类分段按钮options参数中的backgroundSystemMaterial字段设置。

* 本组件沉浸光感效果仅在Navigation/NavDestination标题栏或横向Tabs中barPosition为BarPosition.End的底部TabBar中生效。在其他区域中设置沉浸光感效果不生效。
* SegmentButton的胶囊类多选分段按钮（[SegmentButtonOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbutton.md)的segmentbuttonoptions章节的type为"capsule"且[SegmentButtonOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbutton.md)的segmentbuttonoptions章节的multiply为true）不支持backgroundSystemMaterial，设置后不生效。MultiCapsuleSegmentButtonV2不支持沉浸光感。
* 分段按钮开启沉浸光感后，支持选中项背景跟随手指拖拽，否则不支持跟随手指拖拽。
* 设置自动反色时，即colorInvert为true，如果SegmentButton中的fontColor、selectedFontColor，或SegmentButtonV2中的itemFontColor、itemSelectedFontColor、itemIconFillColor、itemSelectedIconFillColor等使用支持反色的系统资源，颜色自动适配到材质背景色的反色。

组件开启沉浸光感的效果请参见[示例8（设置背景板材质）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbutton.md)的示例8设置背景板材质章节和[示例6（设置背景板材质）](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-segmentbuttonv2.md)的示例6设置背景板材质章节。

## 其余组件

其余组件均支持通用属性[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节设置沉浸式系统材质，跟随通用属性的生效规则呈现效果，例如[布局容器](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-layout-development-overview.md)、[滚动容器](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-list-grid-development-overview.md)。生效区域为Navigation/NavDestination标题栏，或横向Tabs中barPosition为BarPosition.End的底部TabBar。开启后的常见问题请参考[沉浸光感常见问题](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-faq.md)。


