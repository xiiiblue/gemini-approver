<p align="center">
  <img src="app-src/AppIcon.png" alt="GeminiApprover图标" width="112" />
</p>

<h1 align="center">GeminiApprover</h1>

<p align="center">
  <strong>macOS 原生轻量级工具 · 自动批准 Gemini.app 确认弹窗 + 本地命令中继 + axtool UI 自动化</strong>
</p>

当你在 macOS 版 Gemini（`com.google.GeminiMacOS`）中并行跑多个自动化开发任务时，常见三个痛点：频繁手点「允许」打断节奏、沙箱无法执行受限本机命令（钥匙串/`git push`/`codesign`/超大目录）、以及纯终端够不着云端或桌面 App 的界面按钮。

**GeminiApprover**是一个原生macOS小工具，提供以下三项功能。

1. **自动批准**：基于 macOS 辅助功能（Accessibility）接口，静默完成前后台对话的自动确认。
2. **终端命令文件中继（v1.3+）**：监听 `~/gemini-bridge/inbox/`，把 Gemini 写入的本机命令在宿主环境代为执行并把结果写回 `outbox/`。
3. **UI 自动化扩展 `axtool`（v1.5+）**：中继子进程自动继承宿主 App 的辅助功能授权，配合 `axtool` 可扫描并操控任意 macOS App 界面，结合 `screencapture` 实现视觉闭环。

全程纯本地运行，不联网、不收集任何数据。

## 界面预览

| 主窗口 · 浅色运行态 | 主窗口 · 深色运行态 |
| :---: | :---: |
| ![主窗口浅色模式](docs/screenshots/main-light.png) | ![主窗口深色模式](docs/screenshots/main-dark.png) |

| 菜单栏全功能快捷浮窗 | 首次运行 · 权限引导 |
| :---: | :---: |
| ![菜单栏快捷浮窗](docs/screenshots/menubar-popover.png) | ![辅助功能授权引导](docs/screenshots/permission-guide.png) |

## 核心功能

- **前台自动批准**：检测到当前会话的「允许」按钮后点击。暂停会取消本轮后续动作，已经发给系统的单次点击无法撤回。
- **后台对话自动切换批准**：扫描侧栏中的等待会话，确认已切到目标后才审批。用户手动切走时停止本轮，保留用户选择。可以单独关闭后台切换。
- **终端命令文件中继（v1.3+）**：
  - 独立开关控制。关闭中继停止领取新任务，已领取的任务继续运行。
  - 请求先移入`done/`归档再执行，最多同时运行4项。每次提交使用唯一ID，重复ID会被拒绝。
  - 超时后清理同一进程组。结果目录暂时不可写时会重试，退出App会中断在途任务。
  - 主窗口与菜单栏浮窗均内置「复制中继协议说明」按钮，一键粘贴给 Gemini 对话即可启用（与 [BRIDGE.md](BRIDGE.md) 同步）。
- **UI 自动化工具 `axtool`（v1.5.0）**：
  - 工具随App分发，中继可以直接调用。扫描和操作界面需要macOS辅助功能授权。
  - 支持`scan`、`click`、`clickxy`、`hover`、`type`、`key`及`drag`。`click`优先使用`AXPress`，坐标回退前会核对目标窗口与元素。
  - 配合 `screencapture -x` 截屏与 `pbpaste`/`pbcopy` 剪贴板，可完成“扫描元素 → 悬停/点击 → 截屏确认”的完整 UI 自动化闭环。
- **菜单栏全功能浮窗 + 可隐藏 Dock 图标（v1.4.0）**：
  - 关闭主窗口不退出程序，顶部菜单栏浮窗已与主窗口功能全面对齐（计数重置、未授权提醒、4 项核心开关、复制协议说明、打开/清空日志、唤起主窗口与退出）；
  - 支持关闭「在 Dock 中显示图标」（切换为 `.accessory` 纯菜单栏模式），随时可通过菜单栏图标或从启动台/访达再次点击 App 唤回主窗口。
- **监视期间防自动锁屏**：开启监视时持有 `IOPMAssertionTypePreventUserIdleDisplaySleep` 电源断言，避免闲置锁屏导致辅助功能暂停；暂停或退出后立即释放。
- **精确计数与语义分色日志**：仅在 `AXPress` 实际成功时累加次数，日志按前台（绿）、后台（蓝）、中继（紫）、警告（橙）、系统（灰）分色展示，并同步写入 `~/gemini-approver/app.log`。

## 终端命令中继与 `axtool` 速览

完整协议见 [BRIDGE.md](BRIDGE.md)。命令中继流转如下：

```text
inbox/<ID>.request.json → done/<ID>.request.json → 执行 → outbox/<ID>.result.json
```

- 在`~/gemini-bridge/inbox/`先写`<ID>.tmp`，再原子改名为`<ID>.request.json`。请求包含`cmd`，可选的`cwd`默认为用户主目录，`timeout`默认300秒、上限3600秒。
- 结果JSON包含`exit_code`、`stdout`、`stderr`、`duration_sec`和`timed_out`。两路超长输出各保留末尾64KiB并加上截断提示。
- 中继命令可以直接使用`axtool`。在终端可用构建生成的`bin/axtool`，或使用App内的`Contents/MacOS/axtool`。

| 命令 | 用途 |
| --- | --- |
| `axtool scan --bundle <bundleId> [--depth N] [--all] [--output PATH]` | 输出界面元素JSON。使用`--output`可把完整结果保存到文件 |
| `axtool click --bundle <bundleId> --match "文字" [--index N]` | 点击匹配项。索引从0开始，坐标回退仅在目标可确认时启用 |
| `axtool clickxy <x> <y>` / `axtool hover <x> <y>` | 坐标点击 / 鼠标悬停（触发悬停态按钮如下载图标） |
| `axtool type "文本"` / `axtool key <键名> [--cmd] [--shift]` | Unicode 逐字符输入 / 特殊键与组合快捷键 |
| `axtool drag <x1> <y1> <x2> <y2>` | 拖拽操作 |

## 安装与首次使用

### 1. 下载安装

当前fork从源码构建。打开生成的`GeminiApprover-x.x.x.dmg`，将`GeminiApprover.app`拖入`Applications`文件夹。上游v1.5.1的历史安装包内，应用名为`Gemini批准助手.app`。

### 2. 首次打开

本应用使用个人自签名证书构建，未经过 Apple 公证：
- 在「应用程序」中右键点击`GeminiApprover.app`，选择「打开」，然后在弹窗中点击「打开」。
- 也可在「系统设置 → 隐私与安全性」底部点击「仍要打开」。

### 3. 授予系统权限

- 自动批准和`axtool`需要**辅助功能**权限。首次运行后点击窗口顶部「打开授权设置」，在「系统设置 → 隐私与安全性 → 辅助功能」中打开「GeminiApprover」。
- 使用中继访问桌面、文稿或下载目录时，可以在「隐私与安全性 → 完全磁盘访问权限」中为「GeminiApprover」开启权限，避免中继等待系统弹窗而超时。
- 使用`screencapture`截屏时，可以在「隐私与安全性 → 录屏与系统录音」中为「GeminiApprover」开启权限。

> 提示：在带刘海的 MacBook Pro 上，若顶部菜单栏图标过多，系统可能会把多余图标挤到刘海遮挡区域；按住 `Cmd` 拖动图标到右侧可见区即可正常显示。

## 原理与使用边界

- **基于 macOS Accessibility API（`AXUIElement`）**：通过系统无障碍接口识别「允许」按钮并执行 `AXPress`，不联网、不上传任何内容。
- **视口剪枝优化**：遍历时跳过 `AXStaticText` / `AXImage` 子树，前台通道仅扫描与窗口可视区域相交的节点，降低无障碍树访问开销。
- **锁屏说明**：macOS 在锁屏或合盖睡眠后会暂停一切辅助功能读取与操作。开启「监视时阻止屏幕自动锁屏」可避免闲置锁屏，但手动锁屏（`Ctrl + Cmd + Q`）或合盖后仍无法工作。
- **权限边界**：中继以当前用户完整权限执行命令，但不支持交互式 `sudo` 密码输入、钥匙串逐项授权弹窗及生物识别/Apple ID 确认。

## 从源码自行构建

App支持macOS 12及以上，构建需要macOS上的Xcode Command Line Tools。

```bash
./build-dmg.sh
```

脚本在临时目录构建同时支持Apple Silicon和Intel的App与`axtool`，验证签名和DMG后生成`GeminiApprover-x.x.x.dmg`，再安装到`~/Applications/GeminiApprover.app`。`--no-install`只构建产物。

默认签名身份为`GeminiApprover Code Signing`，其他身份可通过`GEMINI_APPROVER_SIGN_IDENTITY`指定。本机和CI可用临时签名执行`GEMINI_APPROVER_SIGN_IDENTITY=- ./build-dmg.sh --no-install`。产物目录可通过`GEMINI_APPROVER_OUTPUT_DIR`指定。

运行`bash tests/run.sh`执行回归测试。测试内容与升级注意事项见[修复记录](docs/repair-notes.md)。

## 仓库结构

| 路径 | 说明 |
| --- | --- |
| `app-src/GeminiApprover.swift` | SwiftUI界面和App状态管理 |
| `app-src/ApproverCore.swift` | 图形版和命令行版共用的审批逻辑 |
| `app-src/BridgeWatcher.swift` | 文件中继、进程执行和结果投递 |
| `app-src/FileLog.swift` | 日志文件创建和并发追加 |
| `app-src/axtool.swift` | macOS界面自动化命令行工具 |
| `app-src/AppIcon.icns` / `AppIcon.png` | macOS 多分辨率应用图标与 1024px 源图 |
| `BRIDGE.md` | 终端命令中继 + `axtool` UI 自动化协议完整规范 |
| `build-dmg.sh` | 一键编译 App 与 `axtool`、签名、安装至 `~/Applications` 并打包 `.dmg` |
| `docs/screenshots/` | README 展示用真实界面 Retina 截图 |
| `gemini_v3.swift` | 无界面命令行版监视器（调试/终端使用） |
| `start.sh` / `stop.sh` / `build.sh` | 命令行版启停与构建脚本 |

## 更新日志

### v1.5.0
- **新增 `axtool` UI 自动化体系**：中继子进程自动继承宿主 App 辅助功能授权，新增 `app-src/axtool.swift`（支持 `scan` / `click` / `clickxy` / `hover` / `type` / `key` / `drag`，`click` 优先 `AXPress` 不抢焦点），并纳入 `build-dmg.sh` 自动编译。
- **协议文档全量同步**：App 内「复制中继协议说明」与 [BRIDGE.md](BRIDGE.md) 同步补充 `axtool`、`screencapture` 截屏与剪贴板规范。

### v1.4.0
- **菜单栏浮窗功能与主窗口全面对齐**：浮窗新增计数重置、未授权提醒、命令文件中继与 Dock 图标开关、复制中继协议说明以及日志文件/清空日志操作。
- **新增「在 Dock 中显示图标」开关**：关闭后切换为纯菜单栏常驻模式（`.accessory`），状态持久化保存。

### v1.3.2
- **中继超时连根终止进程组**：改用 `posix_spawn` + `POSIX_SPAWN_SETPGROUP`，超时按进程组 `kill(-pid, ...)` 清理完整子进程树，被信号终止时按 bash 惯例返回 `128 + sig`。
- **修复并发中继 fd 泄漏**：启用 `POSIX_SPAWN_CLOEXEC_DEFAULT` 防止并发子进程继承彼此管道写端，快命令不再被慢命令拖住 EOF。

### v1.3.1
- **修复中继开关重启问题**：修复关闭再重新打开「命令文件中继」开关后监听线程未恢复运行的 Bug。

### v1.3.0
- **新增终端命令文件中继**：支持 `~/gemini-bridge/inbox` → `outbox` 异步命令执行与 `done/` 审计归档，新增协议文档 [BRIDGE.md](BRIDGE.md) 与界面一键复制协议说明按钮。

### v1.2.1
- 新增自定义 macOS 应用图标（`AppIcon.icns`），窗口与浮窗版本号改为动态读取 Bundle 信息。

### v1.2
- **修复双倍计数问题**：改用 `AXPress` 成功回调精确计数，解决此前后台审批计数翻倍问题。
- **全新原生 macOS 界面与菜单栏常驻浮窗**：卡片式主窗口（浅/深色自适应）+ 顶部菜单栏快捷面板 +「后台对话自动切换批准」独立开关。

### v1.1
- 新增监视期间阻止屏幕自动锁屏（`IOPMAssertionTypePreventUserIdleDisplaySleep`），改用稳定自签名证书保持升级后授权不失效。

### v1.0
- 首个图形界面版本，支持前后台自动批准、实时日志与 DMG 打包分发。
