#!/bin/bash
# TYPE (type.review) 静态站构建
# 由 LazyCat GitHub Action 的 buildscript 在每次构建时执行：
#   拉取上游固定 commit → pnpm 构建 → 产物复制到 site/（打包进 LPK 的 content 目录）
#
# 上游源码不入库：这里在 CI 里现拉现编，打包仓库只保存 UPSTREAM.conf 里的版本指针。
set -euo pipefail
cd "$(dirname "$0")"

# shellcheck disable=SC1091
source ./UPSTREAM.conf

echo "==> upstream: $UPSTREAM_REPO @ $UPSTREAM_COMMIT"

rm -rf upstream site
mkdir -p upstream
git init --quiet upstream
git -C upstream remote add origin "$UPSTREAM_REPO"
# 直接按 commit 取（浅克隆），避免拉整个历史
git -C upstream fetch --quiet --depth 1 origin "$UPSTREAM_COMMIT"
git -C upstream checkout --quiet --detach FETCH_HEAD

ACTUAL_COMMIT="$(git -C upstream rev-parse HEAD)"
if [ "$ACTUAL_COMMIT" != "$UPSTREAM_COMMIT" ]; then
  echo "ERROR: upstream commit mismatch: got $ACTUAL_COMMIT, expected $UPSTREAM_COMMIT" >&2
  exit 1
fi
echo "==> checked out $ACTUAL_COMMIT ($(git -C upstream log -1 --format=%cs))"

# pnpm 版本与上游 CI 一致（pnpm 10）。装到仓库内的独立前缀并放到 PATH 最前面，
# 避免机器上已有的其它 pnpm 版本（如 12）被误用。
if ! command -v pnpm >/dev/null 2>&1 || ! pnpm --version | grep -q '^10\.'; then
  echo "==> installing pnpm 10 into local prefix"
  rm -rf .pnpm-home
  npm install --silent --no-audit --no-fund --prefix .pnpm-home pnpm@10
  export PATH="$PWD/.pnpm-home/node_modules/.bin:$PATH"
fi
echo "==> pnpm $(pnpm --version), node $(node --version)"
if ! pnpm --version | grep -q '^10\.'; then
  echo "ERROR: expected pnpm 10.x, got $(pnpm --version)" >&2
  exit 1
fi

cd upstream
# --ignore-scripts：跳过上游 prepare(lefthook) 与依赖安装脚本，构建不需要它们
pnpm install --frozen-lockfile --ignore-scripts
pnpm build

if [ ! -f dist/index.html ]; then
  echo "ERROR: build produced no dist/index.html" >&2
  ls -la dist >&2 || true
  exit 1
fi

cd ..
mkdir -p site
cp -R upstream/dist/. site/
# _headers 是 Cloudflare Pages 专用的响应头配置，对本地静态服务无意义，去掉避免混淆
rm -f site/_headers

echo "==> site built: $(du -sh site | cut -f1), files: $(find site -type f | wc -l)"
