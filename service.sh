#!/system/bin/sh
# vivo NoRestore (KernelSU) — 开机等待 VivoCoreAppsGuard 恢复后，按名单再次卸载；之后每 30 秒巡检
MODDIR=${0%/*}
[ -f "$MODDIR/list.txt" ] || MODDIR=/data/adb/modules/vivonorestore
LOG=/data/local/tmp/norestore.log
PATH=/system/bin:/system/xbin:/vendor/bin:$PATH

echo "=== norestore service start $(date)" >> "$LOG"

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 300 ]; do sleep 2; i=$((i+1)); done
sleep 5
sh "$MODDIR/apply.sh"
echo "$(date '+%m-%d %H:%M:%S') initial apply done" >> "$LOG"

while true; do
  sleep 30
  sh "$MODDIR/apply.sh"
done
