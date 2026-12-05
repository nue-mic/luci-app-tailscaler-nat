# luci-app-tailscaler-nat

OpenWrt 上的 Tailscale LuCI 管理插件 —— **单个 `all` 架构包，一个 ipk 装遍所有平台**，并自带**「作为 NAT 网关」勾选开关**，安装时拉取**官方最新版 tailscale**。

> 设计参考 frpc-manager 的 OpenWrt 打包方式：用 [nfpm](https://github.com/goreleaser/nfpm) 打一个 `Architecture: all` 的 ipk（不走 OpenWrt SDK），包内**不含 CPU 二进制**，只装壳子（自包含 procd 服务 + UCI 配置 + LuCI 网页 + `tailscale-fetch`）。

## 核心特性

- **一个 all 包通吃所有平台**：装机时 `tailscale-fetch` 按本机 CPU 架构从 `pkgs.tailscale.com` 下载对应的官方 **最新稳定版** `tailscale` / `tailscaled` 静态二进制（amd64 / arm64 / arm / mipsle / mips / 386 / riscv64 …）。
- **核心永远最新**：摆脱 OpenWrt 官方源里卡住的旧版本（如 1.80.3），始终拉官方 stable 最新（当前 1.98.4）。
- **自包含**：自管 `tailscaled`，不依赖系统自带 `tailscale` 源包（安装时自动停用以避免双开）。
- **「作为 NAT 网关」开关**：开启后本机作为网关，LAN 内**未装 Tailscale 的设备**也能经本机访问整个 Tailscale 网络（masquerade）。

## 安装

从 [Releases](https://github.com/nue-mic/luci-app-tailscaler-nat/releases) 下载对应包（任意 CPU 架构同一个包）：

- **OpenWrt ≤ 24.10（opkg）** —— `_all.ipk`：
  ```sh
  opkg install luci-app-tailscaler_*_all.ipk
  ```
- **OpenWrt 25.x+（apk / APKv3）** —— `_all.apk`（未签名，需 `--allow-untrusted`）：
  ```sh
  apk add --allow-untrusted ./luci-app-tailscaler_*_all.apk
  ```

依赖：`luci-base luci-compat kmod-tun ca-bundle`（官方源均有）。安装时会自动按 CPU 拉取最新 tailscale 二进制（需联网，HTTPS）。

## 「作为 NAT 网关」

不勾选时本机只是普通 Tailscale 客户端。勾选后每次启动自动向防火墙注入：

| 文件 | 作用 |
| :-- | :-- |
| `…/chain-post/srcnat/30-tailscaler-nat.nft` | `oifname "tailscale*" masquerade` —— 出 Tailscale 流量做源地址改写 |
| `…/chain-post/forward/30-tailscaler-nat.nft` | 放行 LAN↔Tailscale 转发 + MSS 钳制 |

取消勾选/停止服务则自动删除并 reload 防火墙。**配套**：本机通常不是主网关，需在**上游主路由**把 Tailscale 网段（如 `100.64.0.0/10` 或具体 `100.x.x.0/24`）静态路由指向本机 LAN 地址。

## 配置 (`/etc/config/tailscaler`)

```
config settings
	option enabled '0'
	option acceptRoutes '0'
	option masq '0'          # 1 = 作为 NAT 网关
	option advertiseRoutes ''
	option hostname ''
	option loginServer ''
	option authkey ''
	option autoUpgrade '0'      # 1 = 定时自动升级核心(默认关闭)
	option autoUpgradeHour '4'  # 每天几点(0-23)的 30 分检查
```

命令行直接开关 NAT：

```sh
uci set tailscaler.@settings[0].masq='1'   # 0 关 / 1 开
uci commit tailscaler
/etc/init.d/tailscaler restart
```

## 升级 tailscale 核心

只升级 `tailscale` / `tailscaled` 二进制，不用重装整个包。LuCI「核心升级」区块可以检查更新、一键升级，并实时显示进度。

升级流程（`tailscale-upgrade`）：查询官方最新稳定版 → 检查闪存剩余空间 → 下载并用官方 `.sha256` 校验 → 新二进制自检 → 替换（旧版本保留为 `.bak`）→ 重启服务 → 最多等 60 秒确认重新上线。原本已连接的节点必须重新连上才算成功，否则**自动回滚**到旧版本。登录状态保存在 `/etc/tailscale/tailscaled.state`，升级后不用重新登录。

**定时自动升级**默认关闭。在页面勾选并选好时间，点「保存并应用」后会写入 crontab，每天检查一次，有新版本才升级。

命令行：

```sh
tailscale-fetch --check     # 查看当前版本 / 最新版本
tailscale-upgrade           # 升级 + 重启 + 确认上线, 失败回滚
tailscale-fetch 1.98.4      # 安装指定版本(只替换二进制, 不重启)
cat /tmp/tailscaler-upgrade.log
```

## 本地构建

```sh
# 需要 nfpm + node/pnpm
go install github.com/goreleaser/nfpm/v2/cmd/nfpm@latest
./openwrt/build-ipk.sh --version 1.0.0 --out dist-ipk
```

## 自动发布

`.github/workflows/release.yml`：push 到 `main` 自动 patch bump → nfpm 打 all 包 → 发 GitHub Release（含 ipk + `checksums.txt`）；也可在 Actions 页手动 `workflow_dispatch` 选 patch/minor/major。

## 目录结构

```
openwrt/
  nfpm.yaml            # 单 all 包打包配置
  build-ipk.sh         # 构建脚本(建前端 + nfpm)
  files/               # 随包文件: init.d / config / tailscale-fetch / tailscale-upgrade / tailscale-upwait / VERSION
  luci/                # LuCI 壳子: controller / view / acl / uci-defaults
  scripts/             # postinst / prerm / postrm
web/                   # Vue3+Vite 前端源码 (构建出 index.js)
```

## 服务管理

```sh
/etc/init.d/tailscaler start | stop | restart
```
