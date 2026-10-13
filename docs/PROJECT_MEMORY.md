# 项目记忆与踩坑手册

工程: E:/桌面/Godot/spirit-beasts
引擎: Godot 4.7.2
名称: 宠物小精灵（草莓熊版）

## 1. 项目定性
完整可玩项目：标题登录、大地图、战斗、图鉴/背包/队伍/仓库、活动、任务引导、自动存档、Android 导出。
续作应增量修改，不要无故重写。

## 2. 架构
| 模块 | 文件 | 职责 |
|------|------|------|
| 状态 | scripts/autoload/game_state.gd | 队伍仓库背包地图存档进战归还任务 |
| 数据 | scripts/autoload/data_db.gd, data/*.json | 种族技能中文贴图 |
| 账号 | scripts/autoload/account_db.gd | 登录注册开发者号 |
| 战斗 | scripts/battle/battle_controller.gd | 指令换宠胜负 |
| 地图 | scripts/world/map_host.gd | 按 map_id 建图出生点 |
| 玩家 | scripts/world/player.gd | 移动；锁定期间不改归还坐标 |
| UI | scripts/ui/*.gd | 各窗口，尺寸对齐背包 |

## 3. 用户硬性规则（摘要）
- 非商用；副标「草莓熊独家赞助」
- 技能进化尽量原作；满级 120
- 图鉴未获得也可看信息（图标变暗）
- 重大交互强制存档
- 野生逃跑必成功；我方战斗用背面贴图+光圈
- UI 金边留白，窗口对齐背包；活动圆钮不挡小地图
- 手机可玩

## 4. 战斗站位（最高频 Bug）
语义:
- win / run / catch -> 进战前地图+像素坐标
- lose 全灭 -> dawn_town 疗愈所 spawn (10,12) 并回血

实现:
1. capture_pre_battle_stand() 写 battle_return_* + lock，并 force_save
2. 这些字段必须进存档 JSON
3. return_to_world(result) 分支 field/whiteout
4. map_host 建图前应用 battle_return_map；field 优先于旧 spawn_cell
5. 战斗中 force_save 禁止用战斗场景坐标覆盖归还点

## 5. 换宠
错误: 自动 first_alive / 轮转下一只。
正确: 面板列出最多 6 只（icon、名、等级、HP），点选出战。

注意:
- 变量名不能有空格（曾用 _party_ compulsory 导致 Parse Error）
- _ready 不要对 null 的 current_scene 取路径（曾原生崩溃）
- 主动换宠后敌方一回合；濒死换宠不额外挨打

## 6. 地图与资源
- 角色条按帧裁切，防整图重影
- 相机 limit 防露地图外
- 精灵图需在 res 内真实文件；目录联接导出 Android 易丢图
- DataDB.load_poke_texture；HD linear / 像素 nearest

## 7. 编辑器环境
| 现象 | 处理 |
|------|------|
| resthumb 无法写入 | 关 Godot，删 %LOCALAPPDATA%/Godot/resthumb-* |
| 热更脚本像没生效 | 项目->重新加载 |
| 中文路径补丁乱码 | Python UTF-8 写盘 |

## 8. 清理政策
可删: 代理临时 _*.py、tools 下一过性 dump/smoke、resthumb 缓存。
不可删: assets/data/scenes/scripts、project.godot、export_presets、文档。

## 9. 续作检查清单
- 野生战胜利是否回原点
- 全灭是否疗愈所
- 换宠是否面板点选
- 进战是否 force_save 站位
- 中文有无漏网英文
- UI 是否又铺满/裁切
