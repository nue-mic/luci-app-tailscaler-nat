# luci-app-tailscaler-nat

OpenWrt 上的 Tailscale LuCI 管理插件，**额外支持「作为 NAT 网关」开关**：开启后本机作为网关，让局域网内其它**未安装 Tailscale 的设备**也能经本机访问整个 Tailscale 网络。

> 因为 OpenWrt 官方 `tailscale` 包占用了 `config/tailscale` 与 `init.d/tailscale`，本插件使用 `tailscaler` 作为名称，依赖并复用官方 `tailscale` 二进制。

## 功能

- Tailscale 启用/状态/登录/注销
- 允许组网（`--accept-routes`）
- 公开网段（`--advertise-routes`）
- 自定义服务器（headscale 等）
- **作为 NAT 网关（masquerade）** —— 本仓库新增

## 「作为 NAT 网关」是什么

不勾选时，本机只是一个普通 Tailscale 客户端。

勾选后，每次服务启动会自动向防火墙注入两条 nftables 片段：

| 文件 | 作用 |
| :-- | :-- |
| `/usr/share/nftables.d/chain-post/srcnat/30-tailscaler-nat.nft` | `oifname "tailscale*" masquerade` —— 出 Tailscale 的流量做源地址改写 |
| `/usr/share/nftables.d/chain-post/forward/30-tailscaler-nat.nft` | 放行 LAN↔Tailscale 转发 + MSS 钳制（tailscale0 MTU 1280） |

取消勾选（或停止服务）则自动删除这两条片段并 reload 防火墙，恢复纯客户端模式。开关逻辑全部在 `/etc/init.d/tailscaler` 里，每次 `start` 按 `uci` 配置幂等地应用/清除。

### 为什么需要它

Tailscale 把对端路由放在独立的策略路由表里，且默认不会对「LAN → tailnet」方向的转发流量做 NAT。于是 LAN 设备经本机访问 Tailscale 对端时，源地址仍是 `192.168.x.x`，对端没有回程路由 → 单向不通。本开关用 masquerade 把源地址改写成本机的 Tailscale 地址，回程闭合。

### 配套：上游路由静态路由

本机通常不是主网关，所以还需要在**上游主路由**上加一条静态路由，把 Tailscale 网段指向本机 LAN 地址，例如：

```
目的网段 100.64.0.0/10 (或具体的 100.x.x.0/24)   下一跳/网关 = 本机 LAN IP
```

之后局域网任意设备即可直接访问 Tailscale 对端。

## 安装

下载对应架构的 ipk（GitHub Actions 自动构建，见 Actions 页 / Artifacts），然后：

```sh
opkg install luci-app-tailscaler_*.ipk
# 已装旧版本时会自动升级覆盖
```

依赖：OpenWrt 官方 `tailscale` 包。

## 配置项（`/etc/config/tailscaler`）

```
config settings
	option enabled '0'
	option acceptRoutes '0'
	option masq '0'          # 1 = 作为 NAT 网关
	option advertiseRoutes ''
	option hostname ''
	option loginServer ''
	option authKey ''
```

命令行直接开关 NAT 网关：

```sh
uci set tailscaler.@settings[0].masq='1'   # 0 关 / 1 开
uci commit tailscaler
/etc/init.d/tailscaler restart
```

## 本地构建前端

```sh
cd web
pnpm install
pnpm run build        # 产物在 web/dist/luci-static/tailscaler/
```

CI（`.github/workflows/openwrt_ipk.yaml`）会自动构建前端并用 OpenWrt SDK 打出 ipk；push 到 `main` 即触发（默认 x64），也可在 Actions 页手动 `workflow_dispatch` 选择 `arm64 / x64 / mipsel / all`。

## 服务管理

```sh
/etc/init.d/tailscaler start
/etc/init.d/tailscaler stop
/etc/init.d/tailscaler restart
```
