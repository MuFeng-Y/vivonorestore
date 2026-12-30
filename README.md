# vivo NoRestore（KernelSU 模块 vivonorestore v1.2）

> **AI 生成声明**：本模块的脚本、WebUI 页面与本 README 由 AI（DeepSeek Harness 的编程 Agent）生成；用户提出需求并在真机上执行了安装与验证。发布者不对使用本模块造成的任何后果负责，请自行评估风险并做好备份。

## 它解决什么
vivo 的 com.android.server.pm.VivoCoreAppsGuard.checkAndRestoreCoreApps（由 PackageManagerService 构造函数在每次开机扫描时无条件调用）会在 user 0 上把这些核心应用强制设回 installed=true：
  android, com.android.systemui, com.vivo.daemonService, com.android.providers.settings,
  com.android.location.fused, com.android.devicelockcontroller, com.android.wifi.resources,
  com.android.packageinstaller, com.android.permissioncontroller, com.android.sdksandbox,
  com.android.connectivity.resources
（另有 pm_block_core_apps_list 的 VGC 配置项；本机为空）
所以用 root 执行 pm uninstall --user 0 com.android.packageinstaller 后，重启会被装回。
非核心的系统应用（测过 com.vivo.compass）root 卸载后重启不会恢复。

## 安装
1. 在 Releases 页下载 `vivonorestore-v1.2.zip`。
2. 手机打开 FinaSU 管理器 → 模块 → 右下角 安装 → 选择该 zip → 重启。
3. 重启后：FinaSU 管理器 → 模块 → vivonorestore 卡片上的 WebUI 标签 → 卡片展开后点“打开”。

## 模块做什么
KernelSU service 运行 service.sh：
  1) 等 sys.boot_completed=1，再等 5 秒
  2) 执行 apply.sh：逐行读 list.txt（# 为注释），若该包对 user 0 仍是安装态，就 pm uninstall --user 0 <pkg>
  3) 之后每 30 秒巡检一次，被其它机制装回时再卸
日志: /data/local/tmp/norestore.log

## WebUI 配置页面（v1.1 新增）
入口：FinaSU 管理器 → 模块 → vivonorestore 卡片上的 WebUI 标签（卡片展开后也有“打开”按钮）。
页面内容：
  · 状态：守护进程 PID、开机完成、名单项数、时间
  · 卸载名单：每项显示 中文名/包名 + 已卸载/仍安装，按钮：
      立即卸载        pm uninstall --user 0 <pkg>
      恢复安装并移出   pm install-existing --user 0 <pkg> 并从名单删除
      移出名单        只从 list.txt 删除
  · 输入框 + “加入名单”：添加任意包名（自动写回 list.txt）
  · 搜索应用（v1.2 新增）：输入应用名或包名即可搜索。页面通过 FinaSU WebUI 桥
    window.ksu.listPackages('system'|'user') + window.ksu.getPackagesInfo(...) 取到
    appLabel，结果里直接点“加入名单”；桥不可用时回退为 pm list packages 的包名列表。
  · “立即执行” = sh ctl.sh apply；“刷新状态” = 重新读取
  · 被 vivo 强制恢复的核心应用：10 个核心包，可一键加入名单（⚠ 高危：systemui、permissioncontroller、
    providers.settings、devicelockcontroller，别动；其余也请谨慎）
页面通过 window.ksu.exec 桥调用 sh ctl.sh（list / save <base64> / apply / status）。

## 命令行用法
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh list"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh apply"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh status"
  su -c "sh /data/adb/modules/vivonorestore/ctl.sh log"
list.txt：每行一个包名，# 开头为注释。保存后立即 apply 或等下一次 30 秒巡检。
撤销：从 list.txt 删掉包名 → 重启，或 su -c "pm install-existing --user 0 <包名>"。
⚠ 不要往名单里放 com.android.systemui / com.android.providers.settings / com.android.permissioncontroller 等，会破坏系统。

## 实测
v1.0：2026-12-23 06:14:54 重启 → 模块在 06:15:36 记录 "uninstall com.android.packageinstaller -> Success"；
      之后 dumpsys package 显示 User 0 installed=false；2 分钟内没回来，system_server 稳定，logcat crash 0。
v1.1：WebUI 实测通过（刷新、加入 com.vivo.compass、立即执行→compass 被卸载、移出名单→名单剩 1 项）。
v1.2：新增“搜索应用”框（按应用名/包名过滤），实测见 Release 说明。
