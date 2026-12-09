#!/usr/bin/env bash
# =========================================================
#  发布 liteshorin 到 dito NAS Arch 仓库（ssh 走 tailnet）
#
#  用法:
#    ./scripts/publish-dito.sh <ssh目标> <NAS仓库目录>
#  示例:
#    ./scripts/publish-dito.sh youruser@100.88.190.64 /srv/repo/x86_64
#
#  流程: makepkg 打包 → scp 上传 → NAS 上 repo-add 签名入库
#  签名使用 NAS 上已有的 "Dito Arch Repo" 私钥（与 dito/zmusic 同库）
# =========================================================
set -euo pipefail
cd "$(dirname "$0")/.."

SSH_TARGET=${1:-${SSH_TARGET:-巫元昱@100.88.190.64}}   # tailnet
NAS_REPO_DIR=${2:-${NAS_REPO_DIR:-/volume1/archrepo/x86_64}}
NAS_WEB_ROOT=${NAS_WEB_ROOT:-$(dirname "$NAS_REPO_DIR")}   # 一键脚本放 web 根
if [ -z "$SSH_TARGET" ] || [ -z "$NAS_REPO_DIR" ]; then
  echo "用法: $0 <ssh目标> <NAS仓库目录>"
  echo "示例: $0 youruser@100.88.190.64 /srv/repo/x86_64   # 走 tailnet"
  exit 1
fi

echo "==> makepkg 打包"
makepkg -sf --noconfirm

pkg=$(ls -t liteshorin-*-x86_64.pkg.tar.zst | head -1)
ver=$(echo "$pkg" | sed -E 's/liteshorin-(.*)-x86_64\.pkg\.tar\.zst/\1/')
echo "==> 打包完成: $pkg"

echo "==> 上传 $pkg 到 $SSH_TARGET:$NAS_REPO_DIR (tailnet ssh)"
ssh "$SSH_TARGET" "mkdir -p '$NAS_REPO_DIR'"
scp "$pkg" "$SSH_TARGET:$NAS_REPO_DIR/"

echo "==> NAS 上 repo-add 入库并签名（Dito Arch Repo 密钥）"
ssh "$SSH_TARGET" "PKG='$pkg' && cd '$NAS_REPO_DIR' && repo-add dito-repo.db.tar.gz \"\$PKG\" && ls -l \"\$PKG\"*.sig dito-repo.db.tar.gz*"

echo "==> 同步一键安装脚本到 web 根 $NAS_WEB_ROOT"
scp scripts/install-liteshorin.sh "$SSH_TARGET:$NAS_WEB_ROOT/install-liteshorin.sh"

echo ""
echo "发布完成 ✅ 版本 $ver"
echo "安装验证: curl -fsSL https://repo.dito.asia/install-liteshorin.sh | sudo bash"