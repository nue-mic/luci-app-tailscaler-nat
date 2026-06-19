#!/bin/sh
# 卸载/升级前: 停服务
[ -n "${IPKG_INSTROOT:-}" ] && exit 0
/etc/init.d/tailscaler stop 2>/dev/null
exit 0
