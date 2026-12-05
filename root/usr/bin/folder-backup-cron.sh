#!/bin/sh
# folder-backup-cron.sh - 按 UCI 配置同步 /etc/crontabs/root 里的定时任务
# 由 /etc/init.d/folder-backup 在 start/reload 时调用,
# LuCI 保存配置后也会调用 (见 luasrc/model/cbi/folder-backup.lua 的 on_commit)
# 逻辑: 先删掉所有旧的 folder-backup.sh 行, 再按 enabled/hour/minute 决定加不加

CRON_FILE="/etc/crontabs/root"
JOB="/usr/bin/folder-backup.sh"

ENABLED=$(uci -q get folder-backup.main.enabled)
HOUR=$(uci -q get folder-backup.main.hour)
MINUTE=$(uci -q get folder-backup.main.minute)
[ -z "$HOUR" ] && HOUR="3"
[ -z "$MINUTE" ] && MINUTE="0"

mkdir -p /etc/crontabs
touch "$CRON_FILE"

# 去掉旧的本插件行 (保留别的定时任务)
grep -v "folder-backup.sh" "$CRON_FILE" > "$CRON_FILE.tmp" 2>/dev/null
mv "$CRON_FILE.tmp" "$CRON_FILE"

if [ "$ENABLED" = "1" ]; then
	echo "$MINUTE $HOUR * * * $JOB" >> "$CRON_FILE"
fi

/etc/init.d/cron restart >/dev/null 2>&1
exit 0
