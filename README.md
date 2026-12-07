# roll cut die

![roll cut die](visual/capsule_1920.png)

> **A small isometric roguelike about reshooting the same take — where your last attempt comes back to walk the soundstage in front of you.**

[![Play on itch.io](https://img.shields.io/badge/Play_in_Browser_%2F_Windows-itch.io-FA5C5C?logo=itchdotio&logoColor=white)](https://y22t19053.itch.io/roll-cut-die)
![Engine](https://img.shields.io/badge/Godot-4.3-478CBF?logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript_%2B_Python_Gates-Headless_Verified-2ea44f)

**Live Web & Windows Build:** [https://y22t19053.itch.io/roll-cut-die](https://y22t19053.itch.io/roll-cut-die)  
**Jam Submissions:** [GitHub Game Off 2026](https://itch.io/jam/game-off-2026/rate/5420775) · [Tiny Loop Jam 2026](https://itch.io/jam/tiny-loop-jam-2026/rate/5420775)

---

## Core Premise

You are on a soundstage that gets rebuilt every night. Walk your take from one chalk line to the other while a camera dolly sweeps the floor and a stagehand keeps crossing where he shouldn't. Finish the take and it is recorded. Walk it again and the recording walks back toward you.

Four acts, twelve short sets. A full run takes six to nine minutes and ends with a call sheet showing how far you got.

- **ROLL** is the camera. It swings when you move, banks into your turns, and shifts lighting across acts as the shooting day ends.
- **CUT** is getting out. Press `C` to inspect every mark and footprint from the current run free of charge; spend one cut to rewind yourself back onto that spot — erasing everything you walked since.
- **DIE** is the floor. The dolly does not see you, the stagehand's mind is on his call sheet, and your own previous takes walk the exact blocking you just laid down without stepping aside.
- **Stage Rules:** Green-screen tiles key you out of the plate (nothing can hit what isn't in the shot); deck tape marks yesterday's blocking; conveyors answer to the physical stage rather than camera rotation; stand-ins halt the dolly track.

## Controls

| Input | Action |
|---|---|
| `WASD` / Arrow Keys | Move across the stage floor (camera banks dynamically) |
| `C` | Open cutting slate — inspect past marks and spend a `CUT` to jump back |
| `M` | Drop a `MARK` on your current tile |
| `SPACE` / `Enter` | Confirm |
| `F2` / `F3` | Toggle English / Simplified Chinese (`F2`), toggle camera roll (`F3`) |
| `ESC` | Pause menu (reduced motion, language, return to title) |

---

## Architecture & Headless Verification

Built in **Godot 4.3** (`scenes/`, `scripts/`, `shaders/`, `data/`) and audited through [game-de-ai](https://github.com/y22t19053/game-de-ai) multi-agent verification gates so gameplay regressions are caught deterministically before any Web/Desktop export ships.

### Repository Layout

- `scenes/` & `scripts/` — Core isometric soundstage simulation, swept-segment finish-line geometry, deterministic ghost-take recorder/replayer, camera rig, and cutting slate UI.
- `tests/` — **40+ headless GDScript & Python test suites** (`tests/run_all.gd`), including:
  - `test_ghost.gd` / `probe_replay_clock.gd` — Ghost take playback determinism & frame timing
  - `test_finish_line.gd` / `test_relay*.gd` — Swept-segment plane crossing & bay relay transitions
  - `test_no_softlock.gd` / `softlock_hit_probe.gd` — Procedural room & prop softlock prevention
  - `test_mark.gd` / `test_final_cut.gd` — Cut-slate rewind state integrity
  - `test_text_language.gd` — Full English / Simplified Chinese UI string coverage
- `tools/` — Automated release & preflight pipeline (`verify_all.py`, `verify_web.py`, `release_preflight.py`, `strip_dev_autoload.py`, `patch_web_shell.py`).
- `docs/` — Full engineering decision logs, spatial audits, ghost replay specification (`GHOST_REPLAY_SPEC.md`), and camera design notes (`ROLL_CAMERA_DESIGN.md`).

### Running Headless Regression Checks

```bash
# Run the full Godot headless test runner + Python release preflight checks
python tools/verify_all.py

# Or run the GDScript test harness directly with Godot 4.3+
godot --headless --path . -s tests/run_all.gd
```

---

## 中文简介

**《roll cut die》** 是一款基于 **Godot 4.3** 开发的等轴测片场 Roguelike 短局游戏（在线试玩与 Windows 版：[y22t19053.itch.io/roll-cut-die](https://y22t19053.itch.io/roll-cut-die)）。

每一条拍完的镜头（Take）都会被忠实录制并在下一条开拍时回到片场与你同台走位；你可以随时按下 `C` 打开剪辑台消耗一次 `CUT` 剪回之前的落点，利用绿幕抠像格、轨道替身与传送带在越发拥挤的片场里完成四幕十二场的通告单。全仓内置 40+ 个无头自动化回归测试脚本（`tests/run_all.gd` 与 `tools/verify_all.py`），完整设计档案与空间审计记录见 [`docs/`](docs/)。
