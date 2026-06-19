#!/usr/bin/env bash
# =============================================================================
# build-ipk.sh — 生成单个「all 架构」luci-app-tailscaler OpenWrt .ipk
#
#   构建前端(web) -> 用 nfpm 按 openwrt/nfpm.yaml 打成 arch=all 的 ipk。
#   该包不含 CPU 二进制；装机时 postinst 调 tailscale-fetch 按本机 CPU
#   拉官方最新 tailscale 静态二进制。一个包到处可装。
#
# 用法:
#   ./openwrt/build-ipk.sh --version 1.0.0 [--release 1] [--out dist-ipk] [--skip-web]
#   VERSION=1.0.0 ./openwrt/build-ipk.sh
#
# 依赖: nfpm (go install github.com/goreleaser/nfpm/v2/cmd/nfpm@latest), pnpm+node
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

VERSION="${VERSION:-}"
PKG_RELEASE="${PKG_RELEASE:-1}"
OUT="${OUT:-dist-ipk}"
SKIP_WEB=0

while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION="${2:-}"; shift 2 ;;
    --release) PKG_RELEASE="${2:-}"; shift 2 ;;
    --out)     OUT="${2:-}"; shift 2 ;;
    --skip-web) SKIP_WEB=1; shift ;;
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
done

[ -n "$VERSION" ] || { echo "[x] need --version (or VERSION env)" >&2; exit 1; }
VERSION="${VERSION#v}"
command -v nfpm >/dev/null 2>&1 || { echo "[x] nfpm not found: go install github.com/goreleaser/nfpm/v2/cmd/nfpm@latest" >&2; exit 1; }

cd "$ROOT"

# 1) 构建前端 bundle
if [ "$SKIP_WEB" = 0 ]; then
  echo "[*] building web frontend ..."
  ( cd web && pnpm install && pnpm run build )
fi
[ -f web/dist/luci-static/tailscaler/index.js ] || { echo "[x] web/dist/luci-static/tailscaler/index.js missing" >&2; exit 1; }

# 2) 同步随包 VERSION 文件(fetch 离线兜底版本)— 用仓库内的 tailscale 默认版本, 不覆盖
#    (随包 VERSION 是 tailscale 二进制版本, 与本 ipk 版本 $VERSION 无关)

# 3) 渲染 nfpm 配置并打包
mkdir -p "$OUT"
TMP_YAML="$(mktemp)"
trap 'rm -f "$TMP_YAML"' EXIT
sed -e "s/__PKG_VERSION__/${VERSION}/g" -e "s/__PKG_RELEASE__/${PKG_RELEASE}/g" \
    openwrt/nfpm.yaml > "$TMP_YAML"

OUTFILE="${OUT}/luci-app-tailscaler_${VERSION}-${PKG_RELEASE}_all.ipk"
echo "[*] nfpm packaging -> ${OUTFILE}"
nfpm package -f "$TMP_YAML" -p ipk -t "$OUTFILE"
echo "[+] built: ${OUTFILE} ($(wc -c < "$OUTFILE" | tr -d ' ') bytes)"
