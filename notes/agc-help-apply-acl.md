# （可选）管理ACL权限

## 概述

ACL权限即允许普通应用使用ACL方式跨级别申请的system_basic权限，又名受限开放权限。关于每个ACL权限的介绍、可用场景及其建议方案，请参考[受限开放权限列表](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/restricted-permissions.md)。

若应用/元服务确定使用ACL权限，请按如下流程操作：

**第一步：** **[申请ACL权限](#section1845215191112)**

首先需在HarmonyOS 开发者中心申请ACL权限，HarmonyOS 开发者中心会根据应用/元服务的使用场景审核是否可以使用对应的权限。

**第二步：** **[添加ACL权限至Profile文件中](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-profile-0000002270709473.md)**

审批通过、应用/元服务获取ACL权限后，您需创建用于签名的Profile文件，Profile文件将包含应用/元服务已获取的所有ACL权限。

**第三步：[在软件包配置文件中声明权限](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/declare-permissions.md)**

在软件包配置文件中添加权限信息。
> 注意
>
> 在Profile中添加的权限必须包含软件包中声明的所有权限。如果应用/元服务使用的权限超出申请范围，或申请权限后使用的功能和场景超出可使用的范围，将影响应用/元服务调试或上架。

本文档介绍如何在HarmonyOS 开发者中心申请ACL权限。

## 前提条件

* ACL权限仅允许在实现特殊场景与功能时使用。申请前，请先参考[受限开放权限列表](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/restricted-permissions.md)，确保应用/元服务的场景与功能满足申请ACL权限的条件。
* 目前海外仅支持亚太和欧洲地区申请ACL权限，其他区域暂不开放。

## 申请ACL权限

1. 登录[HarmonyOS 开发者中心](https://developer.huawei.com/consumer/cn/hdc-console)，进入"开发者管理"页面。
2. 左侧导航栏选择"ID、证书和Profile > APP ID"，点击"ACL权限"页签。
3. 在"选择应用"下拉框选择需申请ACL权限的应用/元服务，首先进入"我的申请"页面，若有申请过的权限，将会在此展示。 说明
   > * 支持对申请过的ACL权限按状态进行筛选。
   > * 在草稿态，您可以编辑或删除草稿。在审核驳回状态，您可以查看驳回原因或重新申请。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/fb/v3/nAQDkVteQbeh126R84YEqQ/zh-cn_image_0000002783624324.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=5D41B7C431C5F0C9BE036B8A2098729A9E8FBD794BB9E80C50C81F4BD975105C "点击放大")
4. 点击"ACL权限申请"，进入"ACL权限申请"页，仔细阅读注意事项后勾选"我已知晓"，选择需申请的权限，然后点击"批量申请"。

   一次最多可勾选申请30条权限。如果一次申请多个权限，这些权限的审核结果需等到所有权限审核完毕才返回。
   > 说明
   > * 界面可选的ACL权限因当前应用类型和开发者类型等条件的不同而存在差异，请以实际展示为准。
   > * 选择权限时，请关注各权限的"申请规则"，确保应用/元服务的场景与功能满足申请该权限的条件。
   > * 选择权限时，请注意各权限支持的设备类型，确保软件包声明的设备类型范围不超出申请的权限支持的设备类型范围，否则将导致应用/元服务安装失败。
   > * 如果应用/元服务使用的受限开放权限超出申请范围，或申请权限后使用的功能和场景超出可使用的范围，将影响应用/元服务调试或上架。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/2d/v3/LS7z_fMFSPKzLt9cyDy2pQ/zh-cn_image_0000002783464384.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=3C71D99D7FFD840C79EC96A379225E1AF870381D87C825C3D1DF27C30AE316E1 "点击放大")
5. 在"新建业务申请"窗口填写申请信息，然后点击"提交"。 说明
   > * 申请界面和使用场景因ACL权限的不同而存在差异，请以实际展示为准。
   * 部分ACL权限要求提交申请原因及附件。
     * 申请原因：必填，不超过256个字符。部分权限的申请原因需按模板填写或有特定要求，请严格按界面提示填写。
     * 上传附件：选填，仅可上传1个附件，大小不超过500MB。支持文本、表格、图片、视频、压缩包格式。

     ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/58/v3/hF4lQrZqQR-zyU2mlWjZgQ/zh-cn_image_0000002812743941.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=379BF8ED6BDB4B839E6B7BACF1035E2A3651535A9C0EDAA50918865E7262CA14)![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/05/v3/N2lBgypYRQax_dd5PD6-Ng/zh-cn_image_0000002812863837.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=DBB2C80599F8EAF2BC085BA6C520F60E81F562F953FF3B6808D97C9E176B1FE6)![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/39/v3/w1B1CQS8TSemTh65rUkOUQ/zh-cn_image_0000002783624328.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=731A58D46541CAC85E681C9DB4C5AD772C78877F1593E9731FD997056BC387FD)![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/c8/v3/dH_nh5duRQS7vXIY1HWZyA/zh-cn_image_0000002783464388.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=B6CED164700DE4B7879F2D5D6DE66983D3F13CD42A2B64AF9DC560B99FFDB136 "点击放大")
   * 部分ACL权限要求提交使用场景说明及附件。
     * 使用场景：必填。请选择符合实际的权限使用场景。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/24/v3/aoqiZWqUQ1e4vcpDfbELMw/zh-cn_image_0000002812743945.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=B4093491A464FFC0B7C874BC481B40F0612257CF4A7F18D8541A4554D48D5910 "点击放大")

       若当前没有符合的使用场景可选，请选择"例外场景"，并在下方"申请原因"栏提供具体说明。

       ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ee/v3/3kBvcNtbRwqFzv0ZNuAtHw/zh-cn_image_0000002812863843.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=883B8DDB0D313B60D165FC2A94A66AD226BD38374C05FBA426AC2C949582441A "点击放大")
     * 上传附件：选填，仅可上传1个附件，大小不超过500MB。支持文本、表格、图片、视频、压缩包格式。
   * 若申请信息未填写完成，可点击"保存草稿"，提示您"草稿保存成功"。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/da/v3/KLhfhRI8S6qIpVzEhGDkQA/zh-cn_image_0000002783624332.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=C8480746C460D948D9ADACC87D31A3780F0C172CF13EA6D279AD8BEB04917260 "点击放大")

     在"我的申请"界面，您可以编辑草稿或删除草稿。点击"编辑"进入上次未填写完成的申请界面，在此页面您可以继续保存草稿或提交申请。

     ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/9d/v3/rSSjVho0SFKMZ5fnbs4yMQ/zh-cn_image_0000002783464390.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=AB78F8CDA586ACF3811732E819C3948CB266BE8E9884A55127F13825F4E06818)


6. 弹出如下对话框，提示您可以创建试用调试Profile来提前试用申请的这些权限。 说明
   >
   > 如未弹出此对话框，请核实当前账号角色是否已[获取"访问调试类证书"权限](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/hdc-team-account-guide-0000002752529227.md)的ZH-CN_TOPIC_0000002793373589__li554810202712章节。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/6a/v3/IM4YBW31TR2lFVH7YWHJjA/zh-cn_image_0000002812743947.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=49B5DA8691847093493F78FC4BA7C1E31BAF267D58DC65A7297559CC8450BC4A)
   * 如需创建，点击"Profile页面"链接，打开创建试用调试Profile窗口，具体操作可参考[创建试用调试Profile](#section1443958124819)。
   * 如无需创建，点击"关闭"，进入互动中心页面，可看到申请已提交的消息。 注意
     >
     > 此入口为创建试用调试Profile的唯一途径，一旦关闭则无法恢复，只能等待ACL权限申请审批通过之后再正式使用权限，请您谨慎操作。

     ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/46/v3/FkRIudq8QcuczOYFvE7Gdw/zh-cn_image_0000002812863845.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=6B72BAAD7D2E51C2ACDFCE7C2FF730997BEBCE11DE7BBCEE0E566D7956F92ED1)

7. 返回"ACL权限申请"页签，可看到权限申请状态变为"审核中"。权限申请将在限定的审核时长内处理，[步骤5](#ZH-CN_TOPIC_0000002764134758__li11369152061415)权限申请页面会展示每个权限的审核时长，您也可以查询[受限开放权限列表](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/restricted-permissions.md)了解。审核结果将通过互动中心消息和邮件发送给您，请您耐心等待。

   审核通过后，对应权限的申请状态变为"已通过"。**后续您在为应用/元服务** **[创建Profile](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-profile-0000002270709473.md)时，** **所有** **获取的权限都将全部写入Profile内，** **以** **防止应用/元服务打包上架时因缺少相关配置导致被驳回。** **权限全部写入不会影响后续的传包及上架流程。**
   > 说明
   >
   > ACL权限信息需要添加到Profile中，建议您在创建Profile前先完成ACL权限申请。如果在创建Profile后ACL权限又有变化，需重新创建Profile。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/0/v3/HlM_j_VFTHeRLvkRDAYjlQ/zh-cn_image_0000002783624334.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=85799D5122A8720CBFB3907B86470F5937F3CA302C3F2BFC06FD31FACDB877F3 "点击放大")

## （可选）创建试用调试Profile

ACL权限审核等待期间，您还可以创建试用调试Profile来提前试用您申请的这些权限。试用调试Profile有效期为5天，到期即失效。一个应用/元服务最多支持创建5个试用调试Profile。
> 注意
>
> 您必须先提交ACL权限申请，才能创建试用调试Profile。不支持直接创建试用调试Profile。

具体操作指导如下：

1. 在提交ACL权限申请后弹出的提示框中，点击"Profile页面"链接。 说明
   >
   > 如未弹出此对话框，请核实当前账号角色是否已[获取"访问调试类证书"权限](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/hdc-team-account-guide-0000002752529227.md)的ZH-CN_TOPIC_0000002793373589__li554810202712章节。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/89/v3/G0SQxSRbTuq607Oc-7fjiQ/zh-cn_image_0000002763975662.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=33780F9E888C345DE0DF693E35274762E229D621251E0008AFD508EA394AE6E7)

   > 说明
   >
   > 提交ACL权限申请后，若界面提示当前应用/元服务的试用调试Profile数量已达到上限，您可先前往"证书、APP ID和Profile > Profile"页面删除部分试用调试Profile，下一次提交ACL权限申请时便可创建新的试用调试Profile。
2. 进入"添加试用调试Profile"页面，配置Profile信息。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/f3/v3/wbZiWIrXTheREObU4Unzaw/zh-cn_image_0000002793454377.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=4248FD06851AD238ED175F0B3CDA9DCA33C8D3C291D227819610DA2D2DDFD5C1)

   |参数|说明|
   |:--------|:---------------------------------------------------------------------------------------------------------------------------------|
   |应用名称|自动带入之前申请ACL权限的应用/元服务名称，不可更改。|
   |包名|自动填充，不可更改。|
   |Profile名称|不超过100个字符。|
   |类型|固定为"试用调试"。|
   |选择证书|点击"选择"，选择一个[调试证书](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-debug-cert-0000002283256797.md)。 > 注意 > 仅支持选择调试证书。|
   |选择设备|点击"选择"，选择一个或多个[调试设备](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-add-device-0000002283189937.md)。最多可选择100个设备，已删除的设备不可选。|
   |申请权限|申请中以及之前已获取的所有ACL权限将会全部写入试用调试Profile。点击"查看"，可以查看权限详情。|

3. 核对Profile信息无误后，点击右上角"添加"，试用调试Profile创建成功。点击"下载"，将生成的Profile保存至本地，供后续签名使用。 说明
   >
   > Profile创建成功即为"生效"状态。若Profile状态变为"失效"，表示当前Profile已不可用，您需要重新创建Profile。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/40/v3/xR5pfHf3TPqLsK-37c99vQ/zh-cn_image_0000002764135554.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=F318A8EF53346872E4D7D973FEA90CED59973010E49AD8165EA94C60740154FD)

4. （可选）"生效"状态的试用调试Profile还支持修改Profile绑定的调试设备。点击"编辑设备"，重新选择调试设备即可。 说明
   > * 修改调试设备后，会生成新的试用调试Profile，请在生效后重新下载试用调试Profile。
   > * 如后续需添加新的调试设备，请先参考[注册设备](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-add-device-0000002283189937.md)将新设备添加到设备列表，再点击"编辑设备"新增选择该设备，之后重新下载试用调试Profile即可。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/87/v3/mLe8Heb4RP-yy6ZtIrSp8w/zh-cn_image_0000002763975650.png?HW-CC-KV=V1&HW-CC-Date=20261106T080630Z&HW-CC-Expire=31536000000&HW-CC-Sign=0BA006FA03BCD1456E0592F8ED8BBEB781FD114B2B0F12AABEA8F7F27A51E0D4)


