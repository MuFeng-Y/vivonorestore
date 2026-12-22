#!/system/bin/sh
# vivonorestore WebUI 控制脚本
MODDIR=${0%/*}
[ -f "$MODDIR/list.txt" ] || MODDIR=/data/adb/modules/vivonorestore
LIST=$MODDIR/list.txt
LOG=/data/local/tmp/norestore.log
PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

case "$1" in
  list) cat "$LIST" ;;
  save) echo "$2" | base64 -d > "$LIST" && chmod 644 "$LIST" && echo OK ;;
  apply) sh "$MODDIR/apply.sh"; echo APPLY_DONE ;;
  log) tail -n 80 "$LOG" 2>/dev/null ;;
  status)
    echo "boot=$(getprop sys.boot_completed)"
    echo "now=$(date '+%m-%d %H:%M:%S')"
    echo "svc=$(ps -A -o PID,ARGS | grep 'vivonorestore/service.sh' | grep -v grep | head -1)"
    ;;
  *) echo "usage: ctl.sh list|save <base64>|apply|log|status" ;;
esac
