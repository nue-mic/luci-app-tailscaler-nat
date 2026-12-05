declare interface ResponseRunning {
    running?: boolean
}
declare interface ResponseConfig {
    enabled?: boolean
    acceptRoutes?: boolean
    masq?: boolean
    hostname?: string
    advertiseRoutes?: string
    loginServer?: string
    authkey?: string
    // 定时自动升级核心(默认关闭)
    autoUpgrade?: boolean
    autoUpgradeHour?: number
}

// tailscale-fetch --check
declare interface ResponseVersion {
    current?: string
    latest?: string
    arch?: string
    upgradable?: boolean
}

// 核心升级进度
declare interface ResponseUpgradeStatus {
    state?: 'idle' | 'running' | 'success' | 'uptodate' | 'failed' | 'rollback' | string
    running?: boolean
    log?: string
}

// tailscale status --json
declare interface ResponseStatus {
    Version?: string
    TUN?: boolean
    // 服务状态
    BackendState?: string
    HaveNodeKey?: boolean
    // 是否有绑定链接
    AuthURL?: string
    TailscaleIPs?: string[]
    Health?: string[]
    MagicDNSSuffix?: string
    CertDomains?: string[]
    CurrentTailnet?: {
        Name?: string
        MagicDNSSuffix?: string
        MagicDNSEnabled?: boolean
    }
    // 当前节点
    Self?: ResponseStatusSelf
    // 其它节点
    Peer?: {
        [key: string]: ResponseStatusSelf
    } | null
    // 已绑定用户
    User?: {
        [key: string]: ResponseStatusUser
    }
}
declare interface ResponseStatusUser {
    ID?: number
    LoginName?: string
    DisplayName?: string
    ProfilePicURL?: string
    Roles?: any[]
}
declare interface ResponseStatusSelf {
    ID: string
    PublicKey: string
    HostName: string
    DNSName: string
    OS: string
    UserID: number
    TailscaleIPs: string[]
    AllowedIPs?: string[]
    PrimaryRoutes?: string[]
    Tags?: string[]
    Addrs: string[] | null
    CurAddr: string
    Relay: string
    RxBytes: number
    TxBytes: number
    Created: string
    LastWrite: string
    LastSeen: string
    LastHandshake: string
    KeyExpiry?: string
    Expired?: boolean
    Online: boolean
    KeepAlive: boolean
    ExitNode: boolean
    ExitNodeOption: boolean
    Active: boolean
    PeerAPIURL: any
    InNetworkMap: boolean
    InMagicSock: boolean
    InEngine: boolean
}
