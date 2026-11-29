# RCD 空间转向 · 修改清单

日期：2026-11-29
基线：`master @ 6532fd1`（未提交）
门禁：`python tools/verify_all.py --baseline 2509` → **Python 31 + Godot 2,510 条断言全过**，stderr 噪声 1，exit 0

---

## 一、文件与原因

| 文件 | 改了什么 | 为什么 |
|---|---|---|
| `scripts/relay/relay_run.gd` | 新增 `_write_off()`；`_death_line(-1)`；PLAY 阶段 `X` 键；`_settle_sheet` 的 `clean` 改看 `cuts_used`；账单行去掉死亡扣分 | 让 DIE 成为动词；把死亡从评分里摘出去 |
| `scripts/relay/relay_rules.gd` | `SCORE_DEATH` 由 `-80` 改为 `0`，注释改为「死亡是统计与动词」 | 无限死亡必须真的成立 |
| `scripts/relay/craft.gd` | 重写 `shoot()`：不再读死亡；加成只看剩余资源；分档改看剩余单位；新增 `bonus_cap()` | 成片质量不再惩罚死亡 |
| `scripts/relay/gap_map.gd` | 新增。四类缺口（seam/edge/door/pocket）、`gaps_for()`、`flip()`、`world()`、`contains()` | 把空间拓扑从几何里拿出来，翻景变成可复用的变换 |
| `scripts/relay/relay_rooms.gd` | 记录每棚 `kind/hand`；新增 `gaps(i)` / `all_gaps()` | 让运行时能问到「这棚有哪些缺口」 |
| `scripts/relay/out_of_frame.gd` | 出画点改为「离玩家最近的外部缺口」；侧视机位按缺口所在侧翻转 | 安全网跟随玩家位置，不再统一送回场务门 |
| `scripts/ui/title_screen.gd` | 底部操作提示加入 `X 报废` | 标题页就要说明 DIE 是动词 |
| `tests/test_write_off.gd` | 新增 15 条断言 | 一次死亡、不扣 CUT、布景确实转、可连续使用 |
| `tests/test_gap_map.gd` | 新增 31 条断言 | 缺口数量/宽度/朝向、翻景对合、世界坐标 |
| `tests/test_craft.gd` | 改写为「死亡不影响 bonus/tier/文案」 | 固定新规则 |
| `tests/test_toy_score.gd` | 「两次死亡不扣分」 | 同上 |
| `tests/test_out_of_frame.gd` | 新增「出画后人在甲板外」 | 出画点不再固定在门口 |
| `tests/test_no_softlock.gd` | 回程方向改为「朝甲板走」，不再固定朝北 | 出画可能在任一侧，安全网仍须成立 |
| `tests/run_all.gd` / `tests/only.gd` | 注册 `write_off`、`gap_map`、`out_of_frame` | 新模块进入统一门禁 |

## 二、真窗口验证

1. 按 `X`：场记板弹出「你主动报废了这一条。布景转过去了。」；`deaths 0→1`、`cuts 3→3`、`turned 0→1`、玩家 `(0,0.05,0)→(9,0.05,0)`、`frozen=false`。
2. 强制出画：玩家被放到最近缺口外——第 0 棚左端 `local (-1.6, 0.05, 0)`，侧视机位 `z=-13.5`，HUD 文案「OUT OF FRAME / 循声走回布景」。
3. 截图存在会话临时目录，未写入仓库。

## 三、明确没做的

1. **THE WRONG SIDE 灰盒地图**（阶段 D）没有做。它需要新的地图编排与关卡脚本，不是一次改动能完成的。
2. 两条解法的**录屏**（阶段 E）没有做。
3. **Ghost 过缺口 / 翻景共存**的专项测试没有做。
4. 外部状态的 HUD 读数、走远后的软锁保护没有做。
5. 难度选择没有按任务书隐藏；只把死亡从评分里摘掉，没有动难度入口。

## 四、下一步建议顺序

1. `outside` 状态：离开甲板 0.6 s 显示读数、相机拉远、不惩罚。
2. 缺口配对与外部软锁保护：离所有甲板超过 35 m、持续 4 s，送回最近缺口。
3. THE WRONG SIDE 灰盒：3 个缺口、两条路线（绕行 / 翻景）、一个 Ghost 谜题。
4. Ghost 过缺口测试 + 翻景共存测试。
5. 录屏与真人试玩。

---

*所有数字来自本次真实执行；未提交、未推送、未上传。*
