-- LuCI CBI model for luci-app-folder-backup
-- 界面: 服务 -> 文件夹备份
-- 字段: 启用 / 备份时间(时、分) / 要备份的文件夹 / 备份存放目录 / 保留天数
-- 下面: 立即备份按钮 + 备份列表 (带下载链接) + 上次备份状态

local sys = require("luci.sys")
local uci = require("luci.model.uci").cursor()
local http = require("luci.http")
local disp = require("luci.dispatcher")

m = Map("folder-backup", translate("Folder Backup"),
	translate("定时把指定文件夹打包成 tar.gz, 存到指定目录。要备份的文件夹、存放目录、备份时间都能改。"))

-- ---------- 备份设置 ----------
s = m:section(TypedSection, "backup", translate("备份设置"))
s.addremove = false
s.anonymous = true

enable = s:option(Flag, "enabled", translate("启用定时备份"))
enable.default = "0"
enable.rmempty = false

hour = s:option(ListValue, "hour", translate("备份时间 (时)"))
for i = 0, 23 do
	hour:value(i, string.format("%02d", i))
end
hour.default = "3"

minute = s:option(ListValue, "minute", translate("备份时间 (分)"))
minute:value("0", "00")
minute:value("15", "15")
minute:value("30", "30")
minute:value("45", "45")
minute.default = "0"

src = s:option(Value, "src", translate("要备份的文件夹"))
src.default = "/mnt/sda1/同步文件/Obsidian"
src.placeholder = "/mnt/sda1/同步文件/Obsidian"
src.datatype = "string"
src.rmempty = false

dst = s:option(Value, "dst", translate("备份文件存放目录"))
dst.default = "/mnt/sda1/PC/backup/Obsidian"
dst.placeholder = "/mnt/sda1/PC/backup/Obsidian"
dst.datatype = "string"
dst.rmempty = false
dst.description = translate("必须在要备份的文件夹外面, 且不要把这个目录再加进 Syncthing 共享, 否则备份会被同步。")

keep = s:option(Value, "keep_days", translate("保留天数"))
keep.default = "30"
keep.datatype = "uinteger"
keep.rmempty = false
keep.description = translate("超过这个天数的旧备份包自动删除。0 表示只保留当天? 不建议, 请填 7~365。")

-- 保存后同步 cron (写 /etc/crontabs/root)
function m.on_commit(self)
	sys.exec("/usr/bin/folder-backup-cron.sh >/dev/null 2>&1")
end

-- ---------- 立即备份 + 状态 ----------
s2 = m:section(SimpleSection, translate("立即备份"))

run_btn = s2:option(DummyValue, "_run", translate("立即备份一次"))
run_btn.rawhtml = true
run_btn.value = '<a class="btn cbi-button cbi-button-apply" href="' ..
	disp.build_url("admin", "services", "folder-backup", "run") .. '">' ..
	translate("立即备份") .. '</a> ' ..
	translate("点完等几秒再刷新页面, 下面列表里会出现新包。")

-- 上次备份状态 (读 /tmp/folder-backup.status, 备份脚本每次跑完会写)
status = s2:option(DummyValue, "_status", translate("上次备份"))
status.rawhtml = true
local st = sys.exec("cat /tmp/folder-backup.status 2>/dev/null")
if st == nil or st == "" then
	status.value = translate("还没有跑过备份。")
else
	-- 简单转义, 防止状态文件里的内容被当成 HTML
	st = st:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\n", "<br/>")
	status.value = st
end

-- ---------- 备份列表 (带下载导出) ----------
s3 = m:section(SimpleSection, translate("备份文件 (点文件名下载导出)"))

list = s3:option(DummyValue, "_list", translate("备份列表"))
list.rawhtml = true

local dst_dir = uci:get("folder-backup", "main", "dst") or "/mnt/sda1/PC/backup/Obsidian"
-- 只列 folder-*.tar.gz, 按时间倒序, 取最近 30 个
local out = sys.exec("ls -t " .. dst_dir .. "/folder-*.tar.gz 2>/dev/null | head -n 30")
if out == nil or out == "" then
	list.value = translate("暂无备份文件, 先点一次“立即备份”。")
else
	local html = '<table class="table"><tr><th>' .. translate("文件名") ..
		'</th><th>' .. translate("大小") .. '</th></tr>'
	for line in out:gmatch("[^\r\n]+") do
		local name = line:match("([^/]+)$") or line
		local size = sys.exec("ls -lh " .. line .. " 2>/dev/null | awk '{print $5}'") or ""
		size = size:gsub("%s+", "")
		-- 文件名只含安全字符才拼链接, 否则只显示名字不给链接
		if name:match("^folder%-[%w_%-%.]+%.tar%.gz$") then
			html = html .. '<tr><td><a href="' ..
				disp.build_url("admin", "services", "folder-backup", "download") ..
				'?file=' .. http.urlencode(name) .. '">' .. name .. '</a></td><td>' .. size .. '</td></tr>'
		else
			html = html .. '<tr><td>' .. name .. '</td><td>' .. size .. '</td></tr>'
		end
	end
	html = html .. '</table>'
	list.value = html
end

return m
