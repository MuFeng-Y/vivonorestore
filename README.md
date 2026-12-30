# vivo NoRestore（KernelSU 模块 vivonorestore v1.3）

> **AI 生成声明**：本模块的脚本、WebUI 页面与本 README 由 AI（DeepSeek Harness 的编程 Agent）生成；用户提出需求并在真机上执行了安装与验证。发布者不对使用本模块造成的任何后果负责，请自行评估风险并做好备份。

## 它解决什么
vivo 的 com.android.server.pm.VivoCoreAppsGuard.checkAndRestoreCoreApps（由 PackageManagerService 构造函数在每次开机扫描时无条件调用）会在 user 0 上把这些核心应用强制设回 installed=true：
```
  android, com.android.systemui, com.vivo.daemonService, com.android.providers.settings,
  com.android.location.fused, com.android.devicelockcontroller, com.android.wifi.resources,
  com.android.packageinstaller, com.android.permissioncontroller, com.android.sdksandbox,
  com.android.connectivity.resources
```
（另有 pm_block_core_apps_list 的 VGC 配置项；本机为空）
所以用 root 执行 `pm uninstall --user 0 com.android.packageinstaller` 后，重启会被装回。
非核心的系统应用（测过 com.vivo.compass）root 卸载后重启不会恢复。

## 安装
1. 在 Releases 页下载 `vivonorestore-v1.3.zip`。
2. 手机打开 FinaSU 管理器 → 模块 → 右下角 安装 → 选择该 zip → 重启。
3. 重启后：FinaSU 管理器 → 模块 → vivonorestore 卡片上的 WebUI 标签 →（卡片展开后）点“打开”。

## 模块做什么
KernelSU service 运行 service.sh：
  1) 等 sys.boot_completed=1，再等 5 秒
  2) 执行 apply.sh：逐行读 list.txt（# 为注释），若该包对 user 0 仍是安装态，就 pm uninstall --user 0 <pkg>
     卸载前会把该包的 APK 路径记进 backups.tsv，并把结果写进 oplog.txt
  3) 之后每 30 秒巡检一次，被其它机制装回时再卸
  4) 硬保护名单（android / systemui / permissioncontroller / providers.settings / devicelockcontroller / phone / settings / webview）永不被 apply.sh 卸载
日志: /data/local/tmp/norestore.log；操作日志: /data/adb/modules/vivonorestore/oplog.txt

## v1.3 新增：安全机制
- **核心应用硬保护**：8 个高危核心包不能加入卸载名单（apply.sh 也会跳过）。WebUI 里这类包显示“已保护 · 禁止卸载”，没有加入按钮。
- **确认弹窗**：加入名单、移出名单、立即卸载、立即执行、恢复安装、一键恢复全部、回滚上一步，全部会先弹确认框。
- **误删变灰**：名单里已卸载的项变灰，并提示“已保留 APK 路径备份，可点「恢复安装」还原”。
- **卸载备份**：每次卸载前把 `epoch<TAB>包名<TAB>APK 路径` 记进 backups.tsv（另有 407 个系统包路径表 apkmap.txt 兜底）。
- **单个恢复安装**：确认后用 `pm install-existing --user 0` 尝试；不行就用保留的 APK 路径 `pm install -r`，成功后自动移出名单。
- **一键恢复全部已卸载**：确认后逐个恢复名单里已卸载的应用，并清空名单（防止 30 秒巡检再次卸载）。
- **回滚上一步**：撤销最近一次 加入/移出/卸载/立即执行/恢复/一键恢复（保存在页面 localStorage，只保留一步）。
- **操作日志**：oplog.txt 记录 时间|动作|包名|结果（add、remove、manual-uninstall、auto-uninstall、restore、restoreall、undo…），页面下方实时显示。

## WebUI 配置页面
入口：FinaSU 管理器 → 模块 → vivonorestore 卡片上的 WebUI 标签（卡片展开后也有“打开”按钮）。
页面内容：
  · 状态：守护进程 PID、开机完成、名单项数、备份条数、时间
  · 卸载名单：每项显示 中文名/包名 + 已卸载/仍安装；按钮：立即卸载 / 恢复安装 / 移出名单（全部带确认）
  · 输入框 + “加入名单”（确认后写入 list.txt）
  · “立即执行” = sh ctl.sh apply；“刷新状态” = 重新读取
  · “一键恢复全部已卸载”、“回滚上一步”
  · 搜索应用（v1.2）：输入应用名或包名搜索（343 个应用，中文名来自 FinaSU WebUI 桥 window.ksu.listPackages / getPackagesInfo，另用 pm list packages 补全），结果直接“加入名单”；核心包显示“系统核心 · 禁止卸载”
  · 被 vivo 强制恢复的核心应用：10 个核心包，可一键加入名单（⚠ 高危：systemui、permissioncontroller、providers.settings、devicelockcontroller 已硬保护，不可加入）
  · 日志 / 操作日志
页面通过 window.ksu.exec 桥调用 sh ctl.sh（list / save <base64> / apply / status / oplog / oplogadd / restore / restoreall）。

## 命令行用法
```sh
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh list"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh apply"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh status"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh log"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh oplog"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh restore <包名>"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh restoreall [base64名单]"
```
list.txt：每行一个包名，# 开头为注释。保存后立即 apply 或等下一次 30 秒巡检。
⚠ 不要往名单里放 com.android.systemui / com.android.providers.settings / com.android.permissioncontroller 等，会破坏系统。

## 文件说明
- `module.prop`：模块信息（v1.3 / versionCode 4）
- `service.sh`：开机等待 + apply + 30 秒巡检循环
- `apply.sh`：按名单卸载（硬保护、备份、操作日志）
- `ctl.sh`：WebUI 与命令行控制脚本（list/save/apply/status/log/oplog/oplogadd/restore/restoreall）
- `apkmap.txt`：407 个系统包 → 系统分区 APK 路径（恢复时兜底）
- `backups.tsv`：本机实测生成的卸载备份（epoch、包名、APK 路径）
- `list.txt`：卸载名单（默认只含 com.android.packageinstaller 示例）
- `webroot/index.html`：WebUI 配置页
- `README.md`、`LICENSE`

## 实测（v1.3，2026-12-30）
- 加入名单弹确认 → 确认后 list.txt 85 行、oplog 出现 `add|com.vivo.compass`；点“回滚上一步”并确认 → 列表 84 行、oplog 出现 `undo`。
- 搜索 systemui → `系统界面 com.android.systemui` 显示“系统核心 · 禁止卸载”（无加入按钮）。
- 点 com.vivo.game 的“恢复安装”并确认 → oplog `restore|com.vivo.game|RESTORED_APK com.vivo.game /system/custom/app/vivogame/vivogame.apk`，包恢复安装、名单 84→83。
- 临时把名单改成 1 项 → 点“一键恢复全部已卸载”并确认 → `RESTOREALL_DONE ok=1 fail=0`，名单清空、应用恢复；点“回滚上一步”并确认 → 名单回到 1 项，30 秒后巡检再次卸载成功。
- 确认弹窗出现过宽（430px 在 1080p/DPR 下超屏），已改为 max-width:92vw，复测完整显示。
- 每次重启：守护进程运行、开机 5 秒后首次 apply、每 30 秒巡检（v1.1 起验证）。
