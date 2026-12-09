#!/usr/bin/env bash
# =========================================================
#  liteshorin 一键安装脚本（Arch Linux）
#  复用 dito Arch 仓库（repo.dito.asia，tailscale + 局域网双源）
#  用法: curl -fsSL https://repo.dito.asia/install-liteshorin.sh | sudo bash
# =========================================================
set -euo pipefail

REPO_SERVER_PUB="https://repo.dito.asia/x86_64"
REPO_SERVER_LAN="http://192.168.1.20:8180/x86_64"
PUBKEY_URL="${REPO_SERVER_PUB}/dito-repo.pub"

echo "==> liteshorin 安装程序"

# ---------- 环境检查 ----------
command -v pacman >/dev/null 2>&1 || { echo "错误: 需要 Arch Linux(pacman)"; exit 1; }
if [ "$(id -u)" -ne 0 ]; then
  echo "错误: 请用 root 或 sudo 运行:"
  echo "      curl -fsSL https://repo.dito.asia/install-liteshorin.sh | sudo bash"
  exit 1
fi

# ---------- 1. 添加仓库源(幂等, 双 Server 自动回落) ----------
if grep -q '^\[dito-repo\]' /etc/pacman.conf; then
  echo "==> dito-repo 已在 pacman.conf, 跳过"
else
  cp /etc/pacman.conf "/etc/pacman.conf.bak.$(date +%s)"
  cat >> /etc/pacman.conf <<EOF

[dito-repo]
Server = ${REPO_SERVER_PUB}
Server = ${REPO_SERVER_LAN}
SigLevel = Required
EOF
  echo "==> 已添加 [dito-repo]（公网 + 局域网双源）并备份原配置"
fi

# ---------- 2. 导入并信任签名公钥(幂等) ----------
if pacman-key --list-keys 2>/dev/null | grep -q "Dito Arch Repo"; then
  echo "==> 签名公钥已信任"
else
  echo "==> 下载并信任签名公钥..."
  if ! curl -fsSL --connect-timeout 5 -o /tmp/dito-repo.pub "${REPO_SERVER_PUB}/dito-repo.pub"; then
    curl -fsSL --connect-timeout 5 -o /tmp/dito-repo.pub "${REPO_SERVER_LAN}/dito-repo.pub"
  fi
  pacman-key --add /tmp/dito-repo.pub || { echo "!! 公钥导入失败"; rm -f /tmp/dito-repo.pub; exit 1; }
  FPR=$(gpg --show-keys --with-colons /tmp/dito-repo.pub 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')
  [ -n "$FPR" ] || { echo "!! 无法读取公钥指纹"; rm -f /tmp/dito-repo.pub; exit 1; }
  pacman-key --lsign-key "$FPR"
  rm -f /tmp/dito-repo.pub
  echo "==> 公钥已本地信任: $FPR"
fi

# ---------- 3. 刷新并安装 ----------
echo "==> 刷新仓库数据库..."
pacman -Sy

echo "==> 安装 liteshorin"
pacman -S --noconfirm liteshorin

echo ""
echo "完成! 运行: liteshorin"
echo "  [1]主页  [2]项目  [3]3D名字动画  [r]刷新  [q]退出"
echo "提醒: 后续升级用 sudo pacman -Syu"