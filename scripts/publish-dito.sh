#!/usr/bin/env bash
# =========================================================
#  发布 liteshorin 到 Arch 仓库（ssh 走 tailnet）
#
#  用法:
#    ./scripts/publish-dito.sh <ssh目标> <NAS仓库目录>
#  示例:
#    ./scripts/publish-dito.sh youruser@nas-tailnet /path/to/repo/x86_64
#
#  流程: makepkg 打包 → docker 容器内 root 权限上传 + 签名入库
#  （NAS 上仓库目录归 root，普通用户不可写；用 alpine 容器 +
#    GNUPGHOME 指向仓库 gpg 目录完成 repo-add 签名）
#  需要额外参数: GNUPG 目录（NAS 上签名密钥所在，如 /path/archrepo-gpg）
#    GNUPG_DIR=/path/archrepo-gpg ./scripts/publish-dito.sh ...
# =========================================================
set -euo pipefail
cd "$(dirname "$0")/.."

SSH_TARGET=${1:-${SSH_TARGET:-}}
NAS_REPO_DIR=${2:-${NAS_REPO_DIR:-}}
GNUPG_DIR=${GNUPG_DIR:-}
if [ -z "$SSH_TARGET" ] || [ -z "$NAS_REPO_DIR" ] || [ -z "$GNUPG_DIR" ]; then
  echo "用法: GNUPG_DIR=<gpg目录> $0 <ssh目标> <NAS仓库目录>"
  echo "示例: GNUPG_DIR=/path/archrepo-gpg $0 youruser@nas-tailnet /path/to/repo/x86_64"
  exit 1
fi

echo "==> makepkg 打包"
makepkg -sf --noconfirm

pkg=$(ls -t liteshorin-*-x86_64.pkg.tar.zst | head -1)
ver=$(echo "$pkg" | sed -E 's/liteshorin-(.*)-x86_64\.pkg\.tar\.zst/\1/')
echo "==> 打包完成: $pkg"

echo "==> 上传并在 NAS 上签名入库（docker 容器内以 root 操作）"
cat "$pkg" | ssh "$SSH_TARGET" "docker run --rm -i \
  -v '$NAS_REPO_DIR':/r -v '$GNUPG_DIR':/g \
  docker.m.daocloud.io/library/alpine:latest sh -c '
    apk add --no-cache gnupg pacman >/dev/null 2>&1
    rm -f /g/S.gpg-agent* /g/S.scdaemon
    export GNUPGHOME=/g
    cat > /r/$pkg
    # 包签名
    gpg --batch --yes --pinentry-mode loopback \
      --detach-sign --output /r/$pkg.sig /r/$pkg
    # 入库 + 仓库数据库签名
    repo-add -s /r/dito-repo.db.tar.gz /r/$pkg
    ls -l /r/$pkg* /r/dito-repo.db.tar.gz*
  '"

echo "==> 同步一键安装脚本到 web 根（仓库目录的上一级）"
web_root=$(dirname "$NAS_REPO_DIR")
cat scripts/install-liteshorin.sh | ssh "$SSH_TARGET" \
  "docker run --rm -i -v '$web_root':/w docker.m.daocloud.io/library/alpine:latest \
   sh -c 'cat > /w/install-liteshorin.sh && chmod 644 /w/install-liteshorin.sh'"

echo ""
echo "发布完成 ✅ 版本 $ver"
echo "验证: pacman -Sl dito-repo | grep liteshorin"