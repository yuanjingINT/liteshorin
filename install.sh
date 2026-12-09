#!/usr/bin/env bash
# 安装 liteshorin 到 ~/.local/bin
set -euo pipefail
cd "$(dirname "$0")"

cargo build --release
install -Dm755 target/release/shorin-tui "$HOME/.local/bin/liteshorin"

echo "✔ 已安装：$(command -v liteshorin)"
echo "  直接运行：liteshorin"