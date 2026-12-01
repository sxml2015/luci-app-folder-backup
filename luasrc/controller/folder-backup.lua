-- LuCI controller for luci-app-folder-backup
-- 菜单: 服务 -> 文件夹备份
-- 另外提供两个叶子接口:
--   /admin/services/folder-backup/download?file=folder-2026-12-01_0300.tar.gz  (导出/下载备份)
--   /admin/services/folder-backup/run  (立即备份一次, 然后跳回设置页)

module("luci.controller.folder-backup", package.seeall)

function index()
	entry({"admin", "services", "folder-backup"}, cbi("folder-backup"), _("Folder Backup"), 60)
	entry({"admin", "services", "folder-backup", "download"}, call("download"), nil, nil).leaf = true
	entry({"admin", "services", "folder-backup", "run"}, call("run"), nil, nil).leaf = true
end

-- 导出备份文件: 只允许下载 dst 目录下、名字符合 folder-*.tar.gz 的文件,
-- 防止用 ../ 穿目录去下别的文件
function download()
	local uci = require("luci.model.uci").cursor()
	local dst = uci:get("folder-backup", "main", "dst") or "/mnt/sda1/PC/backup/Obsidian"
	local file = luci.http.formvalue("file") or ""

	-- 名字白名单: 只能是 folder- + 数字/_/-/. + .tar.gz, 不能含 / 和 ..
	if not file:match("^folder%-[%w_%-%.]+%.tar%.gz$") then
		luci.http.status(400, "Bad file name")
		return
	end

	local path = dst .. "/" .. file
	local stat = require("nixio.fs").stat(path)
	if not stat or stat.type ~= "reg" then
		luci.http.status(404, "File not found")
		return
	end

	luci.http.header("Content-Disposition", 'attachment; filename="' .. file .. '"')
	luci.http.header("Content-Type", "application/gzip")
	luci.http.header("Content-Length", stat.size)
	local fp = io.open(path, "rb")
	if not fp then
		luci.http.status(404, "File not found")
		return
	end
	luci.ltn12.pump.all(luci.ltn12.source.file(fp), luci.http.write)
	fp:close()
end

-- 立即备份一次 (后台跑, 不阻塞页面), 然后跳回设置页
function run()
	luci.sys.exec("/usr/bin/folder-backup.sh >/tmp/folder-backup.log 2>&1 &")
	luci.http.redirect(luci.dispatcher.build_url("admin", "services", "folder-backup"))
end
