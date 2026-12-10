# GeminiApprover交接文档

本文保留v1.4.0和v1.5.0的上游实机记录。当前fork的改动、测试和升级说明见[修复记录](docs/repair-notes.md)。

## 这是什么

GeminiApprover是一个SwiftUI应用，提供自动审批和文件中继。

1. **自动批准**：监视 Gemini.app（bundle id `com.google.GeminiMacOS`），出现「允许」审批按钮自动点击；
   后台对话被侧栏标记「需要注意」时自动切过去批准再切回。用户经主窗口/菜单栏浮窗「开始/暂停」自控。
2. **命令文件中继**（v1.3+）：Gemini 沙箱执行不了的操作（git push、钥匙串、超 10 万文件目录等），
   写入 `~/gemini-bridge/inbox/*.request.json`，本 App 以用户完整权限执行并把结果写回 outbox。
   用户明确指定**无黑名单、说什么执行什么**，审计靠 `~/gemini-bridge/done/` 归档 + app.log。

## 关键位置

- 上游公开GitHub仓库为`dingjinhao-gif/gemini-approver`。
- App界面位于`app-src/GeminiApprover.swift`，审批核心在`app-src/ApproverCore.swift`，文件中继在`app-src/BridgeWatcher.swift`。
- `./build-dmg.sh`编译、签名并安装`~/Applications/GeminiApprover.app`，生成`GeminiApprover-<版本号>.dmg`，卷名为`GeminiApprover`。脚本定义版本号，App界面从Bundle读取。
- 运行日志位于`~/gemini-approver/app.log`。
- 中继运行目录为`~/gemini-bridge/`，当前协议见[BRIDGE.md](BRIDGE.md)。
- 命令行版（调试用）：`gemini_v3.swift` + `start.sh`/`stop.sh`

## 版本历史要点

- v1.2 SwiftUI 重写 + 菜单栏浮窗；v1.2.1 图标
- v1.3.0 命令文件中继；v1.3.1 修中继开关重开不生效；v1.3.2 posix_spawn 进程组击杀+fd 泄漏修复
- v1.4.0 浮窗功能与主窗口对齐 + 「在 Dock 显示图标」开关（UserDefaults `showInDock`，关=`.accessory` 只留菜单栏图标）。当时的安装路径为`~/Applications/Gemini批准助手.app`。

## 核心原理（改动前必读）

1. 全程只用 macOS Accessibility API，不联网。
2. 使用`AXButton`的描述识别「允许」或`Allow`，也接受带对应语言快捷键提示的描述。上游实测值为「允许，键盘快捷键为 Command Return」。
3. 后台对话内容要切换后才出现在窗口中。读取侧栏`AXOutline`内的`“对话名”，状态`，确认目标被选中后才点击。选中状态有歧义或用户切走时停止这一轮。
4. Electron AX 树按 IPC 逐节点收费，Gemini 忙时全量扫描 4-8s；优化：跳过 StaticText/Image 子树、视口剪枝。
   隐藏（零尺寸）按钮也能 AXPress。
5. 发布产物同时包含arm64和x86_64，部署目标固定为macOS 12.0。

## 当前文件中继

- 串行队列负责领取请求和投递结果，最多四个工作任务并发执行。一个中继目录同一时间只由一个App实例处理。
- 每项任务使用独立的POSIX进程组。收尾时按组发送信号，输出分开按字节保留末尾64KiB。
- 归档后的请求不会自动重跑。中继使用在途记录识别异常退出的任务，使用待投递目录保留暂时写不进`outbox/`的结果。
- 关闭中继只停止领取新任务。退出App会取消在途命令。更多使用说明见[中继协议](BRIDGE.md)。

## 权限/签名坑

- 自签名证书 `GeminiApprover Code Signing`（登录钥匙串），designated requirement 是 identifier+certificate leaf，
  重编译授权不失效。**千万别退回 ad-hoc**（cdhash 每次变，授权必失效）。
- openssl 自签证书必须带 `keyUsage=critical,digitalSignature` + `extendedKeyUsage=critical,codeSigning`；
  不需要 add-trusted-cert，不信任的证书 codesign 照样签。
- tccutil reset 后设置里开关显示开可能无效，需关→重开+重启 App。本机已授权完毕。

## 菜单栏图标与刘海（v1.4.0 排查实录）

- 14 寸 MBP 刘海右缘约 x=856（逻辑宽 1512）；图标区放满后系统把放不下的图标乱停放在 x=80/134/591 等
  垃圾坐标=不可见。**截图会渲染刘海遮住的像素，造成"中间有空位"的错觉**——实测扫各进程
  AXExtrasMenuBar 的 AXPosition 才是真相。
- 解决：Cmd+拖图标到右侧安全位；或减少宽度大户（SIM流量文字、GeminiAppLauncher 等）；或装 Ice。
- NSPopover 对 AX 查询不可见（window_count=0 正常），自动化测试勿踩坑。
- Dock 隐藏后重开窗口途径：菜单栏图标→打开主窗口，或 Launchpad/Finder 再点 App（shouldHandleReopen 拉窗）。

## Gemini 侧背景知识

- **10 万文件限制**：Gemini 备份系统（APFS 克隆）对超 100,000 文件的文件夹备份失败并中断任务
  （二进制内字符串实证）。custo=139 万文件超 14 倍。规避：设置里关「备份失败时发出提醒」+
  开「使用按需文件备份」；或走中继（完全不触发备份）；或归档冷数据减文件数。
- 中继实战已验证（2026-12-09）：Gemini 自己用 `http.postBuffer` 参数 push + gh release list，
  原子写入/cwd/timeout 全按协议，一次成功。

## git push 网络坑

FlClash 代理下大二进制 push 报 HTTP 400/分帧错误。解法：
`git -c http.postBuffer=2147483648 -c http.version=HTTP/1.1 push`。
早期版本的中文DMG文件名曾被`gh`改成`Gemini.-x.x.x.dmg`。当前构建生成ASCII文件名`GeminiApprover-<版本号>.dmg`，可以直接上传。

## 锁屏边界

锁屏/屏保后一切 AX 操作被系统禁止，无解。方案：监视期间持 `IOPMAssertionTypePreventUserIdleDisplaySleep`
电源断言（有开关），暂停/退出自动释放。手动锁屏（Ctrl+Cmd+Q）和合盖无解。

## 已知不足 / Backlog

- App 版无崩溃自启（launchd KeepAlive 可加但需重新授权）
- 侧栏无引号格式的旧对话不参与状态检测，若它们产生审批会漏
- 后台切换批准会短暂打断用户输入（有开关可关）
- 未公证（分享面广需 $99 账号 notarization）；未做开机自启
- Gemini 高负载时扫描退化 5-8s/轮，AXObserver 推送代替轮询是潜在优化

## 快速上手

```bash
cd ~/gemini-approver
./build-dmg.sh && open ~/Applications/GeminiApprover.app   # 改代码后打包安装启动
git -c http.postBuffer=2147483648 -c http.version=HTTP/1.1 push origin main
# 发布时使用构建产物 GeminiApprover-<版本号>.dmg
# 回归测试使用临时目录和替身进程
bash tests/run.sh
```

## 2026-12-10上游v1.5.0的axtool记录

本节保留上游当时的实现。当前`axtool`随DMG分发，点击、扫描和中继调用方式见[中继协议](BRIDGE.md)。

- **起因**:Gemini 生成的图片在云端聊天窗,需点界面下载按钮——shell 够不着 UI,中继覆盖不了。
- **关键突破(已实证)**:中继执行的命令作为批准助手的子进程,**继承其辅助功能授权**
  (TCC 按责任进程归属,子进程默认归属父进程)。`AXIsProcessTrusted=true` 在子进程内成立。
- **axtool**(`app-src/axtool.swift` → 构建到 `bin/axtool`,build-dmg.sh 自动编译):
  scan(界面元素 JSON,`--all` 含静态文本)/ click(优先 AXPress 不抢焦点,失败退坐标)/
  clickxy / hover(悬停态按钮) / type(unicode 逐字符) / key(特殊键+修饰键) / drag。
  click 的 AXPress 依赖 collect() 时平行记录的 axEls 数组引用。
- **权限两件套已一次性授予**:完全磁盘访问(TCC 目录全通,实测 Documents 可读了)+
  屏幕录制(screencapture 已能出真实截图)。注意:未授权时 `ls ~/Documents` 这类命令会
  **静默挂住等系统弹窗**,中继表现为超时——排查权限问题先看这个特征。
- **协议文档四处同步**:应用内复制文本(bridgeProtocolText)= BRIDGE.md(脚本提取同步)=
  custo AGENTS.md + qishui HANDOFF_LATEST.md(第 5/6/7 条新增段)。BRIDGE.md 现在是从
  swift 源码提取生成的,改协议只改 bridgeProtocolText() 一处。
- 项目文档嵌入段标题是 `## 终端命令文件中继(本机已部署,沙箱受限操作必走此路)`,更新时认这个锚。
- 待办/边界:sudo 仍不行(无密码通道,除非配 NOPASSWD);keychain 逐项授权弹窗、
  生物识别/Apple ID 操作无法自动;axtool 不分发在 dmg 里(在仓库 bin/,别的机器需自行构建)。
- 一夜实战:Gemini 已通过中继跑了 80+ 命令(custoplan-001~054、ncm-001~022、approver-002),零故障。
