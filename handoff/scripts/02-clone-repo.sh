#!/bin/bash
# 02 - 克隆已打包好的源码仓库（polystrata-kvmem）并校验
#
# 与旧版（02-fetch-and-patch.sh）的区别：
#   旧版：clone 上游 kvmem + 拉 polystrata 子模块 + 打 10 个补丁 + 校验树哈希
#   新版：仓库里已经是「polystrata 引擎树 + kvmem 核心 + Python 前端」的合成体，
#         没有子模块、没有补丁链、没有 prepare-backends.py。一条 clone 就够。
#
# 仓库是私有的，需要 GitHub token（classic PAT 的 repo scope，或 fine-grained 的
# Contents:Read）。token 用环境变量给，不要写进脚本：
#   GH_TOKEN=ghp_xxx ./02-clone-repo.sh
#
# 可调环境变量：
#   PROJ=$HOME/polystrata-kvmem   克隆到哪
#   REPO_SLUG=13223868187/polystrata-kvmem
#   BRANCH=main
#   GH_TOKEN=<token>              私有仓库必需
set -euo pipefail

PROJ=${PROJ:-$HOME/polystrata-kvmem}
REPO_SLUG=${REPO_SLUG:-13223868187/polystrata-kvmem}
BRANCH=${BRANCH:-main}

echo "== 1. 克隆 =="
if [ -d "$PROJ/.git" ]; then
  echo "已存在 $PROJ，跳过 clone（如需重来：先删掉该目录）"
  cd "$PROJ"
  git fetch origin "$BRANCH"
else
  if [ -z "${GH_TOKEN:-}" ]; then
    echo "缺少 GH_TOKEN：仓库是私有的，clone 需要 token。" >&2
    echo "  GH_TOKEN=<你的 token> $0" >&2
    exit 1
  fi
  mkdir -p "$(dirname "$PROJ")"
  # token 只出现在这次 clone 的 URL 里；clone 完成后把 remote 改回不带 token 的形式
  git clone --depth 1 --branch "$BRANCH" \
    "https://x-access-token:${GH_TOKEN}@github.com/${REPO_SLUG}.git" "$PROJ"
  cd "$PROJ"
  git remote set-url origin "https://github.com/${REPO_SLUG}.git"
fi

echo
echo "== 2. 版本 =="
git log -1 --format='%H %s'
echo "branch: $(git rev-parse --abbrev-ref HEAD)"

echo
echo "== 3. 结构校验 =="
# 这 6 个路径缺任何一个，后面的 03/04 都跑不起来，所以在这里一次性断言
need=(
  "engine/CMakeLists.txt"
  "kvmem/CMakeLists.txt"
  "kvmem/include/kvmem/memory_contract.hpp"
  "terminal/serve/server.py"
  "terminal/serve/kvmem.py"
  "tools/polystrata/server.py"
)
missing=0
for p in "${need[@]}"; do
  if [ -e "$p" ]; then
    echo "  ok   $p"
  else
    echo "  MISS $p" >&2
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  echo "结构不完整，中止。" >&2
  exit 1
fi

# vendored ggml 在 engine/third_party/strata-ggml，不需要联网下载
if [ -d "engine/third_party/strata-ggml" ]; then
  echo "  ok   engine/third_party/strata-ggml（vendored，无需下载）"
else
  echo "  warn engine/third_party/strata-ggml 不存在，configure 可能要去拉依赖" >&2
fi

echo
echo "== 4. 大小 =="
du -sh "$PROJ" 2>/dev/null || true
echo
echo "完成。源码在 $PROJ"
echo "下一步：scripts/03-build.sh"
