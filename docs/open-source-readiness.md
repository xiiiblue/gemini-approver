# GeminiApprover开源项目评审记录

2026年12月12日 · [上游1.6.1](https://github.com/dingjinhao-gif/gemini-approver/tree/008bd6c86fa8dd0d82e285608129aec36a630821) · [候选版1.7.0，PR #11](https://github.com/dingjinhao-gif/gemini-approver/pull/11)

这份评审对比上游1.6.1与[最初的1.7.0候选提交](https://github.com/xiiiblue/gemini-approver/tree/e687bdc201907ca56071411c74a3f48bed94c24f)。下文保留评审时的发现与建议，便于核对当时的版本差异。

## 评审后的进展

| 事项 | 在Fork中查看结果 |
| --- | --- |
| 下载前看清默认行为 | [1.6.1说明与校验值](releases/1.6.1.md)和[1.7.0发布说明](releases/1.7.0.md) |
| 许可与反馈渠道 | [MIT许可](../LICENSE)、[贡献指南](../CONTRIBUTING.md)和[安全反馈](../SECURITY.md) |
| 界面语言与Gemini识别 | [翻译指南](internationalization.md)和[修复验证](review-2026-12-12/verification.md) |
| 安装测试与发布 | [兼容性记录](compatibility.md)和[发布手册](releasing.md) |

[这些改动已合入Fork](https://github.com/xiiiblue/gemini-approver/commit/4b82e5176be5160a58f4b2c4093307dd91c99646)。上游发布页和维护者设置需要单独更新。实际下载1.6.1时，仍请留意它会随App启动中继。

## 一、评审时影响用户的三件事

### 1. 下载到的版本和即将合并的代码行为不同

评审时，GitHub的[最新正式版](https://github.com/dingjinhao-gif/gemini-approver/releases/tag/v1.6.1)仍是1.6.1。PR #11尚未合并。新文档上线时，尤其需要防止用户拿着1.7.0的说明启动1.6.1。

| 用户问题 | 已发布的1.6.1 | PR中的1.7.0 |
| --- | --- | --- |
| 打开App就会接收本机命令吗 | [默认会启动中继](https://github.com/dingjinhao-gif/gemini-approver/blob/008bd6c86fa8dd0d82e285608129aec36a630821/app-src/GeminiApprover.swift#L124-L154)，审批暂停时中继也可能工作 | [首次默认关闭](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/app-src/AppState.swift#L142-L188)，用户单独选择是否随App启动 |
| 收件箱里已有请求怎么办 | 不能指望启动时先弹出审阅窗口 | 有积压时先审阅，可勾选要执行的旧任务 |
| 能先看会点哪里吗 | 没有新版预览入口 | 可预览当前对话，不切换、不点击 |
| 从哪里看协议 | [旧协议](https://github.com/dingjinhao-gif/gemini-approver/blob/008bd6c86fa8dd0d82e285608129aec36a630821/BRIDGE.md)把部署中继解释成广泛预授权 | [新版协议](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/BRIDGE.md)说明传输规则、执行身份和授权边界，复制不会开启服务 |

**可直接放到1.6.1发布页顶部的文案**

> 1.6.1打开后会自动接收本机命令。如果你以前使用过中继，请在启动前检查`~/gemini-bridge/inbox/`。暂停自动审批只停止点击。要停止接收命令，请在应用内单独关闭命令中继。下次启动请再次确认状态。
>
> Version 1.6.1 starts the local command relay when the app opens. Check `~/gemini-bridge/inbox/` before launch if you have used the relay before. Pausing auto-approval only stops clicks. Turn off the relay separately and check it again after restarting.

发布时把“稳定版下载”“对应版本指南”“开发分支变化”分开，稳定版指南链接到版本标签。1.7.0发布后仍保留旧版提醒，方便升级用户查阅。

### 2. 发布页乱码，1.6.1安装包里仍写着v1.2

我下载了公开的1.6.1镜像，只读挂载核验。镜像SHA-256和GitHub提供的摘要一致，App内部版本也是1.6.1。随包说明第一行却是`GeminiApprover使用说明(v1.2)`，没有说明中继会随App开启。发布页正文含131个字面量`\u`转义序列，换行也显示为`\n`。前四个版本的正文没有这种现象。

- **马上可改**。维护者可直接修正现有Release的说明并加上上面的版本提醒，保留已经发布的二进制文件。
- **下次发版**。说明用UTF-8 Markdown文件维护，发布后读回正文，比对标题、换行和版本。构建时对照Git标签、Info.plist、随包说明、协议版本和镜像文件名。当前[镜像检查](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/tests/verify-package.sh)已经比较了文件内容，还要防止仓库和包内文件一起过时。
- **验收**。从实际下载页重新下载，打开DMG就能找到同版本的中英文说明。核对默认开关、第一次授权、停止方法和升级差异。

### 3. 源码公开，复用许可没有写清

在上游和PR文件树里均未找到`LICENSE`，GitHub也未识别到许可证。按[GitHub的许可说明](https://docs.github.com/zh/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository)，公开查看和派生仓库的权限没有给出完整的修改、再分发条件。

请原作者和相关权利人确认代码、文档、图标及安装背景各自的许可范围，再添加许可证与必要的署名。若目标是让别人方便地复用代码，可先讨论MIT。项目已有贡献者，不宜由fork单方面替所有人决定。另建议在首页说明项目与Google的关系，避免用户把第三方自动化工具误认为官方组件。

## 二、国际化需要分别解决两类问题

**App用什么语言向人解释操作，与Gemini用什么语言描述按钮，可以完全不同。** 一位使用中文macOS的开发者可能把Gemini设为英文。切换助手界面语言时，识别结果应保持一致。

### 实际复现

在PR提交`e687bdc`上复用[FakeAX模拟界面](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/tests/ApprovalTests.swift#L4-L80)，只开启当前对话预览。下表中所有样例都没有发送点击。英文新建页标题是测试假设，尚待英文Gemini实机确认。

| 输入 | 当前结果 | 建议 |
| --- | --- | --- |
| 新建页`Gemini - 新对话`，有历史行，无选中行 | 正确等待打开对话 | 保留 |
| 相同条件下换成`Gemini - New chat` | 显示“无法确认当前对话” | 采集真实英文窗口标题后再增加规则 |
| 选中行`Review API docs`，窗口同名，按钮描述为英文`Allow`和快捷键 | 预览匹配成功，但结果写成“允许” | 提示中保留按钮原文，便于和Gemini核对 |
| 仅把标题改成`Review "API" docs`或`复查“API”文档` | 两种都无法确认当前对话 | 先比对完整标题，再解析包住整个名称的引号，保留歧义时跳过的行为 |

[名称解析](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/app-src/ApproverCore.swift#L319-L335)会先拿走首尾引号之间的部分，容易把整句话缩成`API`。[新建页判断](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/app-src/ApproverCore.swift#L663-L669)目前只列两个中文标题。已有英文按钮和部分英文侧栏规则，应保留已有覆盖。

### 第一批语言建议做简体中文和英文

1. **让界面文字可以替换。** 现有[最近活动筛选](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/app-src/GeminiApprover.swift#L243-L263)比较“全部”“审批”等显示文字。先改成固定枚举，再翻译显示名称。[状态和计数](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/app-src/AppState.swift#L190-L242)返回整句中文，建议传状态与数字，在显示时处理语言、语序、单复数。
2. **接入现有构建方式。** 目前用`swiftc`编译，[构建脚本](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/build-dmg.sh#L76-L104)手动拷贝协议和图标。可先用`zh-Hans.lproj`、`en.lproj`和`Localizable.strings`，计数用`.stringsdict`。按[Apple的资源目录约定](https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFBundles/BundleTypes/BundleTypes.html)在签名前拷入App，验证缺键、占位符和回退语言。沿用现有构建脚本即可。
3. **先翻译会改变用户决定的文字。** 优先覆盖首次授权、命令中继风险、旧任务选择、停止接收、中断确认和退出。一起覆盖菜单、图标提示、VoiceOver标签、错误信息、随包说明和协议解释。保持`status`、`request_id`、`submission_id`、命令行参数、文件名和用户输入稳定。
4. **用四种组合验收。** App中文或英文，各配中文和英文Gemini。相同请求应得到相同动作。加入否定按钮、重名、引号、无窗口、切换中途取消和未识别语言的测试。把译文临时加长30%，在530×585主窗口、320点宽菜单栏和设置弹窗检查截断。计数测0、1、2，读屏时要能分清中断的是哪一项任务。

## 三、文档围绕用户要完成的事来写

[PR版README](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/README.md)已经涵盖安装、截图、状态、数据路径、开发验证和更新日志，[BRIDGE.md](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/BRIDGE.md)也有请求示例。建议首页只保留版本、下载、三步试用、如何停止和文档入口。中文和英文首页相互链接，以下长内容按需要展开。

| 读者要解决的问题 | 建议位置 | 第一版必须答清的内容 |
| --- | --- | --- |
| 我只想少点几次“允许” | `docs/quick-start.md` | 从下载到预览成功，配授权、等待窗口和预览截图。说明只用审批时可以一直关闭中继 |
| 为什么没有反应 | `docs/troubleshooting.md` | 按界面的原始提示查找，覆盖权限、窗口、语言、另一实例占用、待确认、投递受阻和菜单栏图标隐藏 |
| 它能读写什么，怎么彻底停用 | `docs/privacy.md` | 审批、中继、axtool分开列出权限、读写范围和数据去向。说明撤权、退出、CLI停机、清理与卸载各自保留什么 |
| 怎样判断请求完成 | `BRIDGE.md`和`examples/` | 保留一个协议来源。补齐一个只读工作目录示例的提交、回执和失败分支。解释重复ID、超时但退出码为0、中断后如何核对，示例在临时目录自动验证 |
| 能不能在我的Mac上工作 | `docs/compatibility.md` | 每次记录App和Gemini版本、macOS、处理器、界面语言、验证日期，区分通过编译、模拟测试、实机预览和真实审批 |
| 我想改代码或翻译 | `CONTRIBUTING.md` | 如何运行单项测试、生成界面截图、补脱敏样本、保持协议兼容。将历史`HANDOFF.md`与当前开发指南分开 |

**排障页样例，适用于1.7.0候选版**

| 你看到的状态 | 先做什么 | 何时算恢复 |
| --- | --- | --- |
| 等待Gemini窗口 | 在Gemini打开已有对话，确认没有停在新建页 | 预览能显示匹配结果或明确说明未发现按钮 |
| 无法确认当前对话 | 暂停审批，检查窗口和侧栏是否同名、标题是否含引号。先用预览复核 | 当前选择和窗口标题一致，预览正常 |
| 审批卡片显示等待确认 | 回到原对话检查请求是否已处理，避免重复批准 | 旧请求消失或新请求能被区分 |
| 中继卡片显示等待确认 | 查看积压任务，逐条核对命令、目录和超时 | 确认选择后显示接收中，或取消后保持关闭 |

两个“等待确认”要求用户做完全不同的事。可直接改为“等待Gemini更新审批结果”和“请审阅积压命令”，让界面和排障页使用相同措辞。

## 四、让外部贡献者能够放心提交反馈

- **故障报告模板。** 收集版本、安装来源、芯片、两种界面语言、当前模式、复现步骤和预期结果。把“未匹配”“错误匹配”“重复点击”“中继状态”列为可选分类。请用户用虚构标题重现，默认不附完整对话、辅助功能树、命令输出或密钥。
- **安全问题单独处理。** 在`SECURITY.md`写明受支持版本和经维护者确认的私下报告渠道。若启用[GitHub私下报告](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/privately-reporting-a-security-vulnerability)，从问题模板链接过去。不要让用户把敏感细节贴到公开Issue里。
- **贡献和评审模板。** PR说明列出改动前后、受影响版本、是否改变默认行为、测试结果、未测范围。翻译提交附中英文截图，审批规则提交附正例与反例，中继协议提交说明旧客户端是否还能工作。
- **仓库首页。** 评审时上游About描述为空，未设置Topics。可填入“macOS menu bar app for reviewing and automating Gemini approval prompts, with an optional local command relay.”，添加`macos`、`swift`、`swiftui`、`accessibility`、`menu-bar-app`。现阶段优先维护好README、Issues和Releases，独立官网与论坛可以后置。

## 五、发布与回归测试

[现有CI](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/.github/workflows/macos.yml)已经会跑回归、编译、构建通用DMG并检查安装。建议把发版最后几步也做成可重复执行的流程。

1. 在版本标签上构建，明确区分开发测试包和正式发行包。若面向普通用户分发，建议原作者评估[Apple Developer ID签名和公证](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/)。在此之前，在下载按钮附近标明实际签名、公证情况和来源校验方法。
2. 对最终要上传的那一份DMG完成安装检查，再上传同一文件。下载后重新核对SHA-256、版本和说明。GitHub已经提供资产摘要，可给普通用户提供一条校验命令和预期值。
3. [现有升级测试](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/tests/install-tests.sh#L29-L44)把测试App的版本字段改旧，适合快速回归。发版时再增加一轮真实前版升级。换签名后辅助功能权限是否保留、用户设置如何迁移、收件箱有旧任务时是否保持等待，分别验证。
4. 增加文档内部链接、语言资源完整性、协议示例和版本一致性检查。构建脚本自动发现源码，而[应用测试脚本](https://github.com/xiiiblue/gemini-approver/blob/e687bdc201907ca56071411c74a3f48bed94c24f/tests/check-app-state.sh#L12-L16)手写文件清单，建议共用一份模块清单。

### 评审时的实测范围

- 下载1.6.1公开DMG，SHA-256为`bc7d040a03be1a04fa8a715500090e7fd7f9042df315c01fa8c6d587a0bac968`，与Release资产摘要一致。签名结构校验通过，签名身份显示`GeminiApprover Code Signing`。App未附公证票据，随包说明也写明未公证。
- 在临时目录使用PR的`install-app.sh`把真实1.6.1应用升级为本地1.7.0候选包，检查签名、版本和可执行文件一致性，均通过。1.7.0协议及随包说明与对应提交一致。本次未启动这两个应用，也未检查真实用户数据迁移。
- 语言样例只运行模拟预览，未向真实Gemini发送操作。没有修改上游Release、仓库设置、许可证或PR。

## 评审时建议的实施顺序

| 顺序 | 交付物 | 验收依据 |
| --- | --- | --- |
| 现在，原作者可直接处理 | 修正1.6.1发布说明，补默认中继提示，确认许可和私下报告渠道 | 下载前能看懂行为和版本，复用条件和反馈路径明确 |
| 第一份文档PR | 中英文首页、快速开始、排障与卸载、贡献和反馈模板 | 新人只看一份对应版本的指南，就能独立完成试用、停止和反馈 |
| 第二份代码PR | 界面语言资源、英文菜单与提示、随包说明和打包测试 | 更改语言后文案、复数、布局和读屏可用，协议字段不变 |
| 第三份代码PR | 引号标题修复、中英文Gemini样本与四种组合测试 | 识别同一个请求时，App显示语言不影响是否点击 |
| 下次正式发版前 | 真实旧包升级、签名说明、发布页回读、兼容性记录 | 下载到的文件、版本说明和验证过的产物逐一对应 |
