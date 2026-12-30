#!/system/bin/sh
# vivonorestore WebUI 控制脚本 (v1.3)

MODDIR=${0%/*}
[ -f "$MODDIR/list.txt" ] || MODDIR=/data/adb/modules/vivonorestore
LIST=$MODDIR/list.txt
MAP=$MODDIR/apkmap.txt
BACKUP=$MODDIR/backups.tsv
OPLOG=$MODDIR/oplog.txt
LOG=/data/local/tmp/norestore.log
PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

is_installed() { pm list packages --user 0 2>/dev/null </dev/null | grep -qx "package:$1"; }

restore_one() {
  p="$1"
  if is_installed "$p"; then echo "ALREADY $p"; return 0; fi
  pm install-existing --user 0 "$p" >/dev/null 2>&1 </dev/null
  if is_installed "$p"; then echo "RESTORED_EXISTING $p"; return 0; fi
  path=$(grep "^$p=" "$MAP" 2>/dev/null | head -1 | cut -d= -f2-)
  if [ -z "$path" ]; then echo "NO_BACKUP $p"; return 1; fi
  if echo "$path" | grep -q '|'; then
    out=$(pm install-multiple -r $(echo "$path" | tr '|' ' ') 2>&1 </dev/null)
  else
    out=$(pm install -r "$path" 2>&1 </dev/null)
  fi
  if is_installed "$p"; then echo "RESTORED_APK $p $path"; return 0; fi
  echo "FAILED $p $out"
  return 1
}

case "$1" in
  list) cat "$LIST" ;;
  save) echo "$2" | base64 -d > "$LIST" && chmod 644 "$LIST" && echo OK ;;
  apply) sh "$MODDIR/apply.sh"; echo APPLY_DONE ;;
  log) tail -n 80 "$LOG" 2>/dev/null ;;
  oplog) tail -n 200 "$OPLOG" 2>/dev/null ;;
  restore) restore_one "$2" ;;
  restoreall)
    RL=$LIST
    if [ -n "$2" ]; then echo "$2" | base64 -d > /data/local/tmp/nr_restoreall.list; RL=/data/local/tmp/nr_restoreall.list; fi
    ok=0; fail=0
    while IFS= read -r line || [ -n "$line" ]; do
      p=$(echo "$line" | sed 's/#.*//' | tr -d ' \t\r')
      [ -z "$p" ] && continue
      case "$p" in *[!A-Za-z0-9._]*) continue ;; esac
      is_installed "$p" && continue
      if restore_one "$p"; then ok=$((ok+1)); else fail=$((fail+1)); fi
    done < "$RL"
    echo "RESTOREALL_DONE ok=$ok fail=$fail"
    ;;
  oplogadd) echo "$(date +%s)|$2|$3|$4" >> "$OPLOG" ;;
  status)
    echo "boot=$(getprop sys.boot_completed)"
    echo "now=$(date '+%m-%d %H:%M:%S')"
    echo "svc=$(ps -A -o PID,ARGS | grep 'vivonorestore/service.sh' | grep -v grep | head -1)"
    b=0; [ -f "$BACKUP" ] && b=$(wc -l < "$BACKUP" | tr -d ' ')
    echo "backups=$b"
    ;;
  *) echo "usage: ctl.sh list|save <b64>|apply|log|oplog|oplogadd <act> <pkg> <detail>|status|restore <pkg>|restoreall [b64list]" ;;
esac
