# 开启沉浸光感

沉浸光感提供应用级开启和组件级开启两种方式，可按需选择。沉浸光感开启后，需要大量GPU资源，具体的适配指导请参考[沉浸光感功耗优化](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-constraints.md)，其余开启后的常见问题请参考[沉浸光感常见问题](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-faq.md)。
> 说明
>
> * 开启沉浸光感，要确保应用的[targetSdkVersion](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/app-compatibility-influence-factor.md)不低于26.0.0。如果应用需要开启沉浸光感，同时还需要兼容在低于26.0.0的老版本的运行，请参考[ArkTS API兼容性保护](https://developer.huawei.com/consumer/cn/doc/doccenter-release-notes/arkts-api-compatibility-warning-elim.md)。
> * 沉浸光感开启后：
>   * 指定弹窗类组件（[AlertDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-alert-dialog-box.md)、[ActionSheet](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-action-sheet.md)、[CustomDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-custom-dialog-box.md)、[CalendarPickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-calendarpicker-dialog.md)、[DatePickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-datepicker-dialog.md)、[TimePickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-timepicker-dialog.md)、[TextPickerDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-textpicker-dialog.md)、[SelectionMenu](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ohos-arkui-advanced-selectionmenu.md)、[AlphabetIndexer](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-container-alphabet-indexer.md)弹窗、[Text](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-text.md)设置[copyOption](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-text.md)的copyoption9章节后长按或双击触发的文本菜单）的沉浸光感效果可在全页面生效。
>   * 指定弹窗类接口（[PromptAction](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uicontext-promptaction.md)、[ArkUI_NativeDialog](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/capi-arkui-nativemodule-arkui-nativedialog.md)、[@ohos.promptAction (弹窗)](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/js-apis-promptaction.md)、[Popup控制](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-popup.md)、[Tips控制](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-tips.md)、[菜单控制](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-menu.md)、[半模态转场](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-sheet-transition.md)）的沉浸光感效果可在全页面生效。
>   * [Slider](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-slider.md)、[Toggle](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-toggle.md)、[Select](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的沉浸光感效果可在全页面生效。
>   * 其他组件仅在Navigation/NavDestination标题栏或横向Tabs中barPosition为BarPosition.End的底部TabBar中生效。在其他区域中设置沉浸光感效果不生效。
> * 沉浸式系统材质反色、材质赋色、交互形变与光感交互反馈、阴影开关等个性化配置，具体请参见[沉浸式系统材质视效](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-common-capability.md)。

## 沉浸光感开启方式对比

不同开启方式对比如下：

|开启方式|支持的组件|说明|
|:----|:---------------------------------------------------------------------------------------------------------------------------------------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|应用级开启|组件清单详见[MaterialState](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节。|支持通过如下两种方式开启： 1. 通过[module.json5](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/module-configuration-file.md)统一配置，为支持沉浸光感的组件，批量开启或全局禁用沉浸光感，具体开启方法请参考表格下方内容。 2. module.json5未配置该字段时即为default模式，开发者的应用从API版本26.0.0之前升级至API版本26.0.0及以上，在未主动设置沉浸光感的情况下，组件默认开启沉浸光感，无需任何配置。|
|组件级开启|组件清单及各组件设置方式详见[组件适配沉浸光感](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/arkts-immersive-light-sense-component-adaptation.md)|支持通过如下三种方式开启： 1. 通过通用属性[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节设置。 2. 弹窗类组件通过options参数中的systemMaterial字段设置，例如Toast的[ShowToastOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/js-apis-promptaction.md)的showtoastoptions章节、自定义弹窗的[CustomDialogControllerOptions](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-methods-custom-dialog-box.md)的customdialogcontrolleroptions对象说明章节等。 3. 组件专属接口设置，例如Select下拉菜单的[menuSystemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的menusystemmaterial章节、Navigation标题栏的[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-navigation.md)的navigationtitleoptions11章节等。|

应用级开启通过配置文件统一设置应用的沉浸光感开关。在[module.json5](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/module-configuration-file.md)中，将[metadata](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/module-configuration-file.md)的metadata标签章节参数的name字段配置为"ohos.arkui.UIMaterial.state"，value字段为default或enable时开启，字段为disable时关闭。该配置仅在entry类型的module中生效。

以下示例展示如何在[module.json5](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/module-configuration-file.md)中配置enable模式：

```JSON5
{
  "module": {
    "name": "entry",
    "type": "entry",
    // ...
    "metadata": [{
      "name": "ohos.arkui.UIMaterial.state",
      "value": "enable"
    }],
    // ...
  }
}
```

开发者可以通过[uiMaterial.getMaterialInfo()](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的uimaterialgetmaterialinfo章节获取当前应用的沉浸式系统材质配置状态[MaterialState](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节，MaterialState中的[DEFAULT](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节、[ENABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节和[DISABLE](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的materialstate章节，分别对应module.json5配置文件中default、enable和disable三个value值。
> 说明
>
> * 组件级开启的优先级高于应用级开启，开发者通过组件的沉浸式系统材质接口可以直接覆盖应用级开关开启的组件效果，反之则不会覆盖。

## 关闭沉浸光感

关闭沉浸光感有以下几种方式：

1. 组件级关闭：组件级设置[uiMaterial.Material.empty](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的empty章节。应用级开启和组件级开启两种接入方式均可通过该操作关闭。

2. 应用级关闭：应用级开关设置为disable，会全局禁用沉浸光感，应用级与组件级开启的沉浸光感效果均不生效。

此外，部分组件的沉浸式系统材质由多个独立接口控制。以Select为例，其下拉按钮的沉浸式系统材质通过[systemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-universal-attributes-image-effect.md)的systemmaterial章节设置，下拉菜单的沉浸式系统材质通过独立的[menuSystemMaterial](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/ts-basic-components-select.md)的menusystemmaterial章节接口设置，两者相互独立、可分别开启或关闭。
> 说明
>
> [uiMaterial.Material.empty](https://developer.huawei.com/consumer/cn/doc/doccenter-references/api/arkts-apis-uimaterial.md)的empty章节与将systemMaterial属性设置为undefined含义不同：undefined表示恢复为组件默认的沉浸光感效果；uiMaterial.Material.empty是关闭沉浸光感效果。因此，要关闭一个默认开启沉浸光感的组件，应使用uiMaterial.Material.empty。


