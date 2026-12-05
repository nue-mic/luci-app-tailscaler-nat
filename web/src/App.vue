<template>
    <div id="main">
        <!--  -->
        <h2>Tailscale Net</h2>
        <div class="cbi-map-descr">
            Tailscale 连接您的设备，以便轻松访问远程资源。<br>
            详情请查看 <a href="https://tailscale.com" target="_blank">tailscale</a>
        </div>
        <!-- tab 切换 -->
        <ul class="cbi-tabmenu">
            <li :class="tab === 'basic' ? 'cbi-tab' : 'cbi-tab-disabled'">
                <a href="#basic" @click="tab = 'basic'">基本设置</a>
            </li>
            <li :class="tab === 'info' ? 'cbi-tab' : 'cbi-tab-disabled'">
                <a href="#info" @click="tab = 'info'">连接信息</a>
            </li>
        </ul>
        <!-- ================= 基本设置 ================= -->
        <div v-show="tab === 'basic'">
        <div class="cbi-section">
            <h3>服务状态</h3>
            <div class="cbi-section-node">
                <div class="cbi-value cbi-value-last">
                    <label class="cbi-value-title">启用</label>
                    <div class="cbi-value-field">
                        <div class="cbi-checkbox">
                            <input name="enabled" type="checkbox" :value="false" v-model="config.enabled">
                            <label></label>
                        </div>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last">
                    <label class="cbi-value-title">服务状态</label>
                    <div class="cbi-value-field">
                        <a v-if="loading">加载中...</a>
                        <template v-else>
                            <a v-if="status?.BackendState" style="color:green"> {{ status?.BackendState }}</a>
                            <a v-else style="color:red">未运行</a>
                        </template>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="status?.Self?.ID">
                    <label class="cbi-value-title">当前节点</label>
                    <div class="cbi-value-field">
                        <a>
                            {{ status?.Self?.ID }}
                            <template v-if="status?.Self?.HostName">
                                （{{ status.Self.HostName }}）
                            </template>
                        </a>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="selfIPv4.length">
                    <label class="cbi-value-title">IPv4 地址</label>
                    <div class="cbi-value-field">
                        <code v-for="ip in selfIPv4" :key="ip" class="ts-ip">{{ ip }}</code>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="selfIPv6.length">
                    <label class="cbi-value-title">IPv6 地址</label>
                    <div class="cbi-value-field">
                        <code v-for="ip in selfIPv6" :key="ip" class="ts-ip">{{ ip }}</code>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="status?.Self?.DNSName">
                    <label class="cbi-value-title">MagicDNS 名称</label>
                    <div class="cbi-value-field">
                        <code class="ts-ip">{{ trimDot(status.Self.DNSName) }}</code>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="status?.AuthURL">
                    <label class="cbi-value-title">验证绑定</label>
                    <div class="cbi-value-field">
                        <a :href="status.AuthURL" target="_blank">{{ status.AuthURL }}</a>
                    </div>
                </div>
                <div class="cbi-value cbi-value-last" v-if="user?.DisplayName">
                    <label class="cbi-value-title">已绑定用户</label>
                    <div class="cbi-value-field">
                        <a href="https://login.tailscale.com/admin/machines/" target="_blank">{{ user.DisplayName }}</a>
                        <br />
                        <a @click="onLogout" style="color:green">注销登录并解除绑定</a>
                    </div>
                </div>
            </div>
        </div>
        <!--  -->
        <div class="cbi-section">
            <h3>全局设置</h3>
            <div class="cbi-section-node">
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">允许组网</label>
                    <div class="cbi-value-field">
                        <div class="cbi-checkbox">
                            <input name="acceptroutes" type="checkbox" :value="false" v-model="config.acceptRoutes">
                            <label></label>
                        </div>
                    </div>
                </div>
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">作为 NAT 网关</label>
                    <div class="cbi-value-field">
                        <div class="cbi-checkbox">
                            <input name="masq" type="checkbox" :value="false" v-model="config.masq">
                            <label></label>
                        </div>
                        <div class="cbi-value-description">
                            开启后本机作为网关：局域网内其它设备经本机访问 Tailscale 网络时自动做 NAT(masquerade)。<br>
                            需在上游主路由把 Tailscale 网段(如 <code>100.x.x.0/24</code>)静态路由指向本机 LAN 地址。
                        </div>
                    </div>
                </div>
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">设备名称</label>
                    <div class="cbi-value-field">
                        <div>
                            <input type="text" class="cbi-input-text" name="hostname" v-model.trim="config.hostname"
                                placeholder="例如: iStoreOS">
                        </div>
                        <div class="cbi-value-description">
                            留空则使用设备的名称
                        </div>
                    </div>
                </div>
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">公开网段</label>
                    <div class="cbi-value-field">
                        <div>
                            <input type="text" class="cbi-input-text" name="advertiseroutes" placeholder="IP地址,多个使用,分开"
                                v-model.trim="config.advertiseRoutes">
                        </div>
                        <div class="cbi-value-description">
                            允许被访问的网段 <code>192.168.100.0/24</code>
                        </div>
                    </div>
                </div>
            </div>
        </div>
        <!--  -->
        <div class="cbi-section">
            <h3>自定义服务器</h3>
            <div class="cbi-section-descr">
                使用
                <a href="https://github.com/juanfont/headscale" target="_blank">headscale</a>
                部署私有服务器
            </div>
            <div class="cbi-section-node">
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">服务器地址</label>
                    <div class="cbi-value-field">
                        <div>
                            <input type="text" class="cbi-input-text" name="loginserver" v-model.trim="config.loginServer"
                                placeholder="server 服务器地址,留空则不使用">
                        </div>
                    </div>
                </div>
                <!--  -->
                <div class="cbi-value">
                    <label class="cbi-value-title">令牌</label>
                    <div class="cbi-value-field">
                        <div>
                            <input type="password" class="cbi-input-password" name="authkey" v-model.trim="config.authkey"
                                placeholder="自定义令牌,留空则不使用">
                        </div>
                    </div>
                </div>
            </div>
        </div>
        <!--  -->
        <div class="cbi-section">
            <h3>核心升级</h3>
            <div class="cbi-section-descr">
                只升级 tailscale / tailscaled 核心二进制（来自 pkgs.tailscale.com 官方稳定版，sha256 校验）。
                升级后自动重启并重新连接，失败自动回滚到旧版本，无需重新登录。
            </div>
            <div class="cbi-section-node">
                <div class="cbi-value">
                    <label class="cbi-value-title">核心版本</label>
                    <div class="cbi-value-field">
                        <span v-if="checking">检查中...</span>
                        <template v-else>
                            当前 <code class="ts-ip">{{ version.current || '未安装' }}</code>
                            最新 <code class="ts-ip">{{ version.latest || '获取失败' }}</code>
                            <span v-if="version.upgradable" style="color:orange">有新版本</span>
                            <span v-else-if="version.latest" style="color:green">已是最新</span>
                            <small class="ts-muted" v-if="version.arch">（{{ version.arch }}）</small>
                        </template>
                    </div>
                </div>
                <div class="cbi-value">
                    <label class="cbi-value-title">操作</label>
                    <div class="cbi-value-field">
                        <button class="btn cbi-button" @click="getVersion(true)" :disabled="checking || upgrading">检查更新</button>
                        <button class="btn cbi-button cbi-button-apply" style="margin-left:8px" @click="onUpgrade"
                            :disabled="checking || upgrading || !version.upgradable">
                            {{ upgrading ? '升级中...' : (version.upgradable ? `升级到 ${version.latest}` : '升级核心') }}
                        </button>
                    </div>
                </div>
                <div class="cbi-value" v-if="upgrading || upgradeStatus.log">
                    <label class="cbi-value-title">升级进度</label>
                    <div class="cbi-value-field">
                        <div :style="{ color: upgradeStateColor }">
                            {{ upgradeStateText }}
                            <span v-if="upgradeNetErr" style="color:orange">（与路由器的连接暂时中断，等待恢复...）</span>
                        </div>
                        <pre class="ts-log">{{ upgradeStatus.log || '...' }}</pre>
                    </div>
                </div>
                <div class="cbi-value">
                    <label class="cbi-value-title">定时自动升级</label>
                    <div class="cbi-value-field">
                        <div class="cbi-checkbox">
                            <input name="autoupgrade" type="checkbox" :value="false" v-model="config.autoUpgrade">
                            <label></label>
                        </div>
                        <select v-if="config.autoUpgrade" class="cbi-input-select" style="width:auto;margin-left:8px"
                            v-model.number="config.autoUpgradeHour">
                            <option v-for="h in 24" :key="h - 1" :value="h - 1">每天 {{ String(h - 1).padStart(2, '0') }}:30</option>
                        </select>
                        <div class="cbi-value-description">
                            默认关闭。开启后每天定时检查，有新版本才升级，升级期间 Tailscale 会中断约 10~60 秒。<br>
                            需启用服务，并点「保存并应用」后生效。
                        </div>
                    </div>
                </div>
            </div>
        </div>
        <!--  -->
        <span class="cbi-page-actions control-group">
            <button class="btn cbi-button cbi-button-apply" @click="onSubmit" :disabled="disabled">保存并应用</button>
        </span>
        </div>
        <!-- ================= 连接信息 ================= -->
        <div v-show="tab === 'info'">
            <div class="cbi-section" v-if="loading">
                <div class="cbi-section-descr">加载中...</div>
            </div>
            <div class="cbi-section" v-else-if="!status?.BackendState">
                <h3>登录信息</h3>
                <div class="cbi-section-descr" style="color:red">服务未运行，无法获取连接信息。请先在「基本设置」中启用。</div>
            </div>
            <template v-else>
                <!-- 登录信息 -->
                <div class="cbi-section">
                    <h3>登录信息</h3>
                    <div class="cbi-section-node">
                        <div class="cbi-value">
                            <label class="cbi-value-title">登录状态</label>
                            <div class="cbi-value-field">
                                <span :style="{ color: status.BackendState === 'Running' ? 'green' : 'orange' }">
                                    {{ stateText(status.BackendState) }}
                                </span>
                                <small class="ts-muted">（{{ status.BackendState }}）</small>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.AuthURL">
                            <label class="cbi-value-title">验证绑定</label>
                            <div class="cbi-value-field">
                                <a :href="status.AuthURL" target="_blank">{{ status.AuthURL }}</a>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="user?.DisplayName || user?.LoginName">
                            <label class="cbi-value-title">登录账户</label>
                            <div class="cbi-value-field">
                                {{ user.DisplayName }}
                                <small class="ts-muted" v-if="user.LoginName && user.LoginName !== user.DisplayName">
                                    （{{ user.LoginName }}）
                                </small>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.CurrentTailnet?.Name">
                            <label class="cbi-value-title">Tailnet</label>
                            <div class="cbi-value-field">{{ status.CurrentTailnet.Name }}</div>
                        </div>
                        <div class="cbi-value" v-if="magicDNSSuffix">
                            <label class="cbi-value-title">MagicDNS</label>
                            <div class="cbi-value-field">
                                <code class="ts-ip">{{ magicDNSSuffix }}</code>
                                <small class="ts-muted" v-if="status.CurrentTailnet">
                                    {{ status.CurrentTailnet.MagicDNSEnabled ? '已启用' : '未启用' }}
                                </small>
                            </div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">控制服务器</label>
                            <div class="cbi-value-field">
                                {{ config.loginServer || 'Tailscale 官方 (controlplane.tailscale.com)' }}
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.Self">
                            <label class="cbi-value-title">密钥过期时间</label>
                            <div class="cbi-value-field">
                                <span v-if="status.Self.Expired" style="color:red">已过期</span>
                                <template v-else>{{ status.Self.KeyExpiry ? formatTime(status.Self.KeyExpiry) : '永不过期' }}</template>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.Version">
                            <label class="cbi-value-title">Tailscale 版本</label>
                            <div class="cbi-value-field">{{ status.Version }}</div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">健康检查</label>
                            <div class="cbi-value-field">
                                <span v-if="!status.Health?.length" style="color:green">正常</span>
                                <div v-else v-for="(h, i) in status.Health" :key="i" style="color:orange">{{ h }}</div>
                            </div>
                        </div>
                    </div>
                </div>
                <!-- 本机节点 -->
                <div class="cbi-section" v-if="status.Self">
                    <h3>本机节点</h3>
                    <div class="cbi-section-node">
                        <div class="cbi-value">
                            <label class="cbi-value-title">主机名</label>
                            <div class="cbi-value-field">
                                {{ status.Self.HostName }}
                                <span :style="{ color: status.Self.Online ? 'green' : 'red' }">
                                    ● {{ status.Self.Online ? '在线' : '离线' }}
                                </span>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.Self.DNSName">
                            <label class="cbi-value-title">DNS 名称</label>
                            <div class="cbi-value-field"><code class="ts-ip">{{ trimDot(status.Self.DNSName) }}</code></div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">IPv4 地址</label>
                            <div class="cbi-value-field">
                                <code v-for="ip in selfIPv4" :key="ip" class="ts-ip">{{ ip }}</code>
                                <template v-if="!selfIPv4.length">-</template>
                            </div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">IPv6 地址</label>
                            <div class="cbi-value-field">
                                <code v-for="ip in selfIPv6" :key="ip" class="ts-ip">{{ ip }}</code>
                                <template v-if="!selfIPv6.length">-</template>
                            </div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">已公开网段</label>
                            <div class="cbi-value-field">
                                <code v-for="r in status.Self.PrimaryRoutes || []" :key="r" class="ts-ip">{{ r }}</code>
                                <template v-if="!status.Self.PrimaryRoutes?.length">-</template>
                                <div class="cbi-value-description">已被控制台批准并生效的子网路由</div>
                            </div>
                        </div>
                        <div class="cbi-value" v-if="status.Self.Tags?.length">
                            <label class="cbi-value-title">标签</label>
                            <div class="cbi-value-field">{{ status.Self.Tags.join(', ') }}</div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">出口节点</label>
                            <div class="cbi-value-field">
                                {{ status.Self.ExitNodeOption ? '已作为出口节点' : '否' }}
                            </div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">DERP 中继</label>
                            <div class="cbi-value-field">{{ status.Self.Relay || '-' }}</div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">本机端点</label>
                            <div class="cbi-value-field">
                                <code v-for="a in status.Self.Addrs || []" :key="a" class="ts-ip">{{ a }}</code>
                                <template v-if="!status.Self.Addrs?.length">-</template>
                                <div class="cbi-value-description">其它节点尝试直连本机时使用的公网/内网地址</div>
                            </div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">节点 ID</label>
                            <div class="cbi-value-field"><code class="ts-ip">{{ status.Self.ID }}</code></div>
                        </div>
                        <div class="cbi-value">
                            <label class="cbi-value-title">节点公钥</label>
                            <div class="cbi-value-field"><code class="ts-ip ts-break">{{ status.Self.PublicKey }}</code></div>
                        </div>
                        <div class="cbi-value" v-if="formatTime(status.Self.Created) !== '-'">
                            <label class="cbi-value-title">加入时间</label>
                            <div class="cbi-value-field">{{ formatTime(status.Self.Created) }}</div>
                        </div>
                    </div>
                </div>
                <!-- 网络中的设备 -->
                <div class="cbi-section">
                    <h3>网络中的设备（{{ peers.filter(p => p.Online).length }} 在线 / {{ peers.length }} 台）</h3>
                    <div class="cbi-section-descr" v-if="!peers.length">暂无其它设备</div>
                    <div v-else class="ts-table-wrap">
                        <table class="table cbi-section-table">
                            <tr class="tr table-titles">
                                <th class="th">设备</th>
                                <th class="th">IPv4</th>
                                <th class="th">IPv6</th>
                                <th class="th">系统</th>
                                <th class="th">状态</th>
                                <th class="th">连接方式</th>
                                <th class="th">流量 ↓/↑</th>
                            </tr>
                            <tr class="tr cbi-rowstyle-1" v-for="p in peers" :key="p.PublicKey">
                                <td class="td">
                                    <div>{{ p.HostName }}</div>
                                    <small class="ts-muted">{{ trimDot(p.DNSName) }}</small>
                                    <div v-if="p.ExitNodeOption"><small style="color:#1e88e5">可作为出口节点{{ p.ExitNode ? '（使用中）' : '' }}</small></div>
                                    <div v-if="p.PrimaryRoutes?.length"><small class="ts-muted">子网: {{ p.PrimaryRoutes.join(', ') }}</small></div>
                                </td>
                                <td class="td"><code v-for="ip in ipv4(p.TailscaleIPs)" :key="ip" class="ts-ip">{{ ip }}</code></td>
                                <td class="td"><code v-for="ip in ipv6(p.TailscaleIPs)" :key="ip" class="ts-ip ts-break">{{ ip }}</code></td>
                                <td class="td">{{ p.OS || '-' }}</td>
                                <td class="td">
                                    <span v-if="p.Online" style="color:green">● 在线</span>
                                    <template v-else>
                                        <span style="color:#999">● 离线</span>
                                        <div><small class="ts-muted">最后在线: {{ formatTime(p.LastSeen) }}</small></div>
                                    </template>
                                </td>
                                <td class="td">
                                    <template v-if="p.CurAddr">直连<div><small class="ts-muted">{{ p.CurAddr }}</small></div></template>
                                    <template v-else-if="p.Relay && p.Active">中继 ({{ p.Relay }})</template>
                                    <template v-else-if="p.Online">空闲</template>
                                    <template v-else>-</template>
                                </td>
                                <td class="td">{{ formatBytes(p.RxBytes) }} / {{ formatBytes(p.TxBytes) }}</td>
                            </tr>
                        </table>
                    </div>
                </div>
            </template>
        </div>
    </div>
</template>
<script setup lang="ts">
import { computed, ref } from 'vue';
const BASEURL = "/cgi-bin/luci/admin/services/tailscaler"
const tab = ref<'basic' | 'info'>(location.hash === '#info' ? 'info' : 'basic')
const loading = ref(true)
const disabled = ref(false)
const config = ref<ResponseConfig>({})
const status = ref<ResponseStatus>({})
const user = ref<ResponseStatusUser>({})
const userID = ref<number>()

// ---- 展示辅助 ----
const ipv4 = (ips?: string[] | null) => (ips || []).filter(ip => !ip.includes(':'))
const ipv6 = (ips?: string[] | null) => (ips || []).filter(ip => ip.includes(':'))
const trimDot = (s?: string) => (s || '').replace(/\.$/, '')
// Go 零值时间为 0001-01-01T00:00:00Z
const formatTime = (s?: string) => {
    if (!s || s.startsWith('0001-')) return '-'
    const d = new Date(s)
    return isNaN(d.getTime()) ? s : d.toLocaleString()
}
const formatBytes = (n?: number) => {
    if (!n) return '0 B'
    const units = ['B', 'KB', 'MB', 'GB', 'TB']
    let i = 0
    while (n >= 1024 && i < units.length - 1) { n /= 1024; i++ }
    return `${n.toFixed(i ? 1 : 0)} ${units[i]}`
}
const STATE_TEXT: Record<string, string> = {
    Running: '已连接',
    Starting: '启动中',
    NeedsLogin: '需要登录',
    NeedsMachineAuth: '等待管理员批准',
    Stopped: '已停止',
    NoState: '未初始化',
    InUseOtherUser: '被其它用户占用',
}
const stateText = (s?: string) => (s && STATE_TEXT[s]) || s || '-'

const selfIPv4 = computed(() => ipv4(status.value.Self?.TailscaleIPs || status.value.TailscaleIPs))
const selfIPv6 = computed(() => ipv6(status.value.Self?.TailscaleIPs || status.value.TailscaleIPs))
const magicDNSSuffix = computed(() => status.value.CurrentTailnet?.MagicDNSSuffix || status.value.MagicDNSSuffix || '')
// 在线优先, 再按主机名排序
const peers = computed(() => Object.values(status.value.Peer || {}).sort((a, b) =>
    Number(b.Online) - Number(a.Online) || (a.HostName || '').localeCompare(b.HostName || '')))
const request = (input: string, init?: RequestInit | undefined) => {
    const uri = `${BASEURL}${input}`
    return fetch(uri, init)
}
const getStatus = async () => {
    try {
        const resp = await request("/status", {
            method: "GET"
        })
        const res = await resp.json() as ResponseStatus
        if (res) {
            status.value = res
            if (res.Self) {
                userID.value = res.Self.UserID
            }
            if (res?.User) {
                if (userID.value) {
                    const userid = userID.value
                    for (const key in res.User) {
                        if (Object.prototype.hasOwnProperty.call(res.User, key)) {
                            const element = res.User[key];
                            if (element.ID === userid) {
                                user.value = element
                                break
                            }
                        }
                    }
                }
                if (!user.value?.ID) {
                    for (const key in res.User) {
                        if (Object.prototype.hasOwnProperty.call(res.User, key)) {
                            const element = res.User[key];
                            if (element) {
                                user.value = element
                                break
                            }
                        }
                    }
                }
            } else {
                user.value = {}
            }
        } else {
            status.value = {}
        }
    } catch (error) {
        // 拿不到数据则认为程序没启动
        console.log(error);
        status.value = {}
        user.value = {}
    }
}
const getConfig = async () => {
    try {
        const resp = await request("/config", {
            method: "GET"
        })
        const res = await resp.json() as ResponseConfig
        if (res) {
            config.value = res
        }
    } catch (error) {
        console.log(error);
    }
}
const getData = async () => {
    try {
        await Promise.all([
            getConfig(),
            getStatus(),
        ])
    } catch (error) {
    } finally {
        loading.value = false
    }
}
const getInterval = async () => {
    setInterval(() => {
        getStatus()
    }, 5000)
}
getInterval()
getData()
const onSubmit = async () => {
    try {
        const resp = await request("/config", {
            method: "POST",
            headers: {
                'Content-Type': 'application/json;charset=utf-8'
            },
            body: JSON.stringify(config.value),
        })
        if (resp) {

        }
    } catch (error) {
        console.log(error);
    } finally {
        location.reload()
    }

}
// ---- 核心升级 ----
const version = ref<ResponseVersion>({})
const checking = ref(false)
const upgrading = ref(false)
const upgradeNetErr = ref(false)
const upgradeStatus = ref<ResponseUpgradeStatus>({})
const UPGRADE_STATE_TEXT: Record<string, [string, string]> = {
    running: ['正在升级...', '#1e88e5'],
    success: ['升级成功', 'green'],
    uptodate: ['已是最新版本，无需升级', 'green'],
    failed: ['升级失败，现有版本未改动', 'red'],
    rollback: ['新版本未能重新连接，已自动回滚到旧版本', 'red'],
    interrupted: ['升级进程意外中断，请查看日志', 'red'],
}
const upgradeStateText = computed(() => UPGRADE_STATE_TEXT[upgradeStatus.value.state || '']?.[0] || '')
const upgradeStateColor = computed(() => UPGRADE_STATE_TEXT[upgradeStatus.value.state || '']?.[1] || 'inherit')

const getVersion = async (refresh = false) => {
    checking.value = true
    try {
        const resp = await request(`/version${refresh ? '?refresh=1' : ''}`, { method: "GET" })
        version.value = await resp.json() as ResponseVersion
    } catch (error) {
        console.log(error);
    } finally {
        checking.value = false
    }
}
// 轮询升级进度。重启 tailscaled 时若经 Tailscale 访问本页会短暂断连, 请求失败只提示并继续轮询
let staleCount = 0
const pollUpgrade = async () => {
    try {
        const resp = await request("/upgrade_status", { method: "GET" })
        const res = await resp.json() as ResponseUpgradeStatus
        upgradeNetErr.value = false
        upgradeStatus.value = res
        if (res.state === 'running') {
            // state 仍是 running 但进程已不在: 连续多次即视为中断(刚启动时进程可能还没写锁)
            staleCount = res.running ? 0 : staleCount + 1
            if (staleCount < 5) {
                setTimeout(pollUpgrade, 2000)
                return
            }
            upgradeStatus.value.state = 'interrupted'
        }
        upgrading.value = false
        getVersion(true)
        getStatus()
    } catch (error) {
        upgradeNetErr.value = true
        setTimeout(pollUpgrade, 3000)
    }
}
const onUpgrade = async () => {
    if (!confirm(`确定将 tailscale 核心从 ${version.value.current || '未安装'} 升级到 ${version.value.latest}？\n升级期间 Tailscale 会中断约 10~60 秒，若你正通过 Tailscale 访问本页面会暂时断开。`)) {
        return
    }
    upgrading.value = true
    staleCount = 0
    upgradeStatus.value = { state: 'running', log: '' }
    try {
        const resp = await request("/upgrade", { method: "POST" })
        const res = await resp.json() as { started?: boolean, error?: string }
        if (!res.started && res.error !== 'upgrade already running') {
            alert(`启动升级失败：${res.error || '未知错误'}`)
            upgrading.value = false
            return
        }
    } catch (error) {
        console.log(error);
    }
    setTimeout(pollUpgrade, 2000)
}
// 打开页面时: 若有升级正在进行(如刷新了页面), 接着显示进度
const resumeUpgrade = async () => {
    try {
        const resp = await request("/upgrade_status", { method: "GET" })
        const res = await resp.json() as ResponseUpgradeStatus
        if (res.running) {
            upgradeStatus.value = res
            upgrading.value = true
            pollUpgrade()
        }
    } catch (error) {
        console.log(error);
    }
}
getVersion()
resumeUpgrade()

const onLogout = async () => {
    if (!confirm("是否注销当前登录并且解绑当前设备？")) {
        return
    }
    try {
        const resp = await request("/logout", {
            method: "POST",
            headers: {
                'Content-Type': 'application/json;charset=utf-8'
            },
        })
        if (resp) {
        }
    } catch (error) {
        console.log(error);
    } finally {
        location.reload()
    }
}
</script>
<style scoped>
.ts-ip {
    display: inline-block;
    margin: 0 6px 2px 0;
    user-select: all;
}
.ts-break {
    word-break: break-all;
}
.ts-muted {
    color: #888;
}
.ts-table-wrap {
    overflow-x: auto;
}
.ts-log {
    max-height: 240px;
    overflow: auto;
    margin: 6px 0 0;
    padding: 8px;
    font-size: 12px;
    line-height: 1.5;
    white-space: pre-wrap;
    word-break: break-all;
    background: rgba(127, 127, 127, 0.08);
    border-radius: 4px;
}
</style>