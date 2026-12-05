#!/bin/sh
# 卸载/升级前: 停服务
[ -n "${IPKG_INSTROOT:-}" ] && exit 0
/etc/init.d/tailscaler stop 2>/dev/null
# 清掉定时自动升级任务(升级包时 postinst 重启服务会按配置重新写入)
if grep -qF '# tailscaler-auto-upgrade' /etc/crontabs/root 2>/dev/null; then
	sed -i '/# tailscaler-auto-upgrade/d' /etc/crontabs/root
	/etc/init.d/cron restart >/dev/null 2>&1
fi
exit 0
