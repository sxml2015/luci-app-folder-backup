#!/bin/sh
# folder-backup.sh - 把指定文件夹打成带日期的 tar.gz, 超期自动清理
# 由 LuCI 定时任务调用, 也可手动跑: /usr/bin/folder-backup.sh
# 配置来自 /etc/config/folder-backup (uci), 不用改这个脚本
# 日志: /tmp/folder-backup.log ; 状态: /tmp/folder-backup.status

LOG="/tmp/folder-backup.log"
STATUS="/tmp/folder-backup.status"

log() {
	echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"
}

# 读 UCI, 读不到就用默认值
SRC=$(uci -q get folder-backup.main.src)
DST=$(uci -q get folder-backup.main.dst)
KEEP=$(uci -q get folder-backup.main.keep_days)
[ -z "$SRC" ] && SRC="/mnt/sda1/同步文件/Obsidian"
[ -z "$DST" ] && DST="/mnt/sda1/PC/backup/Obsidian"
[ -z "$KEEP" ] && KEEP="30"

# KEEP 必须是数字, 不是就回落到 30
case "$KEEP" in
	''|*[!0-9]*) KEEP="30" ;;
esac

if [ ! -d "$SRC" ]; then
	log "ERROR: source folder not found: $SRC"
	echo "last_run=$(date '+%Y-%m-%d %H:%M:%S') last_result=FAIL: source not found: $SRC" > "$STATUS"
	exit 1
fi

mkdir -p "$DST" || {
	log "ERROR: cannot create dest folder: $DST"
	echo "last_run=$(date '+%Y-%m-%d %H:%M:%S') last_result=FAIL: cannot create dest: $DST" > "$STATUS"
	exit 1
}

DATE=$(date +%F_%H%M)
FILE="$DST/folder-$DATE.tar.gz"

# 打包: 排除 Syncthing 的本地版本回收站 .stversions (不同步, 不用再备一份)
# -C 到父目录, 只打包文件夹本身, 解压后就是一个与源文件夹同名的目录
tar -czf "$FILE" --exclude='.stversions' -C "$(dirname "$SRC")" "$(basename "$SRC")"
RC=$?

if [ $RC -ne 0 ] || [ ! -f "$FILE" ]; then
	log "ERROR: tar failed (rc=$RC): $SRC -> $FILE"
	echo "last_run=$(date '+%Y-%m-%d %H:%M:%S') last_result=FAIL: tar rc=$RC" > "$STATUS"
	rm -f "$FILE"
	exit 1
fi

# 清理超期旧包 (只删 folder-*.tar.gz, 不动别的)
find "$DST" -maxdepth 1 -name 'folder-*.tar.gz' -mtime +"$KEEP" -delete

SIZE=$(ls -lh "$FILE" | awk '{print $5}')
log "OK: $SRC -> $FILE ($SIZE), keep ${KEEP}d"
echo "last_run=$(date '+%Y-%m-%d %H:%M:%S') last_result=OK: $FILE ($SIZE)" > "$STATUS"
echo "last_file=$FILE" >> "$STATUS"
exit 0
