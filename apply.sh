#!/system/bin/sh
# vivonorestore: 读取名单并对仍处于 user 0 安装态的包执行 pm uninstall --user 0
MODDIR=${0%/*}
[ -f "$MODDIR/list.txt" ] || MODDIR=/data/adb/modules/vivonorestore
LIST=$MODDIR/list.txt
LOG=/data/local/tmp/norestore.log
PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

[ -f "$LIST" ] || exit 0

while IFS= read -r line || [ -n "$line" ]; do
  pkg=$(echo "$line" | sed 's/#.*//' | tr -d ' \t\r')
  [ -z "$pkg" ] && continue
  case "$pkg" in
    *[!A-Za-z0-9._]*) echo "$(date '+%m-%d %H:%M:%S') skip invalid name: $pkg" >> "$LOG"; continue ;;
  esac
  if pm list packages --user 0 2>/dev/null </dev/null | grep -qx "package:$pkg"; then
    out=$(pm uninstall --user 0 "$pkg" 2>&1 </dev/null)
    echo "$(date '+%m-%d %H:%M:%S') uninstall $pkg -> $out" >> "$LOG"
  fi
done < "$LIST"
