#!/bin/sh
# 安装/升级后: 拉官方最新 tailscale 二进制, 避免与系统自带 tailscale 守护双开, 启用本服务。
[ -n "${IPKG_INSTROOT:-}" ] && exit 0   # 镜像/离线构建阶段不执行运行期动作

# 1) 按本机 CPU 拉官方最新静态二进制
if [ -x /usr/sbin/tailscale-fetch ]; then
	/usr/sbin/tailscale-fetch || echo "[tailscaler] warning: tailscale-fetch failed, will retry on service start"
fi

# 2) 停用系统自带 tailscale 守护(本包自管 tailscaled, 避免端口/socket 冲突)
if [ -x /etc/init.d/tailscale ]; then
	/etc/init.d/tailscale stop 2>/dev/null
	/etc/init.d/tailscale disable 2>/dev/null
fi

# 3) 启用本服务; 若配置已启用则重启以应用新版
/etc/init.d/tailscaler enable 2>/dev/null
if [ "$(uci -q get tailscaler.@settings[0].enabled 2>/dev/null)" = "1" ]; then
	/etc/init.d/tailscaler restart 2>/dev/null || /etc/init.d/tailscaler start 2>/dev/null
fi

rm -f /tmp/luci-indexcache* 2>/dev/null
exit 0
