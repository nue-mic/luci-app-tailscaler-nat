local http = require "luci.http"
module("luci.controller.tailscaler", package.seeall)

function index()
	if not nixio.fs.access("/etc/config/tailscaler") then
        return
    end
	entry({"admin", "services", "tailscaler"},				call("tailscale_template"), _("Tailscale Net"), 21).dependent = true
	entry({"admin", "services", "tailscaler", "config"}, 	call("tailscale_config"))
	entry({"admin", "services", "tailscaler", "status"}, 	call("tailscale_status"))
	entry({"admin", "services", "tailscaler", "logout"}, 	call("tailscale_logout"))
	entry({"admin", "services", "tailscaler", "version"}, 	call("tailscale_version"))
	entry({"admin", "services", "tailscaler", "upgrade"}, 	call("tailscale_upgrade"))
	entry({"admin", "services", "tailscaler", "upgrade_status"}, call("tailscale_upgrade_status"))
end

function tailscale_template()
    luci.template.render("tailscaler/main")
end


function getTailscaleConfig()
    local uci  				= 	require "luci.model.uci".cursor()
    local enabled   		= 	uci:get_first("tailscaler", "settings", "enabled")
    local acceptRoutes  	= 	uci:get_first("tailscaler", "settings", "acceptRoutes")
    local hostname   		= 	uci:get_first("tailscaler", "settings", "hostname")
    local advertiseRoutes   = 	uci:get_first("tailscaler", "settings", "advertiseRoutes")
    local loginServer  		= 	uci:get_first("tailscaler", "settings", "loginServer")
    local authkey   		= 	uci:get_first("tailscaler", "settings", "authkey")
    local masq   			= 	uci:get_first("tailscaler", "settings", "masq")
    local autoUpgrade  		= 	uci:get_first("tailscaler", "settings", "autoUpgrade")
    local autoUpgradeHour 	= 	tonumber(uci:get_first("tailscaler", "settings", "autoUpgradeHour") or "")
    if not autoUpgradeHour or autoUpgradeHour < 0 or autoUpgradeHour > 23 then
        autoUpgradeHour = 4
    end
    local result 			= 	{
        enabled    			= 	(enabled == "1"),
		acceptRoutes 		= 	(acceptRoutes == "1"),
		masq 				= 	(masq == "1"),
		advertiseRoutes		=	advertiseRoutes,
		hostname			=	hostname,
		loginServer			=	loginServer,
		authkey				=	authkey,
		autoUpgrade			=	(autoUpgrade == "1"),
		autoUpgradeHour		=	math.floor(autoUpgradeHour),
    }
    return result
end

function submitTailscaleConfig(req)
	local uci = require "luci.model.uci".cursor()
	-- enabled
	if req.enabled ~= nil then
		uci:set("tailscaler","@settings[0]","enabled",req.enabled)
	end
	-- login server url
	if req.loginServer ~= nil then
		uci:set("tailscaler","@settings[0]","loginServer",req.loginServer)
	end
	-- authkey
	if req.authkey ~= nil then
		uci:set("tailscaler","@settings[0]","authkey",req.authkey)
	end
	-- hostname
	if req.hostname ~= nil then
		uci:set("tailscaler","@settings[0]","hostname",req.hostname)
	end
	-- acceptRoutes
	if req.acceptRoutes ~= nil then
		uci:set("tailscaler","@settings[0]","acceptRoutes",req.acceptRoutes)
	end
	-- advertiseRoutes
	if req.advertiseRoutes ~= nil then
		uci:set("tailscaler","@settings[0]","advertiseRoutes",req.advertiseRoutes)
	end
	-- masq (作为 NAT 网关), 显式存成 "1"/"0" 便于 shell config_get_bool 解析
	if req.masq ~= nil then
		uci:set("tailscaler","@settings[0]","masq", req.masq and "1" or "0")
	end
	-- 定时自动升级核心
	if req.autoUpgrade ~= nil then
		uci:set("tailscaler","@settings[0]","autoUpgrade", req.autoUpgrade and "1" or "0")
	end
	local hour = tonumber(req.autoUpgradeHour)
	if hour and hour >= 0 and hour <= 23 then
		uci:set("tailscaler","@settings[0]","autoUpgradeHour", tostring(math.floor(hour)))
	end
	uci:commit("tailscaler")
end

function tailscale_config()
	local http = require "luci.http"
	http.prepare_content("application/json")
	local method = http.getenv("REQUEST_METHOD")
	if method == "post" or method == "POST" then
		local content = http.content()
		local jsonc = require "luci.jsonc"
		local json_parse = jsonc.parse
		local req = json_parse(content)
		if req == nil or next(req) == nil then
			luci.http.write_json({
				error =  "invalid request"
			})
			return 
		end
		submitTailscaleConfig(req)
		if req.enabled == true then
			luci.util.exec("/etc/init.d/tailscaler start")
		else
			luci.util.exec("/etc/init.d/tailscaler stop")
		end
	end
	local response = getTailscaleConfig()
    luci.http.write_json(response)
end

function tailscale_status()
	local sys  = require "luci.sys"
	local http = require "luci.http" 
    -- http.prepare_content("text/plain;charset=utf-8")
	http.prepare_content("application/json")
	local text = sys.exec("tailscale status --json")
    http.write(text)
end

function tailscale_logout()
	local sys  = require "luci.sys"
	local http = require "luci.http" 
	http.prepare_content("application/json")
	local text = sys.exec("tailscale logout")
    http.write(text)
end

-- 当前/最新核心版本。?refresh=1 跳过 10 分钟缓存
function tailscale_version()
	local sys  = require "luci.sys"
	local http = require "luci.http"
	http.prepare_content("application/json")
	local opt = (http.formvalue("refresh") == "1") and " --no-cache" or ""
	local text = sys.exec("/usr/sbin/tailscale-fetch --check" .. opt .. " 2>/dev/null")
	if text == nil or text == "" then
		text = '{"current":"","latest":"","arch":"","upgradable":false}'
	end
	http.write(text)
end

local UPGRADE_LOCK  = "/var/lock/tailscaler-upgrade.lock"
local UPGRADE_LOG   = "/tmp/tailscaler-upgrade.log"
local UPGRADE_STATE = "/tmp/tailscaler-upgrade.state"

local function upgrade_running()
	local fs  = require "nixio.fs"
	local pid = tonumber((fs.readfile(UPGRADE_LOCK .. "/pid") or ""):match("%d+") or "")
	return pid ~= nil and fs.access("/proc/" .. pid)
end

-- 后台启动升级, 立即返回(升级要下载几十 MB + 重启, 不能阻塞 HTTP 请求)
function tailscale_upgrade()
	local http = require "luci.http"
	http.prepare_content("application/json")
	local method = http.getenv("REQUEST_METHOD")
	if method ~= "POST" and method ~= "post" then
		http.write_json({ started = false, error = "POST required" })
		return
	end
	if upgrade_running() then
		http.write_json({ started = false, error = "upgrade already running" })
		return
	end
	-- 先置 running, 避免前端首轮轮询读到上一次的结果
	local fs = require "nixio.fs"
	fs.writefile(UPGRADE_STATE, "running")
	fs.writefile(UPGRADE_LOG, "")
	-- 双层 fork 脱离 CGI 进程, 请求结束后升级继续跑
	luci.sys.call("( /usr/sbin/tailscale-upgrade >/dev/null 2>&1 & ) >/dev/null 2>&1")
	http.write_json({ started = true })
end

-- 升级进度: state = idle | running | success | uptodate | failed | rollback
function tailscale_upgrade_status()
	local fs   = require "nixio.fs"
	local http = require "luci.http"
	http.prepare_content("application/json")
	local state = (fs.readfile(UPGRADE_STATE) or ""):match("%a+") or "idle"
	http.write_json({
		state   = state,
		running = upgrade_running() or false,
		log     = fs.readfile(UPGRADE_LOG) or "",
	})
end
