# GeminiApprover产品与代码评审

2026年12月12日 · v1.5.1 · [评审基线c3b4331](https://github.com/xiiiblue/gemini-approver/tree/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1) · macOS 27.2.1 / Apple Silicon

> 这是Fork中1.5.1的历史评审，截图和代码链接均对应当时的版本。请对照[修复与验证记录](verification.md)了解1.7.0候选版的变化。安装时请先[核对版本](../../README.zh-CN.md)。

**建议先修正启动、停止和点击的行为，再发布给更多人使用。** 一个只想自动点“允许”的用户，第一次打开App，在还没授权、也没按“开始”时，收件箱里的命令就可能执行。把中继关掉，下次打开又会恢复。界面最醒目的“已暂停”只描述自动审批。

我建议保留原生菜单栏工具，重做主窗口的信息层级。用户打开它，就应该能看出哪些自动化还在运行、哪些任务没结束，以及怎样让它们停下来。

[七步截图](#一跟着用户走七步)　·　[界面改版](#二下一版界面怎么改)　·　[三项优先修复](#三三个优先修复的问题)　·　[其他问题](#四容易被正常流程掩盖的问题)　·　[架构与验收](#五架构取舍和实施顺序)　·　[验证范围](#六验证范围与局限)

| 优先级 | 应该先解决什么 | 证据 |
| --- | --- | --- |
| **P0** | 中继默认启动、关闭选择丢失，复制的协议还声称用户已同意所有发布操作 | 步骤1、4、5、7。临时目录里四条测试命令均执行成功 |
| **P0** | 审批前没有最后核对按钮和请求，成功后没有防止重复点击 | 模拟按钮已变为“不允许”仍收到点击，同一后台按钮一轮收到三次点击 |
| **P0** | 监督进程异常退出后，CLI可能报告“未运行”，实际工作进程还在 | 用只记录进程号和休眠的替身复现，重新启动后出现两个工作进程 |
| **P1** | 运行状态失真、错误目录仍执行、桌面操作可能串到别处、日志留存和误覆盖安装目标 | 见下文的界面、命令中继、axtool和安装检查 |
| **P2** | 后台扫描成本、文案和布局、构建文档及迁移风险 | 完成前两档后处理。先补测量和验收条件 |

P0建议在下一次分发前解决。P1已有明确的使用影响，建议跟随下一轮功能修复。P2适合渐进改进。优先级综合考虑操作后果和可恢复性，模拟场景无法给出现网发生率。

## 一、跟着用户走七步

以下是本次用项目原有SwiftUI视图和菜单面板渲染的内容区截图。辅助功能授权、Gemini进程和窗口来自测试替身。中继、日志、暂停和清空使用项目实现，读写独立临时目录。截图中的开关颜色受离屏渲染影响，状态另用程序值和结果文件核对。点击图名可看原图。

### 1　首次打开，等待授权　·　高风险

| [图1　还没有按“开始”](01-permission.png) | 首屏应该说明电脑正在做什么 |
| --- | --- |
| ![等待授权时开始按钮不可用，底部日志显示check-01已经执行完成](01-permission.png) | **做得好**　授权入口醒目，未授权时“开始”不可用。<br><br>**问题**　顶部横幅、主标题和指标卡同时讲权限，底部才看得见“中继完成”。此时测试命令已返回`ready`。授权只影响审批和相关桌面操作。<br><br>**建议**　只留一个权限提示，写明“需要辅助功能权限才能自动点击”。另列“本机命令中继 · 已关闭”，主动启用时再解释执行身份、目录和旧任务。 |

“打开授权设置”目前只[请求系统显示授权提示](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L278-L281)。[Apple对该接口的说明](https://developer.apple.com/documentation/applicationservices/1459186-axisprocesstrustedwithoptions)只保证异步请求提示。建议提供“请求授权”和可重复查看的设置路径，回到App后显示检查结果。本次没有更改系统权限。

### 2–3　开始监视，再看菜单栏　·　主窗口误报就绪，浮窗缺少原因

| [图2　主窗口没有可操作的目标](02-no-window.png) | [图3　同一时刻的菜单栏浮窗](03-panel.png) |
| --- | --- |
| ![主窗口绿色状态卡同时出现无窗口和自动审批就绪](02-no-window.png) | ![浮窗只写监视中，没有无窗口原因，四个设置排在暂停按钮前](03-panel.png) |
| **2　状态矛盾。** 进程存在，找不到窗口。标题写“无窗口”，绿色副标题却说“自动审批就绪”。应统一显示“等待Gemini窗口”，给出“打开Gemini”或重试入口。 | **3　丢失原因。** 浮窗打开方便，但只说“监视中”。版本、重置和四个开关排在暂停前。把审批和中继状态放最上方，紧跟对应操作。将Dock、计数重置、复制协议移入主窗口或“更多”。 |

原因可以定位到[审批结果](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L380-L394)、[主窗口副标题](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L290-L301)、[浮窗](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L678-L692)和[菜单栏图标](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L903-L912)。进程存在就可能得到`connected = true`，后两处只看`running`。用户关闭主窗口后，最常看的入口反而知道得最少。

### 4–5　先暂停审批，再关闭中继　·　操作范围不清

| [图4　暂停后仍领取新命令](04-paused.png) | [图5　关闭中继时仍有一项在执行](05-off.png) |
| --- | --- |
| ![深色窗口顶部已暂停，倒序日志显示先暂停再执行check-02并成功](04-paused.png) | ![关闭中继后check-03还在运行，顶部没有任务数](05-off.png) |
| **4　暂停审批有效。** 深色界面能清楚看见主操作。日志按时间倒序排列，暂停后新提交的`check-02`仍返回`paused`。把按钮写成“暂停审批”，同时显示“中继接收中”。 | **5　停止接收有效。** 09:24:45关闭中继，已领取的`check-03`在09:24:46返回`done`。保留让任务收尾的行为，显示“已停止接收 · 仍有1项运行”，提供“查看任务”和单独的“中断”操作。 |

两套服务独立符合[现有说明](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/BRIDGE.md#L17-L22)。用户可能需要暂停自动切换对话，同时让构建继续。不要把原来的暂停按钮直接改成杀掉所有命令。退出App会尝试中断任务，有任务时应说明影响，提供等待完成的选项。

### 6–7　清空日志，重新初始化App　·　清理范围与偏好都不明确

| [图6　列表清空](06-cleared.png) | [图7　新建AppState后自动领取积压命令](07-reopen.png) |
| --- | --- |
| ![日志区域为空，打开文件仍可用](06-cleared.png) | ![重新初始化后显示已暂停，中继已执行check-04，后台切换和保持屏幕唤醒也恢复为开](07-reopen.png) |
| **6　只清了列表。** 视图变空，检查时`app.log`仍有631字节，请求和结果也保留。将“清空”改为“清空列表”，空状态补一句“本地文件仍保留”。磁盘清理另设入口。 | **7　关闭不持久。** 步骤5已关闭三个开关，重建状态后中继、后台切换、保持屏幕唤醒全部恢复为开。`check-04`未等点击就返回`restart`。只有Dock偏好被保存。 |

图7用相同的测试偏好域和队列重建应用状态，模拟退出再启动。只关主窗口时[进程本来就会继续运行](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L938-L947)，建议首次关窗时说明如何从菜单栏查看和停止。

## 二、下一版界面怎么改

### 主窗口只保留运行状态、操作和最近活动

建议去掉现在并排的三张指标卡，把权限和防休眠状态放回它们影响的功能旁边。保留主操作的显眼位置、系统浅深色和可选择的日志文字。以下是同一个时刻的建议文案，可直接用于设计验收。

| 从上到下 | 用户看见的内容 | 此时可做的操作 |
| --- | --- | --- |
| 自动审批 | **等待Gemini窗口**　窗口打开后继续监视。范围为当前对话 | 打开Gemini、暂停审批 |
| 本机命令中继 | **已停止接收**　1项运行中，2项排队，下次接收前可检查 | 查看3项任务、恢复接收 |
| 最近活动 | **需要处理**　上次点击尚未确认，已停止重试。下方显示按时间排列的记录 | 查看原因、定位对话、筛选失败 |
| 设置 | 后台切换、监视时保持屏幕唤醒、显示Dock图标、日志保留期限 | 按需展开 |

- **首次体验。** 提供“只自动审批”和“另外启用命令中继”两条清楚的路径。默认只处理当前对话。开启后台切换时先说明“可能暂时切离正在输入的对话”，允许用户只在空闲时切换。给第一次使用的人一个“仅预览匹配结果”的选项，能先看到将要点击的会话和请求。
- **日常操作。** 菜单栏第一行显示审批状态，第二行显示中继状态和任务数。每行只放一个最常用操作。保留“打开主窗口”和“退出”，把“停止全部自动化”放在容易找到的位置。点击后立即停审批和接单，若有运行中的命令，明确列出“等待完成”和“中断这几项”。已经发生的操作无法撤回。
- **恢复与排错。** “等待窗口”“权限被撤销”“另一实例占用”“结果待投递”要持续可见，直到恢复。给出具体操作和上次检查时间。复制说明成功应在浮窗原位反馈。目前[两个复制入口](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L540-L551)都不检查剪贴板写入结果，[浮窗](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L773-L777)还把反馈写到了看不见的主窗口日志。
- **措辞。** 统一使用“自动审批”。计数注明“本次运行”，重置入口放在计数旁，当前主窗口需要[右键才能发现](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L320-L328)。把“屏幕防锁屏”改成“监视时保持屏幕唤醒”。[现有电源断言](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L158-L176)针对[闲置引起的显示器休眠](https://developer.apple.com/documentation/iokit/kiopmassertiontypepreventuseridledisplaysleep)，创建失败时应显示原因。

### 布局、键盘和读屏

1. **能看全。** 图1的Dock说明已经在“再点…”处截断，日志区只露出两条完整记录。主窗口[固定460×640](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L356-L361)且[不可缩放](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L863-L869)。允许调整大小，长说明换行，把Dock提示缩短为“隐藏后可从菜单栏重新打开”。[浮窗](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L817-L821)固定宽度并按内容取高，[面板只限制外框](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/MenuBarPanel.swift#L105-L122)，空间不足时应能滚动到最后一项。
2. **能听懂。** 主窗口和浮窗各四个开关都使用空字符串标签，说明文字与控件是相邻视图。按[Apple对隐藏标签的说明](https://developer.apple.com/documentation/swiftui/view/labelshidden%28%29?language=swift)，应给`Toggle`传有意义的名称，再隐藏视觉标签。用VoiceOver逐个确认能听见名称、值和作用范围。日志在色点旁增加“审批 / 中继 / 警告”文字，不能只靠颜色区分类别。
3. **能放心按键。** [裸回车绑定开始和暂停](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L418-L436)，启用自动点击的代价较高。建议用明确组合键或聚焦后的空格键，保留Esc关闭浮窗。用键盘单独走完授权返回、暂停、查看任务、退出，并在大字号、高对比度和小屏幕上复测。以上是代码与截图发现的风险，尚未验证VoiceOver实际播报或焦点顺序。

## 三、三个优先修复的问题

### P0-1　打开App就会接收本机命令

**已在临时队列复现。** [默认值](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L85-L125)把`bridgeOn`设为真，[初始化](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L140-L155)立即启动监听。[暂停](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L259-L266)只停审批并释放电源断言。复制协议与中继启停没有调用关系。即使关闭中继，[复制出的文字](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/BRIDGE.md#L5-L15)仍称服务已运行，并把部署工具视作对推送、发布和任意写入的长期同意。

[领取逻辑](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L110-L119)根据目录、文件名和请求内容判断，未核实写入方是Gemini。[执行器](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L432-L451)使用当前进程环境运行Shell。能写入该目录的其他本地程序同样可以提交文件。这里没有证据表明用户机器曾发生异常操作。

**建议。** 首次安装时默认关闭中继。升级时如果没有明确设置，也保持关闭。保存关闭选择，允许常用者主动选择“随App启动接收命令”。启用前显示执行身份、目录、排队数和旧请求摘要，提供跳过旧批次的选择。保留[原设计需要的完整命令能力](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/HANDOFF.md#L9-L13)，把“怎样提交请求”和“本次允许做什么”分开。协议只写传输规则，复制前可预览。若继续使用共享目录，界面应直说“可写入此目录的程序都能提交命令”。如果产品承诺限制来源，就要引入可验证的提交身份。

**验收。** 新装、旧版升级、手动关闭后重启，都在临时收件箱预放一项任务。未经启用时任务原样保留。明确启用后只处理用户选择的批次。复制文本不改变服务状态，也不会替用户承诺操作范围。

### P0-2　按钮曾经是“允许”，不代表现在仍应点击

**已在模拟辅助功能树复现。** [代码](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L299-L339)先读按钮描述，再读取窗口和侧栏，最后按先前的元素。按钮分支早于视口检查。标题、选中行通过检查也不能证明正文已经换到新会话。建议保留以下三个回归用例。

| 模拟条件 | 本次观察 | 修复后的预期 |
| --- | --- | --- |
| 读取描述后，在重新读取窗口标题时把同一元素改成“不允许” | 点击回调读到“不允许”，仍记为批准1项 | 最后复核不通过，零点击 |
| 新会话标题和侧栏已更新，正文还保留旧会话按钮 | 旧按钮收到点击，记入新会话 | 找不到与新会话对应的请求就等待或跳过 |
| 后台按钮收到点击后仍存在，每次返回成功 | 一轮发出3次点击，计数加3。反过来，首次扫描尚无按钮就立即切回 | 同一请求最多发一次。新内容延迟出现时，短暂等待并重新观察 |

[后台循环](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L413-L425)恰好在点击成功后重试，在零命中时退出。[现有替身](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/tests/ApprovalTests.swift#L53-L61)默认成功后马上移除按钮，覆盖不到这一情况。先沿用[测试的零等待间隔](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/tests/ApprovalTests.swift#L65-L71)，再按生产默认的1秒重试间隔复测，保留同一按钮时两次实验都按了3次。如果按钮在重试前消失，后续扫描就不会再按它。另一个模拟把按钮放在窗口外、不给标题和侧栏，仍收到点击。直接过滤所有零尺寸元素又会漏掉[上游记录过的隐藏按钮](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/HANDOFF.md#L30-L36)。

**建议。** 先定位会话中的审批请求，再在请求内定位按钮。点击前重读元素角色、名称、可用性及所属请求。建立跨轮次的已发送记录，优先使用稳定请求标识。无法区分新旧请求时，显示“待确认”并停止重复点击。用户切走、暂停或撤销权限时立即放弃后续动作。把“已发送点击”和“已确认处理”分开计数。若Gemini没有可验证的完成信号，只展示点击次数。[Apple说明](https://developer.apple.com/documentation/applicationservices/1462091-axuielementperformaction?language=objc)也指出`cannotComplete`可能只是尚未响应。

### P0-3　CLI停止后可能还有工作进程

**已用替身进程复现。** [启动脚本](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/start.sh#L11-L44)记录监督Shell的进程号。[停止逻辑](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/start.sh#L101-L118)依赖监督进程存活。只终止监督进程后，`stop.sh`报告“监视器未运行”，原工作进程仍由系统接管。再次启动有两个工作进程，再次停止仍留下第一个。另一次让替身一启动就以64退出，脚本仍报告成功，随后每两秒重试。

[CLI](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/gemini_v3.swift#L14-L42)和[图形版](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L224-L258)各自运行审批循环。控制锁只在当前检出目录内生效。两个入口共享代码，却没有共享谁正在执行审批的记录。

**建议与验收。** 由实际执行审批的进程持有同一用户、同一目标的独占锁，监督进程失联时停止工作。入口展示持有者与真实就绪状态，启动失败连续发生时延长重试间隔并提示。测试强制退出监督进程、两份源码目录同时启动、GUI和CLI同时启动。任一时刻最多一个执行者，报告“已停止”后替身不再收到动作。

## 四、容易被正常流程掩盖的问题

### P1　文件中继和本地数据

| 问题与证据 | 影响和改法 |
| --- | --- |
| **参数写错仍然执行。** [请求解析](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L338-L350)把错误类型当成缺省值。临时试验中`cwd`传数组或空串，检查工作目录的命令仍成功，且目录为用户主目录。`timeout`传字符串`"0.1"`，运行约0.47秒仍未超时 | 相对路径操作可能落到错误位置。只有省略字段时才取默认值，显式错误、布尔值、非法目录要在启动子进程前拒绝，结果指出具体字段。用“命令未启动”作为测试断言 |
| **成功与失败缺少统一判定。** 相同ID先后提交两次，`result`保留第一次成功结果，`reject`才写第二次拒绝。[协议](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/BRIDGE.md#L17-L22)同时要求只轮询结果文件。另测得处理终止信号后正常退出的任务可返回`timed_out=true`和`exit_code=0` | 去重本身有效。调用方若误用ID或只检查退出码，可能误报成功。推荐随机唯一ID、每次提交独立回执、明确区分拒绝/超时/中断/成功。保留进程真实退出码，文档明确超时优先于退出码 |
| **开关显示“开”，服务可能尚未接单。** A停止接收且无在途任务后仍持有锁，B开启时只写一条等待日志。实测直到A退出才接管。[停止和检查逻辑](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L63-L112)依然周期性尝试投递结果 | 为避免重复执行，应保留目录锁。在途和待投递任务清零后再释放，或明确显示谁持有锁。开关表示用户意愿，旁边另列“等待另一实例退出”“投递受阻”等实际状态 |
| **清空后仍留有命令、对话名和结果。** [中继日志](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L194-L218)含命令前60个字符，[审批日志](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L422-L429)含对话名。[清空](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L198-L209)只改内存。`done`保留请求，`outbox`保留输出，未见自动过期 | 默认记录请求ID、耗时和结果，诊断模式才记录已脱敏的内容。提供保留期限和磁盘占用，清理正文后保留最小去重记录，避免历史ID再次执行。保护在途与待投递数据 |
| **文件权限跟随环境。** 本次测试的目录为0755，请求、结果和[日志](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/FileLog.swift#L22-L37)为0644。其他账号能否读到还受上级目录权限影响 | 建议私有目录用0700，文件用0600，核对现存目录和旧文件。对[README的本地运行承诺](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/README.md#L13-L19)补充说明，本工具会在本机留存数据，用户提交的命令也可能自行联网 |

### P1　axtool操作目标和并发

- **同一句话可能选中相反的按钮。** [匹配函数](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L80-L89)默认按子串匹配描述、标题或值，[点击](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L240-L260)默认取第一项。在候选顺序为“不允许、允许”的离线测试里，查找“允许”的首项是“不允许”。这是通用工具的行为，自动审批核心[另有完整标签规则](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L202-L210)。默认应精确且唯一，模糊查找显式开启，并在多匹配时先返回带窗口信息的候选。
- **扫描结果与点击范围不同。** [scan](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L360-L374)默认深度12，click固定14。[遍历](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L113-L152)跨窗口，访问4000个节点后静默结束。`--output`能避免输出字节被截断，但不能保证树已扫完。统一范围，返回是否截断和窗口标识。选择时重新核对目标，不能长期依赖列表序号。覆盖深度13、多窗口同名和超预算场景。
- **桌面焦点只有一个。** [中继](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L33-L38)允许四项并行，[键盘、输入和拖动](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L297-L357)以及[坐标点击](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/axtool.swift#L377-L391)发送全局事件。两项UI任务、后台切换会话和用户输入可能交错。这是代码风险，未向真实桌面发送事件。保留普通命令的并发，让内置桌面操作按完整步骤串行，检查预期进程、窗口及焦点，变化时停止。任意Shell仍能自行操作桌面，不能把工具内部的互斥当成系统级隔离。

### P1　安装与升级

[构建脚本默认安装](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/build-dmg.sh#L5-L22)，[替换逻辑](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/build-dmg.sh#L107-L134)验证新应用，未验证旧目标。临时安装位置预放一个名为`GeminiApprover.app`的普通文件夹，里面只有测试标记。构建报告安装成功，标记随旧目录被清理。保留同卷交换，默认只打包，另设显式安装参数。目标已存在时检查包身份、版本和运行状态，遇到无关目录应原样保留并报错。

[README](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/README.md#L70-L86)让用户把App拖到`/Applications`，[源码安装](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/README.md#L97-L107)默认写入`~/Applications`。旧中文名和当前版本容易并存。工作区已有DMG的签名类型为Apple Development，与README所说的个人自签不同。本次另建的测试包用临时签名，两者不能混为一谈。[随包说明](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/使用说明.txt#L4-L32)重点仍是v1.2，未提示默认中继，还建议在提示损坏时直接清除扩展属性。

建议把安装分成“直接使用”和“开发构建”两条路径，说明每次只保留一份运行实例、如何辨认当前版本和安装位置。随包说明要覆盖默认行为、停机、数据目录和升级。遇到损坏先核对来源和签名，提供重新获取方式。版本号和构建号应能区分上游同版本及本次fork。

### P2　后台切换成本和兼容性

在[现有FakeAX](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/tests/ApprovalTests.swift#L8-L71)中固定101个会话，用唯一标题定位当前行，不提供显式选中行。每次切换立即更新标题，所有正文都没有审批按钮。给`attribute`加计数后得到下表。读取次数衡量这棵模拟树上的工作量，不能直接换算成真机秒数。

| 其他100个会话中标为“需要注意”的数量 | 单轮属性读取 | 切换次数，含切回 | 实际批准 |
| ---: | ---: | ---: | ---: |
| 0 | 619 | 0 | 0 |
| 1 | 2,479 | 2 | 0 |
| 5 | 6,611 | 6 | 0 |
| 100 | 104,746 | 101 | 0 |

[确认窗口](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L246-L292)和[每次切换](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L342-L377)反复读取侧栏。[识别状态](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L141-L150)依赖“注意、等待、输入”，并不意味着有审批按钮。[解析和查找](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L223-L243)还依赖弯引号和滚动区宽度阈值。模拟英文状态`Needs attention`不会触发后台切换。开关打开但无法识别侧栏时，用户也看不到降级原因。

建议限制每轮切换数量，用户输入时避让，无按钮的会话延后再看并轮换处理。缓存当轮候选列表，动作前仍要重新核对目标。优先记录真实扫描耗时、无效切换率和用户打断次数，再决定是否改用事件通知配合低频轮询。为不同语言、无引号、宽侧栏和同名对话保存脱敏测试样本。

## 五、架构取舍和实施顺序

### 保留什么，拆开什么

保留SwiftUI和AppKit、[可取消的审批轮次](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/ApproverCore.swift#L77-L136)、可替换的辅助功能接口、[中继先归档再执行](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L159-L184)、[结果暂存和重试](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L259-L312)、[有界输出缓冲](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L559-L672)及[浮窗定位测试](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/tests/menu-panel-tests.swift#L5-L40)。这些机制已经解决了相当一部分故障，适合继续用。

最值得推翻的是**用一个“运行中”概括整台电脑上的自动化**。例如中继开关表示用户想开启，拿到目录锁才代表可以接收，活跃任务数才能解释关闭后还有什么在跑。这三个值要分别保存。

| 目前的边界 | 建议的职责划分 | 直接收益 |
| --- | --- | --- |
| [AppState](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L85-L156)初始化就创建服务并启动中继，属性赋值同时触发系统操作 | 把偏好读取、显式启动和服务实际状态分开。主线程上的`@MainActor`模型只接收事件、派发意图。注入权限、进程查询、时钟、日志和中继 | 能在不碰真实队列和系统权限的条件下覆盖首次运行、撤权和重启 |
| [主窗口每2秒检查环境](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L286-L288)，[审批每1.5秒轮询](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L224-L256)，[图标每秒更新](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L854-L861) | 环境检测归服务持有。审批发布“暂停、缺权限、等进程、等窗口、监视、结果待确认”。中继发布“关闭、等锁、接收、收尾、投递受阻”和计数。主窗口、浮窗和图标从同一份状态生成文案 | 关窗后仍更新，暂停时取消无用轮询。无窗口时所有入口都给同一个原因 |
| 审批核心在一次遍历中识别、切换、点击、计数 | 先生成只读候选，再由唯一的执行者复核、操作和跟踪结果。GUI与CLI先共用互斥与状态查询接口，有跨进程控制需要时再引入常驻服务 | 预览和执行共用识别规则。先解决重复执行，避免提前增加部署和授权负担 |
| [中继](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/BridgeWatcher.swift#L45-L91)在同步队列上启停，领取、解析和投递共享该队列，退出还会同步等待最多5秒 | 保留串行领取和并发执行。将文件协议、进程运行、结果投递分开测试。为每轮读取设置数量和请求体大小上限。异步返回停止进度，显示未完成项 | 大量文件和慢磁盘时降低阻塞主线程的风险。这里的卡顿风险来自代码，尚未实测界面冻结 |
| [整份协议嵌在界面源码](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L34-L81)，另写一份Markdown再由脚本比对 | 用一份协议正文作为构建资源，App读取并预览。动态运行状态另行显示。测试同时校验打包内容和解析行为 | 避免两份文字一致、实际行为却与文字不一致 |

### 建议按四批验收

1. **先让用户停得下来。** 默认关闭中继，保留偏好，显示两项服务的真实状态，删去自动代用户授权的协议文字。让CLI与GUI互斥。以旧请求不自动执行、无窗口不显示就绪、停止后没有遗留执行者为通过条件。
2. **再让每个动作有明确目标。** 审批请求去重，跟踪结果，处理正文延迟，严格校验目录和超时参数，axtool遇到歧义停止。用同一按钮连续出现、用户半途切换、多个同名窗口和两项输入任务同时到达做回归。
3. **完成主窗口和菜单栏改版。** 先展示状态和任务，再展示活动，低频选项收进设置。给试用者一台有一项运行中命令的测试机，让他在不打开日志的情况下说出还在执行什么，暂停审批、停止新任务并保留当前任务。再用键盘和VoiceOver走一遍。
4. **发布前核对升级与数据。** 验证旧目录身份、日志清理后仍能去重、随包说明与默认值一致。用真实发布身份和目标系统验证安装、授权、升级，在专用测试会话里完成一次前台和后台审批。记录耗时与误点、漏点情况。

## 六、验证范围与局限

| 检查 | 本次结果 |
| --- | --- |
| 仓库自带测试 | 从干净源码副本运行`bash tests/run.sh`，12组审批测试、中继、axtool、日志、浮窗、CLI启停和协议一致性均通过 |
| 构建 | Swift 6.4下运行`./build.sh`和`GEMINI_APPROVER_SIGN_IDENTITY=- ./build-dmg.sh --no-install`，再用`tests/verify-package.sh`挂载检查。签名结构、arm64和x86_64两种架构及macOS 12最低部署目标通过 |
| 隔离的应用流程 | 保持`ContentView`和`MenuBarPopoverView`源码不变。临时副本替换环境依赖，重定向偏好、队列、日志并缩短中继扫描间隔。程序调用状态方法，通过AppKit捕获内容区。四条命令结果依次为`ready`、`paused`、`done`、`restart` |
| 额外故障场景 | 临时测试覆盖按钮属性变化、正文延迟、重复按压、大侧栏、错误字段、重复ID、目录锁竞争、监督进程异常退出和非App同名安装目录。额外测试未加入正式测试套件 |
| 尚未验证 | 真实Gemini的辅助功能树与窗口切换、真实输入事件、系统授权弹窗、关窗后长期运行、多显示器实机定位、VoiceOver、macOS 12及Intel实机、正式分发与公证。未使用用户的真实审批或中继队列 |

[现有测试入口](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/tests/run.sh#L8-L38)分别编译组件，对图形入口只比对协议文本，未运行`AppState`生命周期。[CI](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/.github/workflows/macos.yml#L12-L27)能发现构建问题，但跳过安装。优先补一组应用状态测试和一组临时目录升级测试。另用`-swift-version 6`严格模式检查时，[权限提示常量](https://github.com/xiiiblue/gemini-approver/blob/c3b43315622a6f4bdfc3246f94ab1a5eb1fc2fa1/app-src/GeminiApprover.swift#L278-L281)触发并发隔离编译错误，属于后续迁移工作，当前构建通过。
