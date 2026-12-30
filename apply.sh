#!/system/bin/sh
# vivonorestore: 读取名单并对仍处于 user 0 安装态的包执行 pm uninstall --user 0
# v1.3: 核心组件硬保护 + 卸载前记录 APK 路径备份 + 操作日志(oplog)
MODDIR=${0%/*}
[ -f "$MODDIR/list.txt" ] || MODDIR=/data/adb/modules/vivonorestore
LIST=$MODDIR/list.txt
MAP=$MODDIR/apkmap.txt
BACKUP=$MODDIR/backups.tsv
OPLOG=$MODDIR/oplog.txt
LOG=/data/local/tmp/norestore.log
PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

[ -f "$LIST" ] || exit 0

while IFS= read -r line || [ -n "$line" ]; do
  pkg=$(echo "$line" | sed 's/#.*//' | tr -d ' \t\r')
  [ -z "$pkg" ] && continue
  case "$pkg" in
    *[!A-Za-z0-9._]*) echo "$(date '+%m-%d %H:%M:%S') skip invalid name: $pkg" >> "$LOG"; continue ;;
  esac
  case "$pkg" in
    android|com.android.systemui|com.android.permissioncontroller|com.android.providers.settings|com.android.devicelockcontroller|com.android.phone|com.android.settings|com.android.webview)
      echo "$(date '+%m-%d %H:%M:%S') SKIP protected core app: $pkg" >> "$LOG"
      continue ;;
  esac
  if pm list packages --user 0 2>/dev/null </dev/null | grep -qx "package:$pkg"; then
    pth=$(pm path "$pkg" 2>/dev/null </dev/null | head -1 | sed 's/^package://' | tr -d '\r\n')
    [ -z "$pth" ] && pth=$(grep "^$pkg=" "$MAP" 2>/dev/null | head -1 | cut -d= -f2- | cut -d'|' -f1)
    if [ -n "$pth" ]; then
      grep -q "	$pkg	" "$BACKUP" 2>/dev/null || printf '%s\t%s\t%s\n' "$(date +%s)" "$pkg" "$pth" >> "$BACKUP"
    fi
    out=$(pm uninstall --user 0 "$pkg" 2>&1 </dev/null)
    echo "$(date '+%m-%d %H:%M:%S') uninstall $pkg -> $out" >> "$LOG"
    echo "$(date +%s)|auto-uninstall|$pkg|$out" >> "$OPLOG"
  fi
done < "$LIST"
