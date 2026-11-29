# RCD 终点线热修复 · 2026-11-29

## 1. 现场报告

玩家有时已经站在终点线上，HUD 不推进；继续冲线也不触发，关卡无法推进。

## 2. 根因

两个独立缺陷，都在 `scripts/relay/relay_rooms.gd#crossed_line` 与 `scripts/relay/relay_run.gd` 的调用方式上。

### 2.1 判定带完全落在房间内侧

旧实现：

```gdscript
var reach := 0.45
if returning: return p.x <= reach
return p.x >= LENGTH - reach
```

终点线画在门口平面上（正常棚 `x = 9`，返程 `x = 0`）。判定带是 `x ∈ [8.55, 9]`（返程 `[0, 0.45]`），
而 `RelayRun` 只在 `here == leg_room` 时调用它，`here` 由 `RelayRooms.room_at()` 按世界 x 计算：

```gdscript
for i in range(_starts.size() - 1, 0, -1):
    if world_pos.x >= _starts[i]: return i
```

身体中心一越过门平面，`here` 立刻变成下一条棚的序号（返程则是上一条），`here == leg_room` 为假，
判定整段跳过。

所以：**只要身体中心压在线上或刚过线，判定就再也不会执行**。玩家看到自己站在发亮的线上、
脚下就是那条线，游戏没有任何反应；继续往前走进下一条棚的甲板，离判定带越来越远，
于是"继续冲线也无法触发"。

返程腿最稳定复现：近端门口外面就是上一条棚的甲板，玩家往回走一步就跨过去了。

### 2.2 没有扫掠判定，高速会整段跳过

旧判定只采样当前帧的位置点。判定带只有 0.45 m 深；传送带、滑索、或一帧卡顿后的单帧位移
（`dt` 上限 0.05 s、速度叠加）都可能让身体从带前一步跨到带后，中间没有任何一帧落在带内，
过关就丢了。这不是"范围太小"，而是**采样方式**错了。

## 3. 修复

### `scripts/relay/relay_rooms.gd`

1. `crossed_line()` 改成以门平面为中心的带：
   - 朝行进方向（线后）`LINE_PAST = 1.20`，因为线后的甲板属于下一条棚，必须算"在线上了"；
   - 线前只留一个身体半径 `LINE_REACH = 0.45`，绝不提前触发；
   - 门洞宽度仍然读 `plan["span"]`（普通棚 2.62，"i" 棚 2.1），侧面经过照旧不算。
2. 新增 `crossed_between(from, to, ...)`：对一帧内身体扫过的线段求与门平面的交点，
   交点的高度与 z 都必须在同一窗口内。带外两端、带内交点才算。
3. 新增 `_segment_near()`：吊架棚（终点是一个走道点而不是涂装平面）用点到线段距离判定。
4. 门的位置改读 `plan["entry"] / plan["exit"]`，不再硬编码 `LENGTH`，房间被翻景旋转后仍正确。

### `scripts/relay/relay_run.gd`

1. 每次 `_physics_process` 开头保存上一帧身体位置（`_last_pos`），终点判定同时读点与线段：
   - 传送、读档、MARK 还原、CUT 落点都置 `_last_pos_valid = false`，跳跃永远不会被当成走路。
2. 终点腿不再要求 `here == leg_room`：几何窗口已经保证了"在门洞里、在线上"，房间序号不该参与判定。
3. 一次过关只推进一次：消费到过线时立刻 `_arrival_locked = true`，站在线上不会连续推进。
4. 中间停靠点仍用 `reached()`，没有放宽。

没有扩大门洞、没有让门洞外可过关、没有改关卡数量、没有动计分。

## 4. 回归测试

新增 `tests/test_finish_line.gd`（31 条断言）：

1. 正常过线、站在线上、过线半步、走到门外 2 m 不算。
2. 未到线、侧面经过、门洞边缘（肩宽内/外）、高度超出。
3. 返程近端、返程远端不算。
4. 一帧跨越整段（点采样必漏）由 `crossed_between` 捕获；斜向、侧面斜向、未到平面。
5. 窄门（`i`，2.1 宽、出口偏心）、翻景旋转 90° 后仍然正确。
6. 真实场景里驱动 `_physics_process`：站在线上连续 6 帧只推进一次；一帧跨 1.5 m 只推进一次；
   传送不推进，落在线上推进一次，离开不再推进。

同时修正两条把旧缺陷当成预期的断言：

- `tests/test_transition_guard.gd`：返程线断言原来用错房间（room 1 + 世界坐标 -0.02），改为 room 0。
- `tests/test_relay_link.gd`：把"距返程门口 2 m"作为不回头的测点（原 17.8 是门口内 0.2 m，属于正确过线）。

`tests/only.gd`、`tests/run_all.gd` 注册新模块。

## 5. 测试结果

```
python tools/verify_all.py --baseline 2559
python_ok: true
python_tests: 31
godot_ok: true
assertions: 2559
stderr_noise: 1
text_ok: true
exit 0
```

（修复前 2528 条断言，新增 31 条。）

## 6. 构建

```
python tools/make_release.py --tag Windows-Finish-Line --skip-web
```

| 文件 | 大小 | SHA256 |
| --- | --- | --- |
| `builds/RCD-Windows-Finish-Line-d97cb93.exe` | 105,587,712 B | `ea0273286c391b4728c08ed1434421e7a7c5f9f2ecefc876d55ac73c4ac0ab8b` |
| `builds/RCD-Windows-Finish-Line-d97cb93-windows.zip` | 50,691,508 B | `4a8e787426536153d855f05c3267e34299990c54ffa44b21d946bf6b535a17b9` |

提交：`d97cb93 fix(relay): read the finish line on the tape, not just before it`。

### Web

```
python tools/make_release.py --tag Web-Finish-Line --skip-exe
```

| 文件 | 大小 | SHA256 |
| --- | --- | --- |
| `builds/RCD-Web-Finish-Line-2de214f-web.zip` | 28,639,382 B | `BBED5A74DE38E134055B77891FCC822A09E33B010602A6EDE8FAA2F925B64560` |

文件名里的 hash 是 `2de214f`（发布记录提交），游戏代码仍是 `d97cb93`；Web 导出读的是工作树，两者内容一致。
ZIP 根目录 8 个文件（`index.html`、`index.js`、`index.wasm`、`index.pck` 等），解压即用。

## 7. 导出包实测

ZIP 解压到独立目录，启动 exe，用真实键盘事件驱动（窗口焦点被系统悬浮层占用，改用
`PostMessage` 的 `WM_KEYDOWN/WM_KEYUP` 送达窗口）。

1. 标题页 → 开拍新片 → `SET 01/07 LINE 1/2`。
2. 沿 +X 走到底 → `LINE 2/2`（正向过线成立）。
3. 返程沿 -X 走回近端门口 → `SET 02/07 LINE 1/2`。**这正是现场报告的返程门口场景。**
4. 新棚场景重建成 "l"，两条 Ghost（TAKE 01 / TAKE 02）正常重走。
5. 全程进程存活，无崩溃、无黑屏、无重复推进。

未在导出包覆盖：窄门（"i"）与翻景旋转——它们在第 5 棚之后才会出现，盲打键盘无法可靠绕过布景到达；
这两项由第 4 节的真实场景断言覆盖（含 run 级 `_physics_process` 驱动）。

## 7b. Web 导出包实测

用 `msedge` + Playwright（真实键盘事件，窗口在前台）加载本地 `builds/web`：

1. Godot 4.3 启动，`OpenGL ES 3.0 (WebGL 2.0)`，标题页正常渲染。
2. 回车进片头，`SET 01/07 LINE 1/2`。
3. 绕开布景后走完全程，HUD 从 `LINE 1/2` 前进到 `LINE 2/2`——**浏览器构建里过线判定确实生效**。
4. 控制台无脚本错误、无崩溃；只有一条音频流不可采样的既有警告。
5. 曾把调试打印临时塞进 `relay_run.gd` 单独导出一份诊断包，读到的 `crossed_line` 输入与世界/局部坐标都正确；诊断包用完即弃，发布包仍是干净提交构建。

## 8. itch

参赛包已替换为 `RCD-Windows-Finish-Line-d97cb93-windows.zip`，设为 Windows 平台下载，
上一版 `RCD-Windows-Release-Candidate-6532fd1-windows.zip` 保留但隐藏。简介、AI 披露、更新日志沿用
上一轮内容，未改写。

浏览器构建同样换成 `RCD-Web-Finish-Line-2de214f-web.zip`（upload id `20934601`），勾选“在浏览器中运行”，
“Run game” 按钮的 iframe 已指向 `html-classic.itch.zone/html/20934601/index.html`。
原 `RCD-s10-a6a7b66-web.zip`（`20831850`）取消该勾选，退回成普通下载，留作回滚。

## 9. 尚存问题

1. 导出包未覆盖窄门与翻景旋转（见第 7 节说明）。
2. itch 的 HTML 上传没有“隐藏”开关，取消勾选后旧 Web 包会作为普通下载出现在下载区；要清掉只能删除该上传（本地 `builds/RCD-s10-a6a7b66-web.zip` 有备份）。
2. `OUT` 与 `OFF` 仍共用出画镜头。
3. 旧构建以隐藏而非删除的方式保留在 itch 后台。
