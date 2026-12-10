#!/bin/bash
set -euo pipefail
cd -P "$(dirname "$0")/.."

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/gemini-approver-tests.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT

swiftc -parse-as-library app-src/ApproverCore.swift tests/ApprovalTests.swift \
    -o "$test_dir/approval-tests"
"$test_dir/approval-tests"

swiftc -parse-as-library app-src/BridgeWatcher.swift tests/bridge-tests.swift \
    -o "$test_dir/bridge-tests"
"$test_dir/bridge-tests"

swiftc -D AXTOOL_TESTING -parse-as-library app-src/axtool.swift tests/axtool-tests.swift \
    -o "$test_dir/axtool-tests"
"$test_dir/axtool-tests"

swiftc -parse-as-library app-src/FileLog.swift tests/log-tests.swift -o "$test_dir/log-tests"
"$test_dir/log-tests"

swiftc -parse-as-library app-src/MenuBarPanel.swift tests/menu-panel-tests.swift -o "$test_dir/menu-panel-tests"
"$test_dir/menu-panel-tests"

for script in build.sh build-dmg.sh start.sh stop.sh; do
    bash -n "$script"
done
bash tests/watcher-tests.sh

# App复制到剪贴板的协议和仓库正文使用相同内容。
awk '/^## 终端命令文件中继协议/{body=1} body' BRIDGE.md > "$test_dir/bridge-doc"
awk '
    /^## 终端命令文件中继协议/{body=1}
    body && /^"""/{exit}
    body{gsub(/\\"/, "\""); print}
' app-src/GeminiApprover.swift > "$test_dir/bridge-clipboard"
diff -u "$test_dir/bridge-doc" "$test_dir/bridge-clipboard"
