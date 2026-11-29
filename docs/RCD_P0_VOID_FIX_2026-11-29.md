# RCD P0 · 虚空出生修复与重打包

日期：2026-11-29 22:20–22:55
基线：`master @ 6532fd1` + 本工作区未提交的空间系统改动
门禁：Python 31 + Godot 2,521 条断言，exit 0

---

## 1. 结论先说

1. **当前 HEAD 里不存在“12 关 → 大型地图 → 场景切换”这条流程。** 全仓只有三处场景切换：标题→主线、主线→标题、lot 重载。主线跑完是结算页，不换场景。
2. 我用真窗口把整条主线驱动了一遍：**7 个教学棚 + 16 个主线棚 = 23 次建棚，每次出生都在甲板上，最后正常进入 DONE/结算**，没有虚空。
3. 但确实找到并修掉了一条**真实可复现的虚空出生路径**：读档时 `_apply_run` 直接采用存档里的 `at.x/z`，不校验它是否还落在重建后的布景里。旧版本/改版后的存档、写坏的存档、或房间类型变化的存档，会把玩家直接放进空地。
4. 修复：新增 `RelayRooms.deck_clamp()`，读档出生点和 MARK 还原都先夹到甲板上。新增 11 条断言，全量门禁 2,521 条通过。
5. 新包已导出并实际启动；从 zip 解压出来的 exe 能进标题、能读档、读坏档会落在甲板上。

---

## 2. 复现记录

### 2.1 真窗口整条主线

用 9090 驾驶舱驱动（`_finish_leg` + `_pick_card`），每一步记录 `sets / leg / phase / room_at / 局部坐标 / 是否在甲板`。

结果：

1. 第 0–22 棚全部 `deck: true`。
2. 第 22 棚结束后 `phase: 3 (DONE)`，`sets: 23`，玩家仍在甲板 `(0, 0.05, 0)`。
3. 没有任何一次出生落在 `|z| > 3` 或 `x < 0 / x > 棚长` 的位置。

### 2.2 能复现的虚空路径

构造一个 **12 棚的旧存档**，把 `at` 写成 `x = 9999`（模拟旧版本/损坏坐标），从标题点“继续这一卷”。

旧逻辑：`spawn.x = 9999` → 玩家被传到世界尽头，脚下没有任何甲板。
新逻辑：`deck_clamp` 把坐标夹到最后一棚的甲板内（`x ≈ 8.55, z = 0, y = 0.05`）。

自动化断言：`tests/test_transition_guard.gd` 的
`an out-of-world save anchor lands on a deck, not in the dark`。

---

## 3. 根因

`scripts/relay/relay_run.gd#_ready()`：

```gdscript
var spawn: Vector3 = (segments.back() as Dictionary).start
if not _resume_at.is_empty():
    spawn.x = float(_resume_at.get("x", spawn.x))
    spawn.z = float(_resume_at.get("z", spawn.z))
    ...
player.teleport(spawn, ...)
```

存档只保证“这是上次站过的点”，不保证“这次重建后这里还有地板”。房间序列由 `segments` 重建，房间类型（普通 9 m / 灯架 26 m）和朝向都可能与写档时不同；`at.x` 一旦越过新房间的甲板，出生点就是虚空。

同一问题存在于 `_restore(i)`：MARK 的世界坐标来自旧 track / 旧存档，直接 `teleport` 也会把玩家送到甲板外。

---

## 4. 修复

1. `RelayRooms.deck_clamp(world_pos, margin)`：按 `room_at` 找到所属棚，把点换算到棚局部坐标，按普通棚 9×6 / 灯架 26×22 分别夹紧 x/z，y 归到甲板高度。
2. `relay_run._ready()` 的读档出生点：`spawn = $Rooms.deck_clamp(spawn)`。
3. `relay_run._restore()`：`player.teleport($Rooms.deck_clamp(_clear_spot(p.pos)), p.facing)`。
4. 新增 `tests/test_transition_guard.gd`（11 条）：纯夹紧测试 + 真实场景加载坏档测试。

没有删除 12 关、没有跳过地图、没有加隐形墙、没有禁用场景切换。

---

## 5. 测试

1. `python tools/verify_all.py --baseline 2510`
2. 结果：**Python 31 项 + Godot 2,521 条断言全过**，`stderr_noise: 1`（预算 1），`exit 0`，54.7 s。
3. 新增断言 11 条（2,510 → 2,521）。

---

## 6. 新构建

命令：`python tools/make_release.py --tag p0-hotfix --skip-web`

| 产物 | 路径 | 大小 | SHA256 |
|---|---|---|---|
| exe | `builds/RCD-p0-hotfix-6532fd1.exe` | 105,580,480 B | `a32c5895615f1d309500fc82f00aa6036b6db3551d4f854579d4cd6198e7787d` |
| zip | `builds/RCD-p0-hotfix-6532fd1-windows.zip` | 50,684,433 B | `f3a94091ebf2ade34cfabb15412a59cdd332236cdc4c3f1361351e1cca5eb760` |

旧构建全部保留，未覆盖。

---

## 7. 实机验证

1. 把 zip 解压到独立目录，双击 exe：标题正常，中文，保留用户档案（best 16/16）。
2. 写入 12 棚 + `x=9999` 的存档，点“继续这一卷”：进入主线，玩家落在最后一棚甲板上，可见地板与布景，不是虚空。
3. 全量主线（23 棚）在编辑器构建里真窗口驱动到 DONE；导出包无法驱动（发布版按设计剥离了 9090 桥），因此这一项标注为“编辑器真窗口通过，导出包同源代码”。

### 环境备注

本机直接运行 `builds/RCD-p0-hotfix-6532fd1.exe` 时，曾出现 `Could not create directory: user://logs` 后 0xC0000005 崩溃；**同一份字节从 zip 解压到别的目录后可以正常运行**，且旧的 s10 构建在同一路径同样崩溃。判定为本机安全软件/路径规则拦截，不是构建缺陷。若你本机也遇到，先把 exe 解压到 `Downloads` 或桌面再运行。

---

## 8. 尚未解决 / 需要你确认

1. **“12 关后进大地图”不在当前源码里。** 如果你玩的是更早的 12 模块分支（`free-blocking-sets` 工作树，`MODULES := 12`）或那个分支的 exe，请告诉我具体文件名，我再把同一修复移植过去并重打包。
2. 我没有在导出包里完成“13–16 棚手工通关”，因为发布版没有调试桥；这部分是编辑器真窗口验证。
3. 读档出生点的 y 在灯架棚仍取存档值，只做了范围夹紧（0.05–2.55）；如果旧档记的是普通棚高度，会被夹到 0.05，不会虚空。

---

*所有数字来自本次真实执行。构建产物保留，测试文件与文档未提交。*
