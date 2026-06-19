#!/bin/sh
# 卸载后: 清 LuCI 缓存(NAT 片段由 stop_service 的 apply_firewall 0 已清)
[ -n "${IPKG_INSTROOT:-}" ] && exit 0
rm -f /tmp/luci-indexcache* 2>/dev/null
exit 0
