# 更新日志

每次功能或目录改动都在最上面新增一节，标题格式为 `## 日期 标题`。
构建时 `scripts/build_release_notes.py` 会把本次新增的小节，连同自动对比出的
新增条目与模拟器版本变化，一起写进 Release 页面和 App 内的更新弹窗。

## 2026-12-30 新增 48 款模拟器与 7 个机种，支持更新日志

- 新机种：文曲星 NC 系列、中国学习机（小霸王 / 步步高）、丁果 A320、早期 Android 游戏、SPMP8000 掌机、万代 Playdia、Nikko digiBLAST
- 安卓重点新增：WatermelonU（Wii U）、Joey64（N64）、SeedlessDS（NDS）、Keisho（世嘉 Model 1/2/3）、Odin（世嘉 Hikaru）、Hollycast（DC）、NovaS（Switch 2）、OGPlay（安卓老游戏）、DroidDeck 与 Bannerlator（PC 游戏）、Visual Pinball X（弹珠台）
- 7 个官方仓库已消失的项目标为“已下架”，不再给出打不开的下载链接：Citron Neo、WinNative、PS3Native、Banana Native、Mandarine、PPSSPP-Xtreme、WhittyArcade
- 修正 xemu、Vita3K 停在旧版本的问题，改用当前的官方发布仓库
- 修正 ARMSX1、PocketHLE 把 iOS 版或公告误报为新版本的问题
- Eglantine 增加 Android 版；Zortos 分支更名为 Lichii；TeknoParrot 改从官网下载
- 每个新版本都提供更新日志：更新弹窗和 Release 页面会列出新增条目与版本变化，设置页可随时查看历史日志

## 2026-12-18 收录 Azahar RF

- 3DS 新增 Azahar RF，面向 Adreno 显卡的 Azahar 分支，内置 Turnip 驱动与 60 / 120 帧补丁

## 2026-11-18 区分 Lemon 与 Iron Lemon

- Switch 新增 Iron Lemon（预览版），并与同仓库的 Lemon 分开检查更新
- 更新 Lemon 1.5 的说明：速度 / 普通 / 画质三种模式取代 Lite 版

## 2026-11-09 新增 Xbox One、Playdate、Zeebo 等机种

- 新机种：Xbox One、Playdate、Zeebo、Windows Mobile / Pocket PC、Neo Geo CD
- 原有机种新增 VisualBoyAdvance-M、Hades、3Beans、NxEmu、Super ZSNES、DOSBox Pure 等
- 初代 Xbox 新增 xbased

## 2026-11-06 支持仅源码项目

- 没有发布版本、需自行编译的项目也能收录，详情页直接打开源码仓库
- Switch 2 新增 Eden-NS2

## 2026-11-05 扩充 Switch 2 模拟器

- 新增 Eden NX2、Eden SX2A、Banana Native 与 Eglantine Zortos 分支

## 2026-11-02 新增 Switch 2 等 5 个机种

- 新机种：Switch 2、早期 iOS、幻想主机、NUON、Power Macintosh
- 原有机种补充 27 款模拟器，包括 Lemon、hakuX、Geargrafx、Amiberry、Winlator Ludashi 等

## 2026-10-02 新增 PS4 / PS5 等 31 个项目

- PS4 新增 Shadlix、fpPS4、Kyty 等，PS5 新增 KytyPlus、AnyPS5 等
- 其他机种新增 Xenia Canary、Gopher64、BizHawk、Supermodel、86Box 等
- 工具新增 EmuDeck、RetroDECK、Pegasus、Daijishō、Obtainium
