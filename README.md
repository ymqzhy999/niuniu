# 牛牛伴生版 · Android 独立工程

牛牛的 Android 伴生版：打开 App 就能看到 3D 牛牛，保留聊天、日记、表情包、音乐、图片收藏、小卖部、签到、成就和陪伴互动。它与 PC 桌宠工程分开存放；PC 端继续负责 Windows 桌面控制，手机端不包含 Windows-MCP、Pond、Python 桥、Win32 键鼠/窗口控制和透明置顶桌宠窗口。

- 工程根目录：`F:\牛牛手机版`
- Godot：4.7.2 stable
- 包名：`com.niuniu.companion`
- 当前构建：`build/niuniu.apk`（v4.2.1「音乐页体验重做版」）
- 交付副本：`build/牛牛伴生版_v4.2.1.apk`
- 版本：versionCode 14 / versionName 4.2.1
- APK：117,035,726 bytes，SHA256 `846B158CA28389B0C2C916286D59229B2B386564E19C49058240C14CD87E6026`
- 数据保留：`package/retain_data_on_uninstall=true`，更新同包名 + 同签名会保留 `user://data/`；卸载时 Android 10+ 会提供“保留应用数据”选项
- 设计分辨率：540×960，竖屏，`canvas_items` + `expand`
- 渲染：GL Compatibility，保证模拟器和中低端手机能跑

> ⚠️ 构建说明：按用户要求，`assets/default_keys.cfg` 已打进 APK，用于首次启动自动填 Key；这意味着 APK 里能提取到 Key。**仅限自用，不要公开发布或发给别人**。若要公开分发，先清空 seed 文件并改成让用户自己填 Key。
>
> GitHub 公开仓库版：源码不提交 `assets/default_keys.cfg`（已加入 `.gitignore`），克隆后请复制 `assets/default_keys.example.cfg` 为 `assets/default_keys.cfg` 并填入自己的 Key。本地已生成 `build/niuniu-v4.2.1-nokey.apk` 并清空 `api_key` / `agnes_key`，117,035,726 bytes，SHA256 `29EE980394D7682113503A6AEA35D16777347765D3939ACE95E07696F56DBDC1`；安装后需在设置里填 Key。本地自用完整版是上面的 117,035,726 bytes / `846B...`。

---

## 0. 代码规模（每次改完更新）

> 统计时间：2026-12-08。口径：项目内 `.gd` 源码，不含 `.godot/`、`.tscn`、`project.godot`、README、素材和构建产物；有效代码扣除空行与纯注释行。

| 范围 | 文件数 | 物理行 | 有效代码 |
|---|---:|---:|---:|
| 全部 GDScript | 62 | 25,951 | 22,751 |
| 手机模块 `scripts/mobile/` | 13 | 11,013 | 9,694 |
| 其中主 UI `mobile_ui.gd` | 1 | 7,767 | 6,978 |
| 图片收藏/表情 `gallery.gd` | 1 | 592 | 509 |
| 专业折纸组件 `paper_kit.gd` | 1 | 300 | 264 |
| 主题配置 `paper_theme.gd` | 1 | 29 | 25 |

说明：3D 模型、动画、聊天/日记/表情/音乐/设置大部分从 PC 工程复制复用；本轮在复用之上重写了手机页面层，并新增亲密值、商店、主动找、牛牛日记、图片收藏、表情模板等移动模块。

---

## 1. 运行与桌面预览

```powershell
& "C:\Users\ymq\Desktop\Godot_v4.7.2-stable_win64.exe" --path "F:\牛牛手机版"
```

手机页面自测：

```powershell
& "C:\Users\ymq\Desktop\Godot_v4.7.2-stable_win64.exe" --path "F:\牛牛手机版" `
  -- --mobile-open=chat --mobile-shot=F:/桌宠开发记录/mobile_chat3.png
```

`--mobile-open` 支持：

- `home` / `chat` / `records` / `profile`
- `music` / `companion`
- 兼容别名：`diary` → 记录日记页、`stickers` → 记录表情页、`settings` → 我的页

`--mobile-shot` 会在桌面渲染约 2.6 秒后保存引擎视口截图并退出；Android 上不会执行这个桌面截图分支。

---

## 2. Android 构建环境

当前机器已准备：

- Android SDK：`F:\AndroidBuild\sdk`
- JDK 17：`F:\AndroidBuild\jdk\jdk-17.0.21.1+2`
- 构建工具：`build-tools/35.0.0`
- 平台：`platforms/android-35`
- Godot Android 发布模板：`F:\AndroidBuild\downloads\android_release_template.apk`
- 发布签名：`F:\AndroidBuild\niuniu-release.keystore`（别名 `niuniu`）

构建命令：

```powershell
$env:JAVA_HOME='F:\AndroidBuild\jdk\jdk-17.0.21.1+2'
$env:ANDROID_HOME='F:\AndroidBuild\sdk'
$env:ANDROID_SDK_ROOT='F:\AndroidBuild\sdk'
& "C:\Users\ymq\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path "F:\牛牛手机版" `
  --export-release "Android" "F:/牛牛手机版/build/niuniu.apk"
```

`export_presets.cfg` 已包含包名、版本、签名、网络权限、通知权限和纸艺启动图标；启动图标与 splash 使用 `assets/paper/` 下的纸艺牛牛。

当前 APK：

- `build/niuniu.apk` / `build/牛牛伴生版_v4.2.1.apk`
- 117,035,726 bytes
- SHA256：`846B158CA28389B0C2C916286D59229B2B386564E19C49058240C14CD87E6026`
- versionCode 14 / versionName 4.2.1；含 arm64-v8a / armeabi-v7a / x86_64
- 无 Key 包：`build/niuniu-v4.2.1-nokey.apk`，117,035,726 bytes，SHA256 `29EE980394D7682113503A6AEA35D16777347765D3939ACE95E07696F56DBDC1`
- 本轮继续把 `build/` 放在 `.gdignore`，构建不把截图素材打进 APK。

---

## 3. MuMu 模拟器联调

MuMu 安装目录：`F:\Program Files\Netease\MuMu\nx_main`

```powershell
& "F:\Program Files\Netease\MuMu\nx_main\mumu-cli.exe" control --vmindex 0 launch
& "F:\AndroidBuild\sdk\platform-tools\adb.exe" connect 127.0.0.1:16384
& "F:\AndroidBuild\sdk\platform-tools\adb.exe" -s 127.0.0.1:16384 install -r "F:\牛牛手机版\build\niuniu.apk"
```

MuMu 实例 0：Android 12，型号 `V2324HA`，1080×1920，density 280。

v4.2.1 音乐页体验重做版已实测（MuMu Android 12，1080×1920；20:9 只验布局）：

- 播放器从 300 逻辑像素压到 136：`+50`～`+186` 横向卡，左 100 唱片，右标题/副标题/进度/时间/控制；搜索卡 `+190`～`+292`，结果卡从 `+312` 到底，结果区扩大近一倍。
- 结果列表改为 MusicFree 式固定 18 行池 + 上下占位 + 滚动窗口复用；每次搜索不再清空重建整表，每行只 9 个节点。实测结果页 nodes=360、draw_calls=158～160，切页 music 125.36 ms、冷启动 175 ms。
- 行高 70、标题 14、元信息 11；整行不再是播放按钮，封面不响应点击，只有右侧圆形播放键触发播放。列表中间上滑/下滑后播放器仍停在原曲，无误触。
- 同一歌名多版本不再一起高亮：`music.cur_rid` 对行 rid，播放“花海”后仅该行变米色/暂停图标，其他同名行保持普通。
- 搜索改为“酷我可播 + QQ 官方元数据判定原唱”，正常搜索不再混入 B 站视频。搜“Annie”首行 `Annie's Wonderland（安妮的仙境）/ Bandari / 原唱`；搜“周杰伦”首行 `搁浅 / 周杰伦 / 原唱`，15/15 全为周杰伦原唱录音室条目；搜“稻香”首行 `稻香 / 周杰伦 / 3:07 / 原唱`，其后同名换歌手的条目统一标“翻唱”。
- 官方命中只认第一个同名结果；同名换歌手自动降为“翻唱”；`demo/女生版/男声版/阿卡贝拉/堵桥` 归杂项；小于 30 秒的片段不进入结果。
- 18 行池滚到 34 条最底部无空白；结果上限 100，页脚“展开更多”默认隐藏，避免之前点页脚误暂停。
- 中文输入“稻香”可正常搜索；旧文本残留问题仍需在真机输入法下再看一次。
- 20:9（1080×2400）音乐页截图 `music_v421_20x9.png`：播放器、搜索卡、结果卡、底栏无重叠；空态结果区偏空但不遮挡。
- 截图目录：`F:\桌宠开发记录\v420_review\`，关键图 `music_v421_final_jay3.png`、`music_v421_daoxiang4.png`、`music_v421_all_bottom.png`、`music_v421_20x9.png`。

v4.2.0 布局与性能优化版已实测：

- 底栏固定「牛牛 / 记录 / 音乐 / 我的」四 Tab；聊天是二级页但保留底栏，输入框聚焦或键盘弹出时底栏隐藏、消息区延伸，失焦/关闭后恢复。
- 首页只有牛牛币一个右上入口，点按直接进签到；设置入口只在「我的」右上齿轮，首页左上不再放第二个齿轮。首页迷你播放器只做播放/暂停，不再兼作音乐页入口。
- 我的页：档案卡、6 个状态、四轴 2×2 五格纸尺、照顾卡、四个票券入口、详细属性入口；1080×1920 下可滚动但不超过 2 屏，1080×2400 一屏放下。整张状态卡可点，详细抽屉 10 项（身体 4 + 心情 3 + 关系 3）同屏完整显示。
- 设置：单纵向滚动 6 组（AI / 音乐与声音 / 外观与字号 / 提醒与权限 / 隐私与本地数据 / 关于与模型日志）；右侧空白纸面也能拖动，无嵌套滚动。模型日志走弹窗，不单独占一组。
- 记录页三栏：日记 / 表情包 / 牛牛日记；日记本有封面、信纸、日期与心情印章、手写签名、页码、随机旋转和阅读对折动效；表情包是 5 列小图网格。
- 成长报告独立页：雷达图、7 天好感/心情双折线、6 类投喂横条、3 段总结、特质 chips、事件时间线、导出图片。Android 实测导出 `成长报告_3899.png` 成功（61,732 bytes）。
- 音乐（v4.2.0 口径，v4.2.1 已推翻）：当时为 B 站元数据优先排序、匹配酷我可播；v4.2.1 已改为“酷我可播 + QQ 官方元数据判定原唱”，正常搜索不再混 B 站。搜索缓存 10 分钟；行对象绑定歌曲；标题清洗 HTML 实体和私用区字符；下载队列最多 2 并发。
- 小卖部：分类行固定、货架和结算栏同一个纵向滚动，结算栏不再悬浮；30 种食物（24 种常规 + 6 种新品），每帧最多建 6 张卡，商品抽屉和投喂抽屉都能打开。
- 纸艺：折角固定 22px 三层几何（底纸三角 + 折面渐变 + 折痕/高光），纸胶带旋转 −3°~−5°，卡片圆角收到 6；我的页 1 折角 / 1 胶带 / 1 印章，音乐页 1 折角。
- 20:9 安全区：MuMu 切到 1080×2400、density 420 实测首页、我的、设置底栏不遮内容；长屏首页相机自动推近到 2.70，牛牛不再上下悬空。
- 性能：冷启动到首页可点 171 ms；切页 records 16.52 ms、music 9.19 ms、profile 10.48 ms（我的页已在启动时预建，不再付首次建页 24 ms）。页面节点 records 51 / music 123 / profile 175，均 ≤380；draw calls 实测 records 76 / music 155 / profile 212，尚未压到 55，详见 `docs/验收报告_v4.2.0.md`。

尚未在真机/带 Key 状态下逐项回归：真实软键盘高度、真实手机相册、厂商省电策略、不同手机比例和挖孔屏安全区、Android 13 通知授权。

---

## 4. 首次使用

1. 安装 APK，打开 App；默认 Agnes 已自动填好，失败会切 DeepSeek；
2. 进「我的」可查看「已就绪 · Agnes 优先」；
3. 想换 Key 时点「模型连接与 API」，保存后立即生效；
4. 回「聊天」页发一句话；
5. 首次生图/日记可能需要几十秒，页面会显示状态。

Key 的来源与风险：`assets/default_keys.cfg` 会在首次启动时 seed 到手机本地 `user://data/pet.cfg`，之后只读本地配置。**seed 文件会打进 APK，因此 APK 不是“无 Key 包”**；只建议自用，公开发布前必须清空 seed。运行时的 `pet.cfg` 只存在手机本地，不上传。

---

## 5. 页面结构（v4.2.0 四 Tab / 纸艺）

> 视觉基线：底色 `#F5F0E6`、纸卡 `#FFFCF5`、墨色 `#3B322A`、陶土 `#C97A4A`、鼠尾草 `#7A8F6A`、雾蓝 `#7E9AA6`、陶土粉 `#C98F72`、纸胶带 `#D9B98C`。纸纹 alpha 约 0.05，卡片阴影 `0 3 8 rgba(60,40,20,0.10)`，禁止玻璃拟态、渐变和大圆角胶囊；折角、胶带、印章、纸尺是主要装饰。

- **底栏**：固定「牛牛 / 记录 / 音乐 / 我的」4 Tab，高 56；聊天、设置、成长、商店、签到、成就、日记、图库都压在底栏上方，二级页只点亮父 Tab。
- **首页**：3D 牛牛全身主视觉；顶部问候、日期、陪伴状态、牛牛币；思考纸卡；主 CTA「和牛牛聊聊」；「摸摸 / 喂食 / 唱歌 / 休息」四动作；有音乐时显示纸片迷你播放器（只做播放/暂停）。
- **聊天**：四 Tab 之下的二级页；纸片/陶土气泡、牛牛纸头像、历史记录、图片与表情；底部固定输入条；输入聚焦或软键盘弹出时隐藏底栏，收起后恢复，消息列表不跳。
- **记录**：三栏「日记 / 表情包 / 牛牛日记」；日记本独立页含封面、信纸、日期/心情印章、手写签名、页码、随机 −1°~1° 与阅读对折动效；表情包为 5 列小图网格。
- **我的**：档案卡、6 个状态、四轴 2×2 五格纸尺、照顾卡、四个票券入口（小卖部 / 相册 / 签到 / 成就）、详细属性入口；顶部右上齿轮是设置唯一入口；顶部牛牛币点按进签到。
- **设置**：单纵向滚动 6 组：AI 模型、音乐与声音、外观与字号、提醒与权限、隐私与本地数据、关于与模型日志；模型日志是弹窗；空白纸面也能拖动。
- **成长报告**：独立页，雷达图、7 天好感/心情折线、6 类投喂横条、3 段总结、特质 chips、事件时间线、导出图片。
- **音乐**：顶部搜索、196 唱片、结果/队列/本地三签；B 站元数据优先、酷我可播回退；行状态准备中/播放中/重试/已下载；下载队列最多 2 并发。
- **小卖部**：分类固定，货架与结算同一个纵向滚动；30 种食物（24 常规 + 6 新品），点商品开属性抽屉，点投喂开喂食抽屉。
- **签到 / 成就**：签到从牛牛币或票券进入，盖章月历；成就从奖章票券进入。
- **牛牛日记 / 图片收藏**：牛牛第一人称日记与图片收藏；图库导入、缩略图、表情裁切走后台线程。

---

## 6. 与 PC 端的边界

保留：

- 3D 牛牛模型与动画；
- 聊天、日记、表情包、音乐、设置；
- 本地 JSON/JSONL 存储；
- Agnes / DeepSeek API；
- EventBus 与原有业务模块接口。

切除：

- Windows-MCP；
- Pond 浏览器连接；
- Python 桥 `niuniu_mcp.py`；
- Win32 截图、窗口、键鼠控制；
- 透明置顶异形窗口、桌面穿透；
- PC 端的「干活」桌面控制能力。

因此手机端不会控制电脑，也不会主动连接 Pond；这是 A 方案的预期行为，不是故障。

---

## 7. 数据位置

Android 用户数据：`/data/user/0/com.niuniu.companion/files/`（App 私有内部存储，**不是 cache**；清理垃圾/缓存不会删，只有「清除数据」或卸载会删）

- `data/pet.cfg`：配置与 Key（首次从 APK 内 seed）；
- `data/chat_log.jsonl`：聊天记录；
- `data/diary/diary.jsonl`、`data/diary/YYYY-MM-DD.md`：用户日记；
- `data/niuniu_diary/`、`data/niuniu_diary_index.json`：牛牛自己的长日记与「心里话」`heart_*.json`；
- `data/stickers/`：表情包；
- `data/gallery/`：图片收藏（从相册拷入）；
- `data/affection.json` + `data/affection.backup.json`：好感/饱腹/心情、四轴、币、签到、投喂、主动找；主档损坏时读备份；
- `data/feed_log.json`、`data/achievements.json`：投喂记录与成就；
- `logs/agent.log`：模型调用日志。

PC 端数据仍保留在 `C:\Users\ymq\AppData\Roaming\Godot\app_userdata\新建游戏项目`，两边不自动同步。

---

## 8. 已知限制

- 手机端是伴生版，不提供电脑控制；需要手机远程控制电脑时另做 B 方案桥接。
- 手机音乐搜索先用 B 站元数据排原版，再匹配酷我可直接播的版本；B 站 m4s 本身不在手机端转码，所以条目是“B 站标题/封面 + 酷我音源”。
- 性能目标里的 draw calls ≤55 尚未达到：纸艺阴影、折角和文字让 records/music/profile 实测 76/155/212。节点数已 ≤380，切页与冷启动达标；要压到 55 需要把整页纸卡合并成更少的 CanvasItem，属于下一轮结构性优化。
- Android 后台可能被系统省电策略挂起，长时间锁屏后音乐/主动找可能暂停，需要允许后台运行。
- 聊天走 Agnes，失败自动切 DeepSeek；如果两个 Key 都失效，页面会提示，不会假装回复。
- 当前用 MuMu 模拟器联调，未在真实手机上验证软键盘、厂商省电策略和蓝牙音频。
- APK 约 117.0 MB，包含三套 CPU 架构；只给自己手机用时可以后续裁成单 arm64 包减小体积。
- 外观页目前只展示纸艺主题与配色方向，尚未接实时全局换肤；夜间配色常量保留，等后续做完整换肤再接。
- **系统通知未接**：牛牛主动找目前只有 App 内折纸横幅；`export_presets.cfg` 已声明 `POST_NOTIFICATIONS`，但还没有 Android 通知 AAR/Java 调用，App 关闭时不会弹系统通知。
- 牛牛主动找的调度基于“打开 App 时检查 + 15 秒 Timer”，不是后台常驻服务；关闭 App 后到点事件不会在后台准时弹。
- 牛牛日记不再在启动时补写，也不在后台每 4 小时自动写；手动「写一篇」仍固定等待约 8 秒，AI 失败时回退本地纸页。同一天的长日记在 UI 只显示最新一篇，「心里话」不受每天一篇限制。
- 成就页展示已解锁状态与奖励，但未做单独的“领取”交互；奖励在解锁时自动发币。
- 图片收藏在 MuMu 实测可用；真实手机相册、超大 HEIC 图片和权限拒绝场景未逐项验证。

---

## 9. 变更记录

### 2026-12-08 v4.2.1 音乐页体验重做（虚拟列表 / 单播放键 / QQ 原唱优先 / 紧凑播放器）

按用户提出的四个具体问题改：下滑卡、字体小、整行误触播放、搜索结果顶部全是 B 站翻唱/盗版。参考 `maotoumao/MusicFree` 的 `MediaList` 虚拟列表思路，只改代码，不动 3D 牛牛、纸艺外壳和已有数据。

- **紧凑播放器**：从 300 逻辑像素改为 136 高横向卡；左 100 唱片，右标题/副标题/进度/时间/上一首/播放/下一首/收藏/下载。收藏与下载从结果行移到播放器，作用于当前歌曲。
- **结果区扩大**：搜索卡压到 102 高，状态行 14 高，结果卡从 `+312` 到屏幕底；1080×1920 下结果区从约 300 逻辑像素扩到近 600。
- **MusicFree 式虚拟列表**：`MUSIC_ROW_H=70`、`MUSIC_POOL_ROWS=18`；固定 18 行池 + 顶部/底部占位 + 滚动窗口复用，搜索不再 `remove_child/queue_free` 整表；骨架屏也不销毁行池。
- **单播放键**：行高 70、标题 14、元信息 11；整行和封面都不再播放，只有右侧圆形播放键可点；行内移走收藏/下载，减少误触面积。
- **同名多版本高亮**：`music.gd` 新增 `cur_rid`，`_play_index()` 写入当前 rid；结果行按 rid 判断，不再只看歌名+来源，KTV/伴奏/现场同名版本不会一起变“播放中”。
- **搜索源换血**：`music.gd` 新增 `search_official(kw)`，复用 QQ smartbox 最多取 4 条官方元数据；`_music_search_now()` 只请求酷我 40 首，再 `await _music_sort_kuwo()`；B 站不再参与正常搜索。
- **原唱判定**：QQ 官方歌名归一化 + 歌手别名（周杰伦↔Jay Chou、Bandari↔班得瑞、林俊杰↔JJ Lin 等 18 组）完整相等才算 `official`；同名只认第一个，后续同名换歌手降为“翻唱”；`&` 不再当多歌手分隔符，周杰伦&林俊杰不会被误判成周杰伦原唱。
- **官方缺失补搜**：酷我模糊搜索常漏掉 QQ 官方前几首；缺哪首就按官方歌名再搜 5 条酷我，只收同名同歌手、时长≥30 秒的结果补进列表，保证搜“周杰伦”时 `搁浅 / 七里香` 这类官方原唱能置顶。
- **相关性过滤**：歌名包含关键词、歌名被关键词包含（长度≥2）、歌手完整相等、歌手别名 key 完整相等；不再用 artist `contains`。搜“Annie”不再留下《为你加油》这类只在合唱串里带 Annie 的歌。
- **杂项沉底与片段过滤**：`demo/女生版/男声版/阿卡贝拉/堵桥/DJ/伴奏/教学/现场/翻唱` 归入翻唱或杂项；小于 30 秒的片段不进入结果；干净结果≥8 时剔除翻唱/杂项。
- **徽标口径**：官方=原唱（绿“原”）、`ver==1`=翻唱、`ver==2`=音频、其余=正版；B 站“原版”文案保留给旧缓存/队列，正常搜索不再产生 B 站条目。
- **性能**：`_music_row_style()` / `_music_cover_style()` 增加 StyleBox 缓存；结果行只保留 panel/hbox/cover/glyph/copy/title/meta/play/icon 约 9 个节点；结果页 nodes=360，draw_calls 158～160。
- **页脚/空态**：结果上限 100，页脚默认隐藏，规避 18 条上限时页脚点不动/误暂停；空态显示“搜一首试试，牛牛会陪你听。”
- **版本**：`export_presets.cfg` 改 versionCode 14 / versionName 4.2.1。

**实测（MuMu Android 12，1080×1920）**

- 搜“Annie”：首行 `Annie's Wonderland（安妮的仙境）/ Bandari / 3:26 / 原唱`，后面只留标题或歌手真正含 Annie 的条目。
- 搜“周杰伦”：首行 `搁浅 / 周杰伦 / 2:31 / 原唱`、第二行 `七里香 / 周杰伦 / 原唱`，15/15 全为周杰伦录音室条目；旧版第一屏 B 站考级/花絮已消失。
- 搜“稻香”：首行 `稻香 / 周杰伦 / 3:07 / 原唱`；TFBOYS、王俊凯、厦门六中合唱团等同名换歌手条目统一标“翻唱”，不再冒充“正版”。
- 播放“花海”：仅该行变米色/暂停图标，其他同名行保持普通；列表中间上滑/下滑后播放器仍停在原曲，无误触。
- 结果页 nodes=360、draw_calls=158～160；切页 music 125.36 ms、冷启动 175 ms。
- 20:9（1080×2400）音乐页布局无重叠；空态结果区偏空，待后续补推荐卡。
- 已知未复测：真实手机中文输入法下的旧文本残留、真实机滑动帧时间量化。

**构建**

- 完整包：`build/牛牛伴生版_v4.2.1.apk`，117,035,726 bytes，SHA256 `846B158CA28389B0C2C916286D59229B2B386564E19C49058240C14CD87E6026`。
- 无 Key 包：`build/niuniu-v4.2.1-nokey.apk`，117,035,726 bytes，SHA256 `29EE980394D7682113503A6AEA35D16777347765D3939ACE95E07696F56DBDC1`。
- 代码规模：62 个 GDScript / 25,951 物理行 / 22,751 有效；`scripts/mobile/` 13 文件 / 11,013 行 / 9,694 有效；`mobile_ui.gd` 7,767 行；`paper_kit.gd` 300 行；`gallery.gd` 592 行。

### 2026-12-08 v4.2.0 布局与性能优化（四 Tab / 设置拆分 / 成长报告 / 日记本 / 商店单滚动 / 纸艺约束）

按用户上传的《牛牛伴生版_布局与优化计划书_v1.docx》逐项改造；不推翻 3D 牛牛和已有数据。20 条验收的逐条证据、偏差与截图索引写在 `docs/验收报告_v4.2.0.md`。

- **四 Tab 外壳**：底栏固定「牛牛/记录/音乐/我的」，聊天成为保留底栏的二级页；输入聚焦或软键盘出现时底栏隐藏，消息区延伸到底，失焦/关闭恢复。`open_page` 支持 `settings/growth/diary/shop/signin/achievements/gallery`，二级页只点亮父 Tab。
- **唯一入口**：设置只在「我的」右上齿轮（首页第二个齿轮已删）；音乐页只从底栏音乐进入（首页迷你卡改成播放/暂停，设置里的“去音乐页”已删）；商店只在「我的→小卖部」，首页快捷改为「喂食」并打开喂食抽屉；日记/表情只在记录页；相册只在「我的」；牛牛币点按进签到；成就从奖章票券进。
- **我的页**：档案卡、6 状态、四轴 2×2 五格纸尺、照顾卡、四票券、详细属性。详细属性入口移到票券上方，避免滚动区吞触摸；整张状态卡也可点开抽屉。抽屉高 610，10 项（身体 4 / 心情 3 / 关系 3）同屏完整显示。
- **设置页**：单纵向滚动 6 组，空白纸面也能拖；模型日志走弹窗；AI 配置和日志分开；移除“去音乐页”导航行，只留音量、续播等音乐设置。
- **成长报告**：独立页，雷达、7 天双折线、6 类投喂横条、3 段总结、特质 chips、事件时间线、导出 PNG。
- **日记本**：封面、信纸、日期/心情印章、手写签名、页码、随机 −1°~1°、阅读对折动效（scale.x 0.04→1 / 280ms）；记录页三栏入口。
- **商店**：分类固定、货架与结算同一个纵向滚动；30 种食物（24 常规 + 6 新品：蜂蜜松饼/草莓奶昔/海苔饭团/焦糖布丁/胡萝卜蛋糕/苹果）；每帧最多 6 张卡；商品属性抽屉与投喂抽屉都实测打开。
- **音乐**：B 站元数据优先排序、匹配酷我可播；搜索缓存 10 分钟、B 站元数据缓存 1 小时、2/3 页后台追加；行对象绑定歌曲，修复后台重排后点错歌；标题清洗 HTML 实体和私用区字符；下载队列最多 2 并发，进度只改单行。
- **首页头部留白**：思考卡高度收到 82、整体上移 8px，默认相机下移 0.05；卡片与阴影不再贴住牛牛头顶，1080×1920 与 20:9 都已复测。
- **纸艺约束**：`_add_fold` 固定 22px 三层几何；卡片阴影 0 3 8 / alpha 0.10；按钮和输入框圆角 6；我的页 1 折角 / 1 胶带 / 1 印章，音乐页 1 折角，聊天胶带 ≤2。
- **响应式与性能**：20:9（1080×2400）长屏首页相机推近 2.70；`project.godot` 设 max_fps 60、MSAA off、方向阴影 off、3D scale 0.85；“我的”页启动时预建，首次切页从 24ms 降到 10.48ms，冷启动仍 171ms。

**实测（MuMu Android 12，1080×1920 / 1080×2400）**

- 安装 versionCode 13 / 4.2.0 成功，启动无 `SCRIPT ERROR` / `Parse Error`；覆盖安装保留牛牛币 260、聊天、表情、图库、成长数据。
- 冷启动到首页可点 171 ms；切页 records 16.52 ms、music 9.19 ms、profile 10.48 ms；节点 records 51 / music 123 / profile 175。
- draw calls records 76 / music 155 / profile 212，未达计划 ≤55；原因和后续方案见验收报告第 18 条。
- 20:9 实测首页、我的、设置底栏不遮挡内容；设置空白右侧拖动可滚到底部 6 组。
- 截图目录：`F:\桌宠开发记录\v420_review\`（首页、我的、详细属性、设置、成长、记录、日记、商店、商品/投喂抽屉、音乐搜索/播放、20:9）。

**构建**

- 完整包：`build/牛牛伴生版_v4.2.0.apk`，117,027,534 bytes，SHA256 `9A6B0739B5A6441BA6EB4970A0040D5D626B26074EF2C0BB25C6DBEACB964D8D`。
- 无 Key 包：`build/niuniu-v4.2.0-nokey.apk`，117,027,534 bytes，SHA256 `0D9CFFBEBE47D6DE3450D14ABFB9B3052D929D24422B321893BF6CC39722BA42`；已检查 APK 内 `assets/assets/default_keys.cfg` 的 `api_key=""` / `agnes_key=""`。
- 代码规模：62 个 GDScript / 25,617 物理行 / 22,444 有效；`scripts/mobile/` 13 文件 / 10,704 行 / 9,408 有效；`mobile_ui.gd` 7,458 行；`paper_kit.gd` 300 行；`gallery.gd` 592 行。

### 2026-12-07 v4.1.7 稳定性修复 / 列表局部刷新 / 图片内存上限

按新一轮审查报告择要吸收，优先修真机稳定性、触摸/键盘交互、异步竞态和内存峰值；没有推翻现有布局和 3D 牛牛。

- **聊天选图不再闪退**：`_pick_chat_image()` 先懒加载图库页并检查 `file_dlg`；修复从首页直接进聊天、图库尚未构建时点图片按钮导致的原生崩溃（实测 MuMu Android 12 曾复现一次 SIGSEGV，修复后可正常打开系统相册并返回待发送缩略图）。
- **音乐搜索竞态**：`_music_search_busy` 现在保持到酷我 3 页 / B 站 3 页全部 `await` 结束才释放，连续点击搜索不会再有两条流程同时写 `_music_results_data`。
- **下载进度条悬空引用**：队列/本地列表重建前用 `_prune_music_dl_rows()` 清掉已释放的 `ProgressBar` 引用；`_set_music_download_row()` 改用 `is_instance_valid()`，不再访问已 `queue_free()` 的控件。
- **切歌/收藏局部刷新**：`_music_row()` 给行写入 `song_data` / `bookmark` / `fav_btn` 元数据；`_on_music_track()` 和 `_toggle_music_fav()` 只更新现有行的底色、书签和红心，不再整表销毁重建几千个 Control 节点。
- **触摸双触发**：`_unhandled_input()` 忽略 `InputEventMouse.device == -1` 的合成鼠标事件，避免同一根手指同时走 `ScreenDrag` 和 `MouseMotion` 导致模型转速翻倍。
- **键盘与图片栏**：`_update_chat_keyboard()` 改按纵向 `root.size.y / win_h` 换算软键盘高度；图片栏显隐统一走带 `force` 的重算，保留当前 `-kb`，同时重算 `chat_scroll` 底部。
- **路由与空引用**：`open_page()` 对未知 key 回退首页，删除永远为假的 `diary` 死分支；`profile` 的 `affection.notify_on`、摸摸后的 `check_achievements()` 等补判空；`_save_settings()` / `sync_from_cfg()` 只在有 Key 时显示绿色，并区分“Agnes 优先 / DeepSeek / 待配置”。
- **图片内存**：`gallery.gd` 新增 `load_image_path()`，支持 `content://` / `%2F` 路径用 `FileAccess.get_file_as_bytes()` + `load_png/jpg/webp_from_buffer` 解码；图库、表情、缩略图、聊天发图和大图预览统一走这个入口。预览/发图最长边限制 1600（表情 512），避免 4000×3000 原图约 48 MB 像素缓冲直接进主线程。
- **纹理缓存**：`_tex_cache` 超过 200 项时不再整表 `clear()`，改为淘汰最早的四分之一，避免跨阈值整屏缩略图重新 I/O、缩放、上传。
- **表情管理页限流**：记录页表情包最多显示最近 120 张（聊天抽屉仍 60 张），超出时状态栏提示，不再单帧建上千个按钮。
- **后台动画**：`_music_spin()` 只在音乐页可见时创建无限循环 Tween；离开音乐页或回首页时 kill，隐藏页不再每帧改专辑图 rotation。
- **小卖部安全区**：底部结算栏的 `offset_top` / `offset_bottom` 统一加 `_safe_bottom()`，手势条/三键导航不再压住投喂按钮。

**实测（MuMu Android 12，1080×1920）**

- `versionCode 12 / versionName 4.1.7` 安装成功，启动无 `SCRIPT ERROR` / `Parse Error`。
- 首页、聊天、图片按钮 → 系统相册 → 选图 → 返回聊天显示待发送缩略图、图片栏 + 输入框排版正常。
- 音乐搜索「轻音乐」返回酷我 3 页、去重 283 首；点第一首播放成功，列表只局部刷新高亮，未整表重建。
- 截图：`F:\桌宠开发记录\v414_sticker\v417_home2.png`、`v417_chat_pic.png`、`v417_keyboard_pic2.png`、`v417_music_search.png`、`v417_music_play3.png`。

**构建**

- 完整包：`build/牛牛伴生版_性能优化版_v4.1.7.apk`，116,601,897 bytes，SHA256 `5381A60879E065C05439C6DFC6D82A26C506F6CF6DB71045BC30E5FB5677DBBC`。
- 无 Key 包：`build/niuniu-v4.1.7-nokey.apk`，同尺寸，SHA256 `F53EDB0BAE68F312120AF73F3E8291B2DCF5720680776B6E8464266593C24E8A`；已检查 APK 内 `assets/assets/default_keys.cfg` 的 `api_key=""` / `agnes_key=""`，导出后完整配置已还原。
- 代码规模：61 个 GDScript / 23,025 物理行 / 20,146 有效；`scripts/mobile/` 12 文件 / 8,124 行 / 7,120 有效；`mobile_ui.gd` 5,206 行；`gallery.gd` 592 行。

### 2026-12-07 v4.1.6 紧凑表情包 / 后台图片 / 3D 页面门控 / 纸艺增强

按上一轮代码审查和用户反馈逐项落地：表情包不再是大纸卡，改成微信/QQ 那种小图网格；图片导入、缩略图、表情裁切全部挪到后台线程；页面盖住牛牛时直接停 3D 更新；折角、纸胶带、叠纸和阴影加强。

- **紧凑表情抽屉**：聊天里的「表情包」改成 5 列小图网格，外面只用一块薄纸片，不再给每张表情套纸卡；抽屉高度按行数自适应，1 行约 223（设计分辨率），最多 3 行 / 352，超过后内部滚动。实测 4 张表情时抽屉为 516×223，点位不再占半屏。
- **上传 / 照片生成 / 牛牛发 / 管理**：抽屉顶部四个入口；「＋ 上传」直接把相册图片放进 `data/stickers/` 并写入情绪标签；「照片生成」走透明底/白底泛洪裁切，复杂背景保守回退整图；「牛牛发」从当前情境标签里挑一张发出来；「管理」跳到记录页表情包。
- **记录页表情包**：同步改成 5 列 90 高的小图网格，顶部保留「＋ 上传表情包」「从照片生成」；点图可预览、发给牛牛或删除。
- **图片后台流水线**：`gallery.gd` 新增 `Thread + Mutex + Semaphore` worker，支持 `gallery_add` / `sticker_upload` / `sticker_cutout` / `thumb_backfill` / `sticker_thumb` 五类任务；导入、缩略图、表情裁切不再在主线程同步解码大图。图库与日记加载更多改为增量追加，不再全量重建。
- **3D 页面门控**：`main.gd` 新增 `app_active`，前后台暂停/恢复；`lifecycle._tick_mobile()` 只在首页且 App 在前台时跑骨骼、眨眼、bob 和灯光，聊天/图库/设置页把 `rig.visible=false` 并跳过这些更新，只保留表情/UI tick。
- **底部安全区**：`_safe_bottom()` 读取 `DisplayServer.get_display_safe_area()`，首页底栏、底导航、聊天输入栏、表情抽屉、记录/图库/音乐/成就滚动区统一避让手势条。
- **纸艺增强**：`PaperGrain` 加到 64 条纤维 + 24 个纸屑点；`_add_fold()` 折角加大到 22–38，补纸背阴影、折面高光和折痕线；首页思考卡后面叠 `PAPER_BLUE` / `PAPER_SAGE` 两张错位底纸，右上加纸胶带，右下盖「哞」字章；主聊天按钮和快捷动作也加折角/纸胶带；快捷动作改成 SAGE / PAPER_BLUE / PAPER_CLAY / CARD_ALT 四色纸块。
- **聊天硬编码清理**：`chat_logic.gd` 预加载 `PaperTheme`，用户气泡和「我」字改用 `PaperTheme.ACCENT`，不再残留 `#C77B52`。

**实测（MuMu Android 12，1080×1920）**

- 聊天页底部图片/闪光按钮、输入框、发送键均可点击；闪光打开表情抽屉，输入框能拉起软键盘。
- 从系统相册上传一张草地牛牛图（303,694 bytes），后台任务写入 `data/stickers/upload_179665310694072_1.png`，抽屉立即出现第 4 张；点第一张成功发给牛牛，牛牛按图回复。
- 抽屉截图 `F:\桌宠开发记录\v414_sticker\v416_final_drawer.png`；首页截图 `v416_final_home.png`；记录页 `v416_manage_stickers.png`；发送表情 `v416_send_sticker1.png`。
- 启动无 `SCRIPT ERROR` / `Parse Error`；versionCode 11 / versionName 4.1.6 已安装。

**构建**

- 完整包：`build/牛牛伴生版_性能优化版_v4.1.6.apk`，116,597,801 bytes，SHA256 `0206DAE2E859C04C3947F15F6669FACA7C87A75C62FAEC1E1F16D1BC427967CB`。
- 无 Key 包：`build/niuniu-v4.1.6-nokey.apk`，同尺寸，SHA256 `43F3CEFA59B574B87669B6B15B2DC9BA1209F2C0A47AC7FC771ADB7D1ECC74CB`；已检查 `assets/assets/default_keys.cfg` 中 `api_key=""` / `agnes_key=""`，导出后完整配置已还原。
- 代码规模：61 个 GDScript / 22,892 物理行 / 20,028 有效；`scripts/mobile/` 12 文件 / 7,991 行 / 7,002 有效；`mobile_ui.gd` 5,103 行；`gallery.gd` 562 行。

### 2026-12-07 v4.1.5 表情随聊（牛牛自己配图 / 裸贴无边框）

- **聊天里自动配表情**：牛牛每轮文字回复后，按 `sticker_chat_chance = 0.28` 掷一次；命中后延迟 0.45～0.9 秒，在回复下面追加一张**已有表情**（不调用生图、不额外生成图片），40 秒冷却，避免每句都刷。
- **按情景挑**：从主人这句 + 牛牛回复里抽情绪标签（happy / comfort / sleepy / food / angry / cheer / tease / love / daily），中英文关键词都认（含 happy / excited / tired / food / sleep 等），优先挑标签匹配的表情；没有匹配时随机挑一张，并跳过上一张自动发过的，避免连续重复。
- **表情标签落盘**：新做的表情在 `xxx.png.tags.json` 里记 `tags`；AI 生成表情按提示词打标签，用户从相片做表情时按当前聊天情绪打标签。旧表情没有标签就按文件名给保守默认（`gallery_` → photo/daily，`niuniu_sticker_` → cute/happy）。
- **裸贴无边框**：`chat_logic._add_bubble()` 对 `kind="sticker"` 用空 StyleBox，不再套陶土/奶油气泡、圆角、边框和投影；表情图只留贴图本身，时间戳改成中性小字。
- **透明底表情**：`gallery.make_sticker()` 不再生成 512 白纸方卡和 `#E4D9C4` 纸边，改成透明画布 + 主体裁切；复杂背景回退整图时也只保留原图矩形，不再加纸框。
- **旧表情迁移**：启动时 `gallery.setup()` 扫描 `data/stickers/`，对旧白纸卡做纸色泛洪去除并裁透明边，原地覆盖同一路径，旧聊天记录继续能显示。
- **按钮也按情景**：「让牛牛发一张」不再纯随机，优先用当前聊天上下文挑；`sticker_on` 关闭时自动配图完全停用。
- Android 4.1.5 实测（MuMu Android 12，x86_64）：发送 “I am tired today” 后牛牛文字回复，约 0.6 秒后自动追加一张牛牛吃草照片表情，不带任何气泡边框；logcat 打出 `[表情] 自动附一张... mood=["comfort", "food"]`。最终版复测 “I am happy today”，自动配图命中 `niuniu_sticker_2026-12-07T20-10-55.png`，`mood=["happy", "comfort"]`，无 SCRIPT ERROR / Parse Error。
- 构建：versionCode 10 / 4.1.5，116,581,417 bytes，SHA256 `0AE048AD65A0FF87FC03664D527A6BD4E82C96706238FA8186BE8380BDFE60FE`；交付副本 `build/牛牛伴生版_性能优化版_v4.1.5.apk`。
- 代码规模：61 个 GDScript / 22,341 物理行 / 19,535 有效；`scripts/mobile/` 12 文件 / 7,458 行 / 6,524 有效；`mobile_ui.gd` 4,770 行；`gallery.gd` 362 行。
- 验收截图：`F:\桌宠开发记录\v414_sticker\v415_drawer.png`（透明表情夹 / 聊天裸贴）、`v415_chat1.png`（发完 “I am tired today” 后自动配图）、`v415_chat_context_final.png`（发 “I am happy today” 后按 happy 标签自动配 AI 表情，裸贴无边框）。

### 2026-12-07 v4.1.4 聊天表情夹（用户供图 → 牛牛做表情 → 聊天里挑一张发）

- **聊天内表情夹**：聊天输入条左侧“闪光”按钮不再跳记录页，而是打开底部纸卡抽屉；抽屉显示最近 60 张、三列网格（空态单列说明），点任意一张就把它作为 `sticker` 发送给牛牛，不离开聊天。
- **从相片做一张**：抽屉按钮调用 `FileDialog` 选图；选中后先存入图库，再由 `gallery.make_sticker()` 生成 512 方图，自动写进 `user://data/stickers/` 并刷新抽屉，最新一张排在第一个。
- **让牛牛发一张**：从现有表情夹随机挑一张，以 assistant 角色 `_append_chat(..., kind="sticker")` 发出，不调用模型、不额外生成图片；聊天记录同样落盘。
- **发送类型打通**：`main.gd` 补 `chat_pic_path` / `chat_pic_kind`；`chat_logic._send_chat()` 把 `sticker` 透传给 `_append_chat`，纯表情发送时用户气泡不附带提示文字，气泡最大边按 `sticker` 的 140 处理；`_clear_chat_pic()` 发送后同时清空路径和类型，避免下一张图被误判。
- **本地抠图**：`gallery.make_sticker()` 增加 512px 内处理——四角同色检测（色差 > 0.24 视为复杂背景，直接回退整图）；只有浅色低饱和背景（最亮通道 ≥ 0.62、饱和度 ≤ 0.16）才从左/右/上/下边界做 0.14 容差泛洪移除，裁掉透明边后居中放进纸白方图。白底红方图实测背景被移除；草地牛牛照片因背景偏深且饱和自动回退整图，避免把深色耳朵/身体吃掉。
- **记录页联动**：表情大图预览底部从“删除这张表情”扩展为“发给牛牛 / 删除这张表情”；图库“做成表情”成功提示改为“聊天表情夹里点它就能发”。
- **修一个隐藏 bug**：`_texture(path, Vector2(0,0))` 原来会把图片降采样到 1×1，导致表情网格只显示色块；现在尺寸为 0 时按控件自适应、不降采样。记录页与聊天抽屉共用此修复。
- **构建瘦身**：`build/.gdignore` 阻止 Godot 把截图素材打进 APK；包体从 4.1.3 的 126.4 MB 降到 116.5 MB。
- Android 4.1.4 实测（MuMu Android 12，x86_64）：从首页进入聊天、打开表情夹、选 `Pictures` 图片、生成白底红方表情、点表情发送成功，牛牛视觉回复正常；再点“让牛牛发一张”成功追加 assistant 表情气泡；最后在抽屉里点真实牛牛照片表情发给牛牛，用户气泡按 `sticker` 显示、牛牛视觉回复“哎这张……怎么有点像我？”并接上模型回复；图库数据、聊天记录和 3 张表情在 `install -r` 后保留；logcat 无 SCRIPT ERROR / Parse Error。
- 构建：versionCode 9 / 4.1.4，116,573,225 bytes，SHA256 `5FE442DF1CFA30A4792169652B48D5FC10168377A3625D41F8A7C50F6ED36509`；交付副本 `build/牛牛伴生版_性能优化版_v4.1.4.apk`；公开无 Key 包 `build/niuniu-v4.1.4-nokey.apk`，同尺寸，SHA256 `2C2378551EC3EC90EF485620ECF9636A62C56DE0F9E63D2ED8021DFA2DFBD31F`。
- 代码规模：61 个 GDScript / 22,067 物理行 / 19,292 有效；`scripts/mobile/` 12 文件 / 7,351 行 / 6,428 有效；`mobile_ui.gd` 4,758 行；`gallery.gd` 267 行。
- 验收截图：`F:\桌宠开发记录\v414_sticker\s414_drawer_clean.png`（表情夹 3 张）、`s414_niuniu_random_final.png`（让牛牛发一张）、`s414_user_cow_sent.png`（用户表情发送 + 牛牛视觉回复）、`s414_real_sticker2.png`（真实照片保守回退整图）、`s414_texture_fix.png`（缩略图修复）。

### 2026-12-07 v4.1.3 代码审查整改（懒加载 / 图片 / 缓存 / 折纸主题）

按审查建议先处理性能与图片链路，再统一折纸主题，不推翻现有页面布局和 3D 牛牛。

- **页面懒加载**：`setup()` 只构建首页、底部导航、Toast、主动横幅和图片预览；新增 `_ensure_page(key)`，聊天、记录、我的、音乐、小卖部、签到、成就、日记、图库首次访问时才创建。懒加载页面用 `root.move_child(page, 1)` 压在导航和浮层下面，不再盖住底栏。启动冷启动从 4.1.2 的 2458ms 降到 937–1013ms（MuMu 实测，非真机帧率）。
- **图库缩略图**：`gallery.gd` 新增 `gallery_thumbs`、`THUMB_MAX=320`、`thumb_for()`、`_write_thumb()`；导入原图时同步写缩略图，删除原图时一并删缩略图；列表优先读缩略图。
- **图片缓存与分页**：`_texture()` 对本地图片按“显示尺寸 2 倍”降采样再建 `ImageTexture`，新增 `_tex_cache`，超过 200 条整体清空；图库默认渲染 48 张，超出显示「加载更多 · 还有 N 张」，每次 +48。
- **日记缓存与分页**：`niuniu_diary.gd` 新增 `_cache / _cache_ready / invalidate()`，`entries()` 命中缓存直接返回，`write_local()` / `write_heart()` 写入后失效；日记页默认 20 条，超出显示「加载更早的日记」。删除 `tick()` 中每 12 秒无条件重读并重建日记页的分支；修正“只有 2 条日记却显示加载更早”的误判（改为按去重后的实际剩余判断）。
- **我的页停止高频重建**：`tick()` 不再每 1.5 秒 `_refresh_profile_stats() / _refresh_profile_axes()`，只在打开页面或操作后刷新；扫一扫、投喂、签到等仍即时更新。
- **真正跨帧构建**：`_shop_build_step()` 和 `_music_build_step()` 改为 while 每批最多 6 个 + `await get_tree().process_frame`，代际号在 await 后复查；不再用递归 `call_deferred` 假装分批。
- **主题集中**：新增 `scripts/mobile/paper_theme.gd`，纸底 `#F3EEE4`、纸白卡 `#FFFBF2`、墨色 `#2E2921`、陶土 `#A85F37`、MUTED `#6E6353`、SOFT `#786A57`、LINE `#E4D9C4` 等统一从该文件取；对纸白卡对比度 INK 13.97:1、MUTED 5.69:1、SOFT 5.09:1、ACCENT 4.67:1。
- **折角与安全区**：`_add_fold()` 改为四层（外侧纸影、背面纸色、折面高光、折痕亮/暗线），尺寸按卡片短边 10% 在 14–24 之间变化；`_safe_top()` 在移动端用 `DisplayServer.get_display_safe_area()` 换算状态栏/挖孔顶部，失败才回退 30。
- 顺手修复：`_build_fonts()` 里 `font_bold` 权重误写到 `font.font_weight`；懒加载后 `_on_music_state`、`_on_poke`、`open_gallery` 的空引用保护；`profile` 首次打开补 `sync_from_cfg()`，`music` 首次打开补当前曲目/状态，`diary` 首次打开失效缓存。
- Android 4.1.3 实测：覆盖安装保留牛牛币 279 与本地数据；首页、小卖部、我的、聊天、音乐、日记、图库页面均能打开；音乐「轻音乐」3 页去重 282 首正常出列表；logcat 无 SCRIPT ERROR / 空引用 / Parse Error。图库缩略图导入与 48 张分页只完成代码与空态页面验证，尚未用大批真实照片压测；商店/音乐跨帧未上 profiler，仅确认页面与列表正常。
- 构建：versionCode 8 / 4.1.3，126,426,960 bytes，SHA256 `00046A26AFBA7DC85F316B09DA5883C61FA0212CCBA4D5AB3867569B2E8457AE`；交付副本 `build/牛牛伴生版_性能优化版_v4.1.3.apk`。公开无 Key 包 `build/niuniu-v4.1.3-nokey.apk`，126,426,960 bytes，SHA256 `7369A934EE727A246528E50B0B73E10DDFAC846472C0B1B661256D1D1F9938F2`。
- 代码规模：61 个 GDScript / 21,682 物理行 / 18,947 有效；`scripts/mobile/` 12 文件 / 6,977 行 / 6,094 有效；`mobile_ui.gd` 4,534 行；`paper_theme.gd` 24 行。
- 本轮截图：`build/final413_home2.png`、`build/final413_shop.png`、`build/lazy_profile2.png`、`build/lazy_chat.png`、`build/lazy_music2.png`、`build/lazy_search.png`、`build/test_diary_413b.png`、`build/test_gallery_413.png`。

### 2026-12-07 v4.1.2 全量性能整改与小卖部宽度修复（已打包）

- 小卖部左右裁切根因：8 个分类按钮各 64 宽 + 7×5 间距 = 547，大于内容区 532，`ScrollContainer` 的最小宽度把整列撑到 547；商品网格跟着按 547 排两列，右侧卡和“喂养记录”一起被屏幕裁掉。分类按钮改 58 宽、间距 3（8×58+7×3=485），内容区恢复 532 宽，两列各 262.5，左右各留 4 的页边，右侧边框和卡内文字完整可见。
- `tick()` 改为累计 0.1 秒才刷新一次 UI；音乐页的 `_music_tick()` 只在 `music_page.visible` 时跑；我的页资料刷新从 0.9s 放到 1.5s，降低空闲每帧开销。
- `_style()` 增加全局 `_sb_cache`，按颜色/圆角/边/阴影复用 StyleBoxFlat；只有需要改 content margin 的四处 `.duplicate()`，避免缓存样式被原地改坏。
- 音乐搜索不再“首次刷新 + 重复刷新 + 每翻一页全量重建”：新增 `_reset_music_results()` / `_append_music_results()` / `_enqueue_music_rows()`，第 2、3 页只追加新数据和新行；`_refresh_music_results()` 每帧最多建 6 行，`_music_build_gen` 代际号取消旧任务；下载进度只按 `dl_key` 更新对应行的 ProgressBar，不再重建整张列表。
- 音乐行改为整行透明 Button，标题/歌手/时长/封面文字全部 `MOUSE_FILTER_IGNORE`；点搜索结果任意位置都能切歌。播放状态改由 `on_music_state(true)` 在真正开始播放后更新为“正在放：歌名 · 来源”。
- 商店卡从 208 高降到 150，只保留食物图、名称/分类、心情/好感、价格、代价/安心吃；去掉手机无效的 tooltip 和多行小字；图标用固定高度 Control 包 TextureRect，避免原图宽度撑大网格最小宽度。24 张卡每帧最多建 6 张，`_shop_build_gen` 防旧任务；800ms tick 只在分类切换或网格为空时重建。
- Android 4.1.2 实测：音乐搜索「轻音乐」3 页去重 283 首，来源“酷我”正常，列表滚动正常；本地《听妈妈的话(DJ彭鹏版)》与搜索结果《Annie's Wonderland》均成功播放并更新标题/进度；小卖部 24 卡两列铺满、卡片可拖动、滚动到底部、覆盖安装后好感 145 / 币 278 / 四轴与 gallery 2 / diary 2 / stickers 13 保留。
- 构建：versionCode 7 / 4.1.2，122,940,687 bytes，SHA256 `9D9B07AB0BBE257B5AC73CA65864F96963C9D0E04C75DC9D92465FDEBB60D4A2`；交付副本 `build/牛牛伴生版_性能优化版_v4.1.2.apk`。
- 代码规模：60 个 GDScript / 21,306 物理行 / 18,681 有效；`scripts/mobile/` 11 文件 / 6,741 行 / 5,900 有效；`mobile_ui.gd` 4,421 行。
- 本轮截图：`build/shop_ok.png`、`build/shop_scroll_ok.png`、`build/music_new.png`、`build/sp_final.png`。

### 2026-12-07 v4.1.1 小卖部全屏化与性能修复（已打包）

- 小卖部去掉外层 `shelf` 大纸卡和内嵌 `sv` 容器：页面从标题栏下方一直到结算条全部是货架区，分类、提示、24 张商品卡直接铺满全屏，不再出现“页面里又套一个区域”。
- 卡顿根因：`tick()` 每 800ms 调一次 `_update_shop_copy()`，每次 `queue_free()` 掉 24 张商品卡再重建，同时 `_shop_select()` 每轮给 24 张卡重新生成选中/未选中 StyleBox。打开、滑动、停留都会持续重建 UI。
- 修复：`_update_shop_copy(rebuild_grid := false)` 拆分“状态刷新”和“网格重建”；只有切换分类或网格为空时才重建商品卡，800ms tick 只更新牛牛币/投喂次数/提示；选中样式只在选中项变化时重绘。分类切换后滚动位置回到顶部。
- 商品卡是 Button，原先在卡片上滑动会被按钮吃掉，只有边缘能滚。新增 `_shop_card_drag()`：卡片上的触摸拖动直接改 `shop_scroll.scroll_vertical`，拖动后抑制误触选中，整屏任意位置都能滑。
- Android 4.1.1 实测：24 种商品铺满全屏，卡片上可拖动，切「甜食」重置到顶部；覆盖安装后好感 145 / 币 278 / 四轴与 gallery 2 / diary 2 / stickers 13 保留。
- 构建：versionCode 6 / 4.1.1，116,552,574 bytes，SHA256 `F576FCA4E89845AD06A615554F1D1986A16C2E6A0D1DB70EB964A79DE06E7A1D`；交付副本 `build/牛牛伴生版_性能优化版_v4.1.1.apk`。
- 代码规模：60 个 GDScript / 21,353 物理行 / 18,657 有效；`scripts/mobile/` 11 文件 / 6,648 行 / 5,804 有效；`mobile_ui.gd` 4,284 行。
- 本轮截图：`v11_shop_full.png`、`v11_shop_drag2.png`、`v11_shop_cat_sweet.png`。

### 2026-12-07 v4.1 成长内核 + 24 种食物 + 音乐折纸重做（已打包，数据升级实测保留）

- 新增 `growth.gd`：12 项成长属性（饱腹/精力/健康/体型/免疫、心情/压力/安全感、好感/信任、见识/技能），大五人格初值 50±15、随机种子可复现；四轴跨档继续随机漂移，并新增 `evolve_personality()` 让大五人格局部随机偏移。幼崽/成长/青春/成熟/老友五阶段按陪伴天数计算，阶段系数 2 / 1.5 / 1.0 / 0.5 / 0.2。
- 每日结算：糖分 >40g 扣健康、连续高糖积累嗜甜倾向；热量盈余与体型、食物种类数与免疫、油腻/刺激与压力、健康低+免疫低随机感冒，离线补算上限 72h；`growth.json`、`growth.backup.json`、`growth_log.jsonl`、`daily_summary.json` 全部写 `user://data/`，清 cache 不丢，卸载/清除数据才会丢。
- 新增 `food_db.gd`：24 种食物、7 类（主食/蔬果/甜食/饮品/肉蛋/零食/特殊），每种带饱腹、心情、好感、热量、糖分、蛋白质、维生素、短期/长期健康、副作用标签；商店支持分类筛选、24 张纸卡、糖/热/健小标签和选中后的副作用说明。
- 聊天驱动的成长属性：`Affection.chat_prompt()` 把当前精力/健康/压力/信任/安全感/见识交给模型，隐藏状态协议新增这 6 项；`Growth.apply_ai_state()` 按 AI 判断每项 -3..+3 结算并保存。普通聊天不再固定加值，只有 AI 认为这一句真的影响状态时才变。
- 食物图标：24 种食物全部接入专属纸艺图。新生成 11 张（巧克力、冰淇淋、棉花糖、冰美式、热可可、煎蛋、鸡胸肉、烤鱼、薯片、辣条、坚果），加上前面 7 张和原有 6 张；全部裁成 256 方形、透明底、统一 CARD 底色，选中卡无方形色差。
- 食物属性细分：新增 energy/stress/immune/security/knowledge/effect 六项小效果；例如冰美式提神+精力12/压力+5，沙拉清肠+免疫5/压力-2，辣条压力+6/免疫-3，烤鱼补脑+见识3，四叶草安全感+6。商品卡多显示一行“饱/心/好”，选中条显示“精/压/免”和短效果。
- 我的页：去掉“细进度条 + 数字”的后台仪表盘；改为 10 枚状态纸贴（好感/饱腹/精力/健康/压力/体型/信任/安全感/见识/免疫），四轴改彩色纸胶带 + 人话，新增阶段/心理年龄/人格种子/特质/偏爱/技能和「看成长报告」弹窗（大五、最近 7 天、成长事件）。
- 音乐页按附件逐项重做：纸唱片 8s/圈旋转、暂停抬唱针；2px 细进度 + 折纸三角滑块；音量收成图标 + 80px 短条；陶土橙大圆播放键；播放/搜索/结果/音量四块纸色；折角、折痕、纸胶带 chips/tabs；搜索结果补 44px 封面、歌手、时长、来源、收藏、下载；播放中浅橙底 + 左端书签；队列/本地独立 Tab，队列可移除，本地可删除并显示 ✓；下载中的行底接 3px 纸胶带进度（HTTPRequest 轮询，约 350ms 重绘一次）。
- 音乐页实测修正：音量纸条初版被 VBox 拉满整行，像一条大色块；改为 `SIZE_SHRINK_CENTER` + 150×30 小纸条，图标 + 80px 滑块居中，不再占满播放卡。Android 上重打包复测通过。
- 音乐搜索手机端从 100 首单页改为连续翻 3 页、边翻边刷新去重；每行标来源「酷我 / 本地」，长歌名继续单行省略，不横向撑破。
- 已按用户“生成好了你打包”导出 v4.1 APK：versionCode 5 / 4.1.0，包名与签名不变，`build/niuniu.apk` 116,552,574 bytes，SHA256 `BB848A4588495B2C25C40014CB055C80FCF9FCC5905184CBFFDA20FC83A06ABF`；交付副本 `build/牛牛伴生版_成长版_v4.1.apk`。
- 覆盖安装实测数据保留：升级前 `affection.json` md5 `99425d3f...`、好感 145 / 牛牛币 278 / 四轴 lively49 curious50 foodie50 clingy53、gallery 2 / diary 2 / stickers 13；`adb install -r` 后 versionCode 5 生效，好感仍 145、币仍 278、四轴不变，gallery/diary/stickers 仍 2/2/13，`pet.cfg` md5 不变；`growth.json` 首次生成。`android:hasFragileUserData=true` 已写入 manifest。
- 代码规模：60 个 GDScript / 21,305 物理行 / 18,613 有效；`scripts/mobile/` 11 文件 / 6,600 行 / 5,760 有效；`mobile_ui.gd` 4,236 行；新增 `growth.gd` 663 行、`food_db.gd` 93 行。
- 本轮桌面截图：`v6_home_growth.png`、`v6_profile_growth3.png`、`v7_shop_final.png`、`v6_music_new.png`、`v6_music_search.png`、`v6_growth_report.png`、`v9_shop_icons_attrs3.png`。

### 2026-12-07 v4 手机点击巡检收口：自动日记 / 详情偏移 / 返回栈 / 频率控件

- 自动日记根因：`ProactiveEngine._ready()` 把 `DiaryTimer` 设为 `autostart = true`，而 `mobile_ui._stop_auto_diary()` 在 `MobileUI._ready()` 触发时 `host` 还是 null，停表逻辑直接 return；所以声称“手动生成”后，启动 5 分钟仍会自动写一篇。修复：手机工程 `diary_timer.autostart = false`，保留 `request_diary_now()` 手动入口。实测 14:24 启动、14:34 检查，`data/diary/2026-12-07.md` 的 mtime 仍停在旧的 11:36，没有新增日记。
- 日记详情偏移根因：`_modal_panel()` 只用 `anchor 0.5 + offset ±w/2`，面板实际宽度收缩后仍贴着右锚点，右侧留白正常、左侧被推到屏幕中间。修复：改全屏 `CenterContainer` 居中 + 面板 `SHRINK_CENTER`，460×520 纸卡左右留白对称；关闭 X 随纸卡右上角一起居中。截图 `v5_fix_detail.png` 确认。
- 返回栈根因：`_gallery_look()` 在“让牛牛看看”时执行 `page_stack.clear()` 再 `open_page("chat", true)`，把“我的 → 图片收藏”的来源栈直接清掉，聊天返回只能掉回主页。修复：保留 `page_stack`，正常 `open_page("chat")`。另外 Android 一次硬件返回会被派发两次，补 450ms 返回去重，避免“聊天 → 图库 → 我的 → 主页”连退。实测顶栏/硬件返回均先回图片收藏、再回我的；截图 `v5_nav6_back.png`、`v5_nav7_profile.png`、`v5_final2_hw_back.png`。
- 设置里的“主动找我的频率”从三块大圆角按钮改成单轨道三段胶囊：浅色轨道 + 选中陶土色小胶囊，减少老式 Radio 感；`偶尔 / 正常 / 频繁` 点击后写入 `affection.json`，实测切到「频繁」后 `poke_freq = often` 持久化。
- 模型调用日志的响应行补最近一次同 kind 请求的模型名，避免再出现「响应 HTTP 200 · ?」；旧日志行保持原样。
- 点击巡检覆盖：主页三 Tab、我的三轴/四轴、小卖部投喂、签到、成就、牛牛日记、记录页日记/表情 Tab、日记详情关闭、表情大图预览/删除、图片收藏 2 张缩略图、大图预览、让牛牛看看、音乐搜「周杰伦」100 首→去重 86 首、播放页来源「酷我」、40+ 字长标题省略、聊天 AI 回复无隐藏标记、清 cache/force-stop/覆盖安装后数据保留。未发现新的崩溃或数据丢失。
- 代码规模：58 个 GDScript / 19,879 物理行 / 17,362 有效；`scripts/mobile/` 9 文件 / 5,211 行 / 4,541 有效；`mobile_ui.gd` 3,638 行。
- APK：`build/niuniu.apk` 115,262,450 bytes，SHA256 `0482573976868E1B928712DAF70446B1756CEBB9593DEAF243576E64C92F722A`；交付副本同 hash。

### 2026-12-07 v4 手机音乐与亲密值：来源/搜全/长标题/AI 动态状态/持久化

- 音乐搜索结果每条前面加独立来源标签「酷我 / 本地」；手机端一次拉酷我 100 首，合并去重后铺满滚动区，不再只显示前 8 条。实测「周杰伦」返回酷我 100 首、去重 86 首，状态行同步显示数量；列表滚动、来源标签和播放页来源均正常。
- Android 不再把 B 站音源混进手机搜索结果：B 站 `m4s` 在手机上需要桌面版 ffmpeg 转码，旧列表里会出现“点了放不出”；手机版改为只收能直接播放的酷我（桌面预览仍保留 B 站合并逻辑）。同时清掉酷我返回的 `\&`、`\u0026` 和 B 站标题里的 HTML 标签/私有区方框字符。
- 播放页和迷你播放器的歌名/歌手 Label 补 `clip_text` + `text_overrun_behavior = ELLIPSIS` + 横向 `EXPAND_FILL` 且最小宽度归 0；本地曲库列表也改为全量显示。用 40+ 字长标题实测，标题单行省略，不再把纸卡横向撑破或遮住时间/来源。
- 亲密值/心情/饱腹/四轴改为 AI 动态判断：`Affection.chat_prompt()` 把当前数值和【隐藏状态协议】交给模型，模型在回复末尾追加 `[[NU_STATE]]{...}[[/NU_STATE]]`；`apply_ai_state()` 解析并剥离标记，`register_chat()` 不再固定每聊一句 `+5`，按 AI 给出的 aff -8..+8、mood -6..+6、sat -2..+2、四轴 -3..+3 结算。实测「今天很累求抱抱」AI 返回 `aff +4 / mood +2 / lively -1 / clingy +3`，正文不显示标记。
- 状态持久化：主档 `user://data/affection.json` + 备份 `affection.backup.json` 双写，主档损坏自动读备份；`NOTIFICATION_APPLICATION_PAUSED` / 关闭时立即 save。Android 实际路径为 App 私有 `/data/user/0/com.niuniu.companion/files/data/`（不是 cache）；实测 `rm -rf cache`、force-stop、覆盖安装后好感 105、活泼 49、黏人 53 全部保留。
- 代码规模：58 个 GDScript / 19,829 物理行 / 17,324 有效；`scripts/mobile/` 9 文件 / 5,170 行 / 4,509 有效；`mobile_ui.gd` 3,597 行。
- APK：`build/niuniu.apk` 115,258,354 bytes，SHA256 `9B76BE35C3A545E97E50236B2F2DABD069A6BF45B280E453760C8ECE1992E79C`；交付副本同 hash。
- 验收截图：`F:\桌宠开发记录\v5_final_build_search.png`（100 首 + 酷我来源）、`v5_final_playing.png`（播放页显示来源）、`v5_long_title_player3.png`（40+ 字长标题省略不撑破）、`v5_chat_state_test.png`（AI 聊天回复无隐藏标记）、`v5_after_cache_profile.png`（清缓存后好感/四轴仍在）。

### 2026-12-07 v4 手机三项收口：日记详情 / 完整表情 / 随时心里话

- 日记详情弹窗从 `PRESET_CENTER` + 直接设 `custom_minimum_size` 的半屏偏移布局，改成全屏暗色遮罩 + 屏幕居中 460×520 纸卡；关闭 X 从通栏 VBox 顶部移到纸卡右上角圆形按钮，点遮罩外侧也能关。MuMu 截图确认不再向右溢出。
- 表情包「只有裙子」根因不是缩略图裁切，而是 `ai_logic._generate_image()` 在 `sticker_mode` 下明确追加「画面中不要出现人物」；已改为「只画一个完整主体、人物画半身（头顶到腰/膝盖）、不要只画服装/裙子/局部」，并保留「全身/full body」显式请求。`sticker_prompts.NEGATIVE` 同步去掉「不要人物」。MuMu 实测「cute jk anime girl」生成半身 JK 人物，不再是单条裙子。
- 表情缩略图网格补 `size_flags_horizontal = EXPAND_FILL` + `clip_contents`，缩略图改为跟随格子尺寸的等比适配；原来按钮宽度被压到 0、图片溢出邻格，截图里的白色竖条和跨格大图消失。实测 6 张表情 3 列对齐。大图预览补「删除这张表情」，旧裙子/空白表情可直接清掉；预览关闭 X 也从通栏条改成右上角圆形按钮。
- 日记不再强制日更：`setup()` 移除 `make_diary.ensure_today()`，新增 `_stop_auto_diary()` 停掉 `ProactiveEngine.diary_timer`；保留手动「写一篇」的 `request_diary_now()`。同一天的长日记在记录页与日记页都只显示最新一篇，旧本地模板不再和 AI 日记并排出现。
- 记录页头新增「写心里话」；`niuniu_diary.write_heart()` 以 `heart_<timestamp>.json` 落盘，可一天多条、即时显示；保存后自动切回日记 Tab。弹窗为居中纸卡 + 多行输入 + 取消/写下，实测写入、列表展示、返回均正常。
- 手动 AI 日记提示词改为「只写今天最想留下的一件小事或一句心里话，不要面面俱到」，避免 120–260 字日常流水账。
- 代码规模：58 个 GDScript / 19,597 物理行 / 17,121 有效；`scripts/mobile/` 9 文件 / 4,968 行 / 4,330 有效；`mobile_ui.gd` 3,471 行。
- APK：`build/niuniu.apk` 115,254,258 bytes，SHA256 `3C11647ABE1DB759120ED059FAC4600175D7A5D0AEB7A0A4E1D31E08F9A61004`；交付副本同 hash。
- 验收截图：`F:\桌宠开发记录\v4final_records.png`（每日去重）、`v4final_detail.png` / `v4final_detail_closed2.png`（居中详情与遮罩关闭）、`v4final_sticker_halfbody.png`（半身 JK + 3 列缩略图）、`v4final_sticker_preview_delete.png`（右上角关闭 + 删除旧表情）、`v4final_heart_dialog.png`（写心里话）。

### 2026-12-07 v4 手机交互收口：直传相图 / 返回栈 / 频率 pills / 调用日志

- 聊天输入条图片按钮不再先跳「图片收藏」，改为直接打开原生文件选择器；`current_dir` 指向 `Pictures`，MuMu 实测直接看到相册缩略图，选图后自动回到聊天并显示“已选择一张图 · 发送给牛牛看看”。
- 图片收藏右上角由无字 `+` 改成「从相册 +」；空态文案同步改成点右上角从相册选；`_on_gallery_file` 在 `gallery_mode=="chat"` 时直接带图回聊天，不再中转收藏页。
- 首页思考卡左上折角/小阴影：`_add_fold` 不再用 PanelContainer 子节点（会被容器强行铺到左上），改成卡片右上角 `draw_colored_polygon` + `resized` 重绘；同时移除思考卡的折角调用，截图确认阴影消失。
- 返回栈：新增 `page_stack`，`open_page(key, from_back)` 记录来源页；`close_page()` 先回上一页，栈空才回主页；底部三 Tab 与 `_go_home()` 清空栈。实测聊天→图库→返回聊天、我的→签到→返回我的、我的→主页、硬件返回主页均正常。
- 设置里的原生 `OptionButton` 频率下拉改成纸片 segmented pills「偶尔 / 正常 / 频繁」，选中项陶土色实心；`_sync_poke_freq_buttons()` 持久化并同步。
- 模型调用日志：`host.model_log_lab = set_log` 之前漏赋值，`_refresh_model_log()` 直接 return，页面只剩静态灰字；补上赋值并移除覆盖文本，`set_log.bbcode_enabled = true`，MuMu 实测显示真实请求/响应/回退记录。
- 代码规模：58 个 GDScript / 19,378 物理行 / 16,917 有效；`scripts/mobile/` 9 文件 / 4,754 行 / 4,130 有效；`mobile_ui.gd` 3,281 行。
- APK：`build/niuniu.apk` 115,246,066 bytes，SHA256 `9322E8C42815A1FE5596852066A1BAA80C13CF8DA75DB10ABBE0320EB1AB767C`；交付副本同 hash。

### 2026-12-07 v4「折纸牛牛」全量重构 + 手作店/亲密值/主动找/牛牛日记

- 视觉方向从用户否决的 v3 青绿+暖杏玻璃，整体改为纸艺：米白纸底、纸片卡、折痕、纸胶带、纸影 12–18% alpha；底部导航改悬浮胶囊三 Tab；App 图标、adaptive icon、splash、6 个食物图标全部换成纸艺 PNG。
- `scripts/mobile/mobile_ui.gd` 3,230 行，重写为纸艺页面层：首页 / 聊天 / 记录 / 我的 / 音乐 / 小卖部 / 签到 / 成就 / 牛牛日记 / 图片收藏 / 大图预览 / Toast / 主动找横幅。
- 新增手机模块：`affection.gd`（三轴 + 牛牛币 + 签到 + 20 成就 + 四价值观演化）、`shop.gd`（6 商品 + 每日上限 + feed_log）、`poke.gd`（主动找调度）、`niuniu_diary.gd`（牛牛第一人称日记）、`gallery.gd`（图片收藏/转表情）、`sticker_prompts.gd`、`character_tiers.gd`。
- 3D 修正：`app_misc.gd` 手机 albedo 保留 2048、关闭 normal、roughness 0.74、rim 0.36；`anim_logic.gd` sun 0.92 / fill 0.52/0.38 / ambient 0.48 / exposure 1.24；手机跳过桌面相机每帧回拉，首页取景 3.05、y=-0.21，全身完整露出。手机纹理改 `TEXTURE_FILTER_LINEAR`，明显压掉白色身体上的黑点/噪点。
- 聊天修复：手机 UI 不走桌面 `chat_ui`，`host.http` 原本是 null，导致 `HTTPRequest.request` 返回 null、误报“请求发不出去”；`chat_logic.gd` 现在在请求前兜底创建 `HTTPRequest` 并连接 `_on_chat_done`。MuMu 实测 Agnes 回复成功。
- 聊天图片修复：`_texture()` 支持 `user://` 外的绝对图片路径；相册 SAF 返回的 `content://` 文件名不再写成 `primary%3A...`，收藏统一命名 `gallery_<timestamp>.png`；选图后输入条自动从 -78 抬到 -138，图片标签改“已选择一张图 · 发送给牛牛看看”。
- 图库大图预览修复：全屏遮罩会盖住收藏动作条，现在在遮罩内再放一排「让牛牛看看 / 做成表情 / 删除」，并正确关闭遮罩。
- 签到修复：签到后按钮变「今日已签到」并禁用；签到格 62×48，日期数字不再被 check 图标盖住。
- 音乐修复：浅纸底、播放器/搜索/结果全部纸卡；结果卡高度修复；实测搜索「牛牛喜欢」30 首并播放《还是想你》。
- 小卖部卡片宽度从 0 改 220，滚动区 500 高，2 列 3 行可见；商品 PNG 在 Godot 重新导入后白底消失；投喂后余额/次数/记录刷新，成就奖励可能抵消单次扣币。
- API Key 自动填充：`assets/default_keys.cfg` seed 到 `user://data/pet.cfg`；只在本地 cfg 值非空时覆盖 seed，避免空 cfg 把 Agnes Key 清掉；`include_filter` 已把 cfg 打进 APK，zip 内确认 `assets/assets/default_keys.cfg`。
- 打包：`project.godot` 指向 `assets/paper/app_icon.png` / `splash.png`；启动不出现 Godot 4 logo；版本 code 4 / name 4.0.0；新增 `POST_NOTIFICATIONS` 权限声明。
- 该轮 APK：115,246,066 bytes，SHA256 `9208CBB6AC23F3484CB2D0813C44828260882367048C20F407DF6714CDC66ED5`；MuMu 安装、首页、聊天回复、图库选图/预览、商店投喂、签到、音乐搜索/播放均实测。
- 2026-12-07 追加：眼皮贴片从睡眠 1.10×1.00 缩到手机 0.64×0.56；桌面窗口因为取景更近，单独用 1.08×0.88，避免手机和桌面共用一套像素尺寸。
- 2026-12-07 追加：手机拖拽转身限制从 ±0.9 弧度放开到 ±0.98π，实测能转到正后方；松手仍回正。
- 2026-12-07 追加：眼皮是 CanvasLayer 屏幕空间贴片，不参与 3D 深度遮挡；转到侧面/背面时按眼睛朝向点积隐藏，背对镜头不再凭空眨眼。
- 2026-12-07 追加：聊天输入框光标原来用默认浅色，在米白输入框上等于隐形；`_line_edit()` 统一改成深橙色常亮光标，并补了 selection 颜色，聊天/设置/音乐/表情搜索共用。
- 2026-12-07 追加：手机端 `_open_chat()` 直接转到 Paper 聊天页，`setup()` 和 `open_page("chat")` 也强制隐藏桌面 `chat_win`；修掉 Android 上只剩顶部一个 X 的深色旧聊天窗。
- 2026-12-07 追加：手机提示词改为「手机伴生版能力」，明确没有「干活模式」和「干」按钮，不再让主人切旧模式；生图走本地意图识别。
- 2026-12-07 追加：`_is_draw_command` / `_draw_prompt_of` 支持「牛牛给我生成一个动漫小姐姐」「画一座山」「来一张猫咪的图」等自然说法，不再被当成普通聊天拒掉。
- 2026-12-07 追加：PC 桌面灯光同步手机端的 sun 0.85 / fill 0.46/0.33 / ambient 0.40 / exposure 1.12，并把日夜最低亮度抬到 0.96，不再凌晨变灰牛。
- 2026-12-07 追加：牛牛亮度从 sun 0.92 / fill 0.52/0.38 / ambient 0.48 / exposure 1.24 降到 0.85 / 0.46/0.33 / 0.40 / 1.12，albedo 由 1.04 降到 0.99；不是模拟器单独偏色，是上一轮手机灯光调得过高。
- 2026-12-07 追加：音乐页所有 `ScrollContainer` 关闭横向滚动、隐藏纵向滚动条；结果/队列/本地按钮开启 `clip_text + 省略号`，长歌名不再把页面撑宽，不需要左右滑。
- 新增截图：`F:\桌宠开发记录\mumu_v4_home4.png`、`mumu_v4_chat_reply4.png`、`mumu_v4_profile3.png`、`mumu_v4_shop9.png`、`mumu_v4_signin5.png`、`mumu_v4_music_search.png`、`mumu_v4_music_play3.png`、`mumu_v4_gallery_thumb.png`、`mumu_v4_gallery_preview2.png`、`mumu_v4_chat_pic2.png`、`mumu_v4_launcher.png`。

### 2026-12-07 Liquid Glass 二次迭代 + 3D 毛发/亮度修正

- `scripts/mobile/mobile_ui.gd` 从 2,161 行增到 2,261 行 / 2,018 有效代码；新增 `_glass_style` / `_glass_panel` / `_glass_button_style`、`_soft_orb` + CanvasItem 径向光晕 shader，避免 GradientTexture2D 矩形截边产生硬缝。
- 视觉 token 改为中性暖白 `#F1F1EC` / 纸白 `#F6F2EA`、深墨 `#1C2A25`、青绿 `#1B8874`；卡片/按钮改为 0.60–0.70 alpha 半透明白 + `GLASS_BORDER` 高光边；默认内容卡半径 26，导航胶囊半径 34，阴影 24，按用户要求保持 0.65 左右透明度与 24–32 阴影级别。
- 底部导航从 18px 近全宽白条改为左右 26px 内缩、34 圆角悬浮胶囊；激活项用青绿半透明 pill + 深青图标/文字；首页 quick actions 与聊天输入条同步玻璃化。
- 首页保留 3D 牛牛视觉中心；主按钮为实心青绿，其余为玻璃 pill；Toast 改 0.92 白玻璃胶囊；首页喂食/爱心效果复测通过。
- 聊天页：输入条改为 0.82 白玻璃 + 28 圆角/18 阴影，输入框聚焦改成青绿描边；聊天气泡改为用户 0.90 青绿玻璃、牛牛 0.80 白玻璃 + 1px 高光边 + 柔和投影。
- 记录页：Tab 轨道改玻璃胶囊；单篇日记改为玻璃纸卡（日期列+正文+签名），表情包卡同步玻璃化。
- 我的页：AI / 音乐 / 外观 / 隐私四组卡分别使用低饱和青绿、暖杏、浅紫、中性玻璃 tint；头像、心情条、API 子卡、保存按钮同步换材质，不再整页纯白卡片。
- 音乐页：专辑封面加大圆角/白色高光边/28 阴影；新增深色玻璃播放 deck，包住歌名、进度、播放控制与音量；搜索与推荐 chips 保留。
- 陪伴空间：顶部心情胶囊、底部动作 dock 改玻璃/胶囊，圆形动作按钮改半透明高光；相机放大与点牛互动未改。
- `scripts/core/app_misc.gd`：移动端纹理过滤从线性 mipmap 改为各向异性；albedo 4096 原图保留 2048（桌面仍 512），normal 1024；重新打开法线、normal_scale 0.55、rim 0.30、roughness 0.86，并轻微提亮 albedo。
- `scripts/model/anim_logic.gd`：`_soft_fur_texture` 改 LANCZOS 降采样；Sun 能量 0.5→0.78、补光 0.25/0.15→0.46/0.30、环境光 0.18→0.34、exposure 1.0→1.1；移动端 `_apply_light` 增加 0.88 亮度下限，夜间不再把牛牛压灰。
- 重新导出并安装 MuMu：APK 102,993,898 bytes，SHA256 `12C6E8F3F713C3DC6FFCDA48C28F750A4FFC934CC0C1200790C929D82EED20A0`；首页、我的（含 API 展开）、记录空态、聊天输入聚焦、音乐播放器、陪伴空间、喂食 Toast 截图通过；另测 1080×2400 比例无溢出。
- 新增截图：`F:\桌宠开发记录\v3_final_home.png`、`v3_final_profile.png`、`v3_glass_records.png`、`v3_glass_chat.png`、`v3_glass_music.png`、`v3_glass_companion.png`、`v3_final_toast.png`、`v3_glass_api.png`、`v3_tall_home.png`。
- 仍未在真机验证真实软键盘高度、挖孔屏安全区、带 Key 的日记/聊天/表情/日志端到端；手机端仍不包含 Windows-MCP/Pond/Python 桥/键鼠控制。

### 2026-12-07 移动端 UI 全量重构（新 UI）

- 删除旧五 Tab（聊天/日记/表情/音乐/设置）的粉色奶油卡片界面，重写 `scripts/mobile/mobile_ui.gd` 为约 2,161 行页面层。
- 新增 `scripts/mobile/ui_icon.gd` 矢量线性图标库：home/chat/record/user/heart/settings/search/play/pause/back/send/music/sparkle/hand/leaf/moon/plus/more/chevron/mic/bell/lock/arrow/close。
- 新视觉体系：暖白 `#F7F4EE`、纸白 `#FFFDF9`、深墨 `#1C2A25`、青绿 `#1B8874`、浅青 `#E0F1EB`、暖杏 `#E9A26F`、分隔线 `#E5E0D6`；不再满屏圆角卡片，聊天/记录/我的/音乐使用独立布局。
- 首页改为 3D 牛牛主视觉：顶部问候、第 N 天、心情；中间完整模型；底部主按钮+快捷动作；有音乐时显示迷你播放器；底部四 Tab。
- 新增陪伴空间：透明覆盖层、3D 牛牛全屏、心情胶囊、四个圆形动作；相机从 2.05 过渡到 1.72，不销毁/重建 3D 场景。
- 聊天页重做：固定返回/记录入口、牛牛头像、用户 teal 气泡、牛牛白底描边气泡、图片/贴纸卡片、固定输入区；手机字号 17、最大宽 372。
- 记录页重做：日记/表情包分段、时间轴、阅读行距、2 列表情网格、写一篇/刷新/生成；修复 Tab 与“写一篇”重叠。
- 我的页重做：头像/在线/陪伴天数/心情；AI 伙伴卡；可折叠 API 配置拆成 DeepSeek 与 Agnes 两张子卡；音乐与音量；外观；隐私；模型日志。
- 音乐页重做：深色独立全屏、渐变封面、歌名/歌手、进度、播放/上下首、音量、搜索、牛牛推荐 chips；无音轨隐藏进度条。
- 统一 `_thin_scroll` 细滚动条、按钮 normal/hover/pressed/disabled 状态、页面 0.20s 淡入转场、底部 Toast 改为顶部下方白色胶囊（避免遮挡操作按钮）。
- 修复 Android 返回键：`quit_on_go_back=false`，`NOTIFICATION_WM_GO_BACK_REQUEST` 处理；聊天/我的/记录/音乐/陪伴空间按返回回上一层，首页返回退出。
- 修复移动端软键盘：`DisplayServer.virtual_keyboard_get_height()` 动态抬高输入区；打开聊天不再自动抢焦点。
- 修复首页/陪伴页/我的页心情文案不一致，统一由 `_mood_text()` 按好感度输出。
- 修复 API 入口点击：由带子节点的空 Button 改为直接文本 Button，点击区域稳定。
- 修复记录页 Tab 背景高度与写日记条重叠：Tab 容器改为 52 高、内容边距 5/6，内容页下移。
- 修复音乐页空态进度条被误认为满格：按 `cur_title` 与时长双重判断，无音轨时隐藏进度。
- 新增 `--mobile-open` / `--mobile-shot` 桌面截图参数；截图后退出，Android 自动跳过。
- 重新导出、签名、安装到 MuMu 联调：首页、聊天、记录、我的、API 展开、音乐、陪伴空间、喂食 Toast、返回键均实测通过。

### 2026-12-06 从 PC 工程拆出独立 Android 伴生版

- 新建 `F:\牛牛手机版`，复制 PC 的模型、贴图、字体、音频、核心脚本和 UI 资源；PC 工程保留桌面版，不把手机页面塞回 PC。
- 手机版 `project.godot` 改为 540×960 竖屏、GL Compatibility、非透明、非置顶、非无边框。
- `scripts/core/lifecycle.gd` 增加移动端生命周期：跳过 Windows 窗口、单例、MCP、桌面 UI、相机按宽度适配竖屏。
- 修复 Android 模板默认没有 `INTERNET` 权限导致聊天“网络没通（3）”：在 `export_presets.cfg` 显式加 `permissions/internet=true` 与 `access_network_state=true`。
- 修复手机日记读不到刚聊过的内容：`_recent_chat_text` 同时读 `content` 与 `text`，读不到再回退磁盘。
- 修复手机聊天气泡在 540 宽下溢出：移动端字号 21、最大宽 340；新 UI 进一步改为 17/372。
- 修复手机日记全文塞进聊天气泡导致超高：移动端聊天只提示“日记写好啦，去「日记」页看全文。”
- 表情包生成由固定 35 秒刷新改为每 12 秒自动刷新，最多约 108 秒。
- 生成并实测旧版 `build/牛牛伴生版_1.0.0.apk`；MuMu 安装启动、聊天、日记、表情、音乐、设置日志均通过。

### 2026-12-06 PC 端只做解析修复

- PC 工程 `scripts/core/lifecycle.gd` 的移动端相机常量由不存在的 `Camera3D.KEEP_ASPECT_WIDTH` 改为 `Camera3D.KEEP_WIDTH`；避免 PC 启动时脚本解析失败。
- PC 桌面逻辑、MCP、Pond、聊天/日记功能未重写；手机端改动全部落在 `F:\牛牛手机版`。

