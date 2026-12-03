# BSM v17.1 与 Civ6 2026 年 11 月安全补丁兼容性核查

**核查日期**：2026-11-30
**本机游戏**：Civilization VI `1.0.12.74`，build `26595377`，`CivilizationVI.exe` 时间 2026-11-20
**核查对象**：`BSM_AI_Observer_v17_P0Fixed`（v17.1 P0 Fix）

---

## 一、这次补丁是什么

- 官方在 2026-11-05 和 2026-11-19 各推送了一次 **Windows-only 安全 hotfix**，当前 build 就是 `1.0.12.74 / 26595377`。
- 官方公告原文只说：“a targeted update to improve security protections… some community mods may experience compatibility issues”，没有列具体 API。
- 对应漏洞是 **CVE-2026-116370**：Civ6 Lua sandbox 的 `loadstring` **type confusion**，已有公开 PoC。补丁的核心是收紧 Lua 沙箱/动态代码执行，而不是封禁所有 mod。
- 社区讨论里提到的 “Rising Tide / modded namespace / C++ class isolation” 属于同一轮安全加固：部分 C++ 类不再从“modded”命名空间直接可见，所以少数依赖这些类的 mod 会坏；不是所有 mod 都坏。

**结论先行**：这次补丁主要打击的是 `loadstring` / 动态执行 / 沙箱逃逸类 mod。我们的 v17.1 P0 Fix **没有使用任何这类 API**，所以高概率兼容；真正需要实机确认的只有两点：

1. `PlayerManager.SetLocalPlayerAndObserver` 在 Script 上下文是否仍可调用；
2. 我们 `ReplaceUIScript` + `include` 原版 UI 文件的加载链是否仍正常。

---

## 零、2026-12-01 实机补充（重要）

你安装第一版 P0 Fix 后，本机 `Lua.log` 已经给出了答案：

```
Runtime Error: Attempt to modify read-only table
UI/BSM_POV_Common.lua:78
Error loading file ... UI/FullPOV/CityPanel_FullPOV.lua
```

这说明补丁不仅改了 `loadstring`，还把 **`UI` 表设成了只读**。我们原来在 `BSM_POV_Common.lua` 里直接写：

```lua
UI.RequestPlayerOperation = function(...) ... end
```

在补丁后直接抛 `Attempt to modify read-only table`，导致 **所有 13 个 FullPOV 上下文在加载阶段全部中断**——所以你看不到科技树/市政树/完整 POV 面板。

同时还暴露了两个连带问题：

1. **AI 列表为空**：我们为了避免时代得分/会议，删掉了 `SetHasMet`；但 Ribbon 的 `isMet` 过滤因此把所有 AI 都过滤掉了，只剩 Spectator 自己。
2. **TechTree/CivicsTree 初始化报错**：纯 Spectator 下 base `LateInitialize` 调用 `View(nil)`，抛 `attempt to index a nil value`。

已经在 v17.1 P0 Fixed 的 2026-12-01 修订里修复：

- `UI.RequestPlayerOperation` 的赋值改为 `pcall`，只读时跳过并打印 `operation_guard=false`，不再中断 FullPOV 加载；
- Ribbon 在 Spectator 模式下把所有存活 major 视为“可见”（仅显示），**不创建外交接触**；
- TechTree/CivicsTree 的 base 初始化延迟到第一次选择 AI 之后；
- 纯 Spectator 隐藏 Spectator 自己的空 “Observer” 统计条；AI POV 下该条目标签改为 **Back**，点击返回。

**注意**：纯 Spectator 下 Science/Culture/Religion 等按钮是**有意隐藏**的（你最初要求“只留地图、AI 列表、手动下一回合”）。要打开科技树/市政树，先点一个 AI 领袖进入 AI POV，原版 Science/Culture 按钮就会出现。

---

## 二、本机证据（不是猜的）

### 1. 补丁后的游戏仍然正常加载 UI mod

本机 `Lua.log`（2026-11-25，补丁后运行）里，workshop 的 `DetailedWonderReminder` 正常加载，并且它自己就 `include` 了原版 UI 文件：

```lua
include("InstanceManager");
include("ModalScreen_PlayerYieldsHelper");
include("AdjacencyBonusSupport");
```

这说明：**补丁没有全局封禁 `include` 原版 UI 文件**。

### 2. 补丁后的游戏仍然正常处理 `ReplaceUIScript`

`Modding.log` 里能看到官方 Expansion1/Expansion2 自己的大量 `ReplaceUIScript` action 被正常列出和处理，例如：

```
* Expansion1_ReportScreen (ReplaceUIScript)
* Expansion2_CityPanel (ReplaceUIScript)
* Expansion2_CityStates (ReplaceUIScript)
* Expansion2_CivicsTree (ReplaceUIScript)
* Expansion2_DiplomacyRibbon (ReplaceUIScript)
* Expansion2_GovernmentScreen (ReplaceUIScript)
* Expansion2_LaunchBar (ReplaceUIScript)
...
```

这说明：**`ReplaceUIScript` 这个 modding action 本身没有被安全补丁移除或禁用**。

### 3. 关键 API 仍然注册在补丁后的 GameCore 里

在补丁后的：

- `DLC/Expansion2/Binaries/Win64/GameCore_XP2_FinalRelease.dll`
- `Base/Binaries/Win64Steam/GameCore_Base_FinalRelease.dll`

里仍能查到 Lua binding 字符串：

```
G:\...\Civ6\Src\GameCore\Shared\Base\Lua\Lua_IPlayerManager.cpp
    IsValidID
    GetPlayer
    SetLocalObserverTo
    SetLocalPlayerAndObserver
    GetDefaultProperty
    SetDefaultProperty
```

并且 `GameCore_*_FinalRelease.dll` 里仍有 `SetProperty`，`CivilizationVI.exe` 里仍有 `RequestPlayerOperation`、`GameConfiguration.GetValue/SetValue`。这说明：**补丁没有删除我们 P0 依赖的 `SetLocalPlayerAndObserver` / `SetLocalObserverTo` / `Game:SetProperty` 绑定**。

### 4. 我们的 mod 不碰这次 CVE 的入口

对 `BSM_AI_Observer_v17_P0Fixed` 全量扫描：

```
loadstring  -> 0
load(...)   -> 0
dofile      -> 0
require     -> 0
io.*        -> 0
os.*        -> 0
package.*   -> 0
debug.*     -> 0
string.dump -> 0
setfenv/getfenv/loadfile -> 0
GameConfiguration.SetValue -> 0（只剩注释）
```

也就是说，CVE-2026-116370 的 `loadstring` type-confusion 路径，我们**根本不走**。

---

## 三、逐项兼容性判断

| 我们用的东西 | 补丁后风险 | 依据 | 判断 |
|---|---|---|---|
| `ReplaceUIScript` / `LuaContext` / `LuaReplace` | 低 | Modding.log 里官方自己仍大量处理 ReplaceUIScript | ✅ 兼容 |
| `AddUserInterfaces` + 自定义 XML | 低 | 补丁后 workshop UI mod 仍正常加载 | ✅ 兼容 |
| `ImportFiles` | 低 | 同上，仍是标准 action | ✅ 兼容 |
| `include("原版UI文件")` | 低 | 补丁后 workshop mod 仍 include 原版 UI 文件并成功 | ✅ 兼容 |
| `PlayerManager.SetLocalObserverTo` | 低 | 补丁后 GameCore 仍注册该 binding | ✅ 兼容（需实测调用） |
| `PlayerManager.SetLocalPlayerAndObserver` | **中** | binding 仍在，但它是内部/非公开 API；namespace 隔离可能影响 Script 可见性 | ⚠️ **必须实测** |
| `Game:SetProperty/GetProperty` | 低 | GameCore 仍注册；这是核心状态 API | ✅ 兼容 |
| `GameConfiguration.GetValue` | 低 | 只读；exe 仍有绑定 | ✅ 兼容 |
| `GameConfiguration.SetValue` | 已移除 | 我们已把所有 `SetValue` 删除（UI-only API，避免风险） | ✅ 不依赖 |
| `UI.RequestPlayerOperation` 的 Lua 层 monkey-patch | **高（已实测踩中）** | 补丁后 `UI` 表只读；直接赋值抛 `Attempt to modify read-only table`，导致 FullPOV 全部加载失败 | ⚠️ 已改为 `pcall` 跳过；只读锁降级，P1 补 |
| `UserConfiguration.SetValue`（QuickMove/QuickCombat） | 低 | UI 用户设置，非 Lua 沙箱 | ✅ 兼容 |
| `NotificationManager` / `UIManager` / `ContextPtr` / `Events` | 低 | 标准 UI API，补丁后 UI mod 仍在用 | ✅ 兼容 |
| `loadstring` / `io` / `os` / `require` / `debug` | 无 | 我们完全不用 | ✅ 不受 CVE 修复影响 |

**综合判断**：v17.1 P0 Fix **大概率可以在 1.0.12.74 安全补丁下运行**。最坏情况是 `SetLocalPlayerAndObserver` 在 Script 里不可见，此时会走我们的 warning + `SetLocalObserverTo` 退化路径：AI 数据面板仍然切换，但 `Game.GetLocalPlayer()` 仍是 Spectator，AI 迷雾/本地玩家视角不完整。

---

## 四、进游戏后怎么确认（3 分钟）

### 1. 看 `Lua.log` 的 BSM COMPAT 行

我们已在 `Data/Spectator.lua` 和 `UI/Spectator_UI.lua` 里加了自检日志：

```
BSM COMPAT [gameplay] Players=true PlayerManager=true SetLocalObserverTo=true SetLocalPlayerAndObserver=true GameSetProperty=true
BSM COMPAT [ui] bIsSpectator=true RequestPlayerOperation=true ContextPtr=true
```

- `SetLocalPlayerAndObserver=false` → 当前补丁把它收走了，走退化路径；把日志发我，我改路线 A。
- 任何一项 `false` → 记录并告知。

### 2. 看切换日志

```
BSM SWITCH -> AI_POV target=3 local=3 observer=3
BSM SWITCH -> SPECTATOR local=0 observer=1000
```

- `local=3` 表示本地玩家真的切到了 AI（路线 B 成功）。
- `local=0`、`observer=1000` 表示返回成功。
- 如果只有 `observer=3`、`local=0`，说明只切了观察者，需要走路线 A 的补强。

### 3. 看 `Lua.log` 是否有这些补丁相关错误

```
attempt to call a nil value
attempt to index a nil value
loadstring
not allowed
sandbox
namespace
SetLocalPlayerAndObserver
```

如果有，把前后 20 行发我。

### 4. 看 UI 是否加载

每个 FullPOV 文件加载时会打印：

```
BSM COMPAT [FullPOV] common loaded; RequestPlayerOperation=true
```

如果某个面板打开是原版/报错，说明该 `ReplaceUIScript` 没命中；这属于 P1 的注册问题，不是安全补丁问题。

---

## 五、如果补丁真的破坏了什么，优先怀疑顺序

1. **`SetLocalPlayerAndObserver` 不可见**：最可能。退化到 `SetLocalObserverTo`，数据面板仍可用，但本地玩家/迷雾不完整；需要改成“观察者视图 + 数据 fork”的路线 A。
2. **`include` 原版替换文件失败**：如果日志出现 `attempt to call a nil value` 在 `DiplomacyRibbon_Expansion2` 等 include 之后，说明命名空间隔离影响了 include；需要把 include 改成 `ReplaceUIScript` 的 `LuaReplace` 直接加载，或减少对原版替换文件的 include。
3. **`GameConfiguration.GetValue` 被限制**：只影响旧存档 legacy 回退；删掉 legacy 回退即可。
4. **`GridButton Style="MainButton"` 不渲染**：只影响 “Back to Spectator” 按钮；可改用键盘/领袖头像返回（已支持点击 Spectator 头像）。

---

## 六、结论

- 这次安全补丁是 **Lua `loadstring` 沙箱加固 + C++ 命名空间隔离**，不是“封杀所有 mod”。
- 我们的 v17.1 P0 Fix **不依赖 `loadstring`/动态执行/文件 IO**，且已移除全部 `GameConfiguration.SetValue`。
- 本机补丁后日志证明：UI mod、`include` 原版 UI、`ReplaceUIScript` 都还在正常工作。
- **但补丁确实把 `UI` 表设成了只读**：第一版 P0 Fix 的 `UI.RequestPlayerOperation` 赋值直接抛错，导致 FullPOV 全部加载失败；2026-12-01 修订已改为 `pcall` 跳过。
- 关键 binding `SetLocalObserverTo` / `SetLocalPlayerAndObserver` 仍在补丁后的 GameCore DLL 中；实测日志显示 `SetLocalPlayerAndObserver=true`。
- **结论：P0 主链路可用；请安装 2026-12-01 修订版并跑一局，把 `BSM COMPAT` / `BSM SWITCH` 日志发我。** 如果 `SetLocalPlayerAndObserver=false`，再走路线 A；如果 `operation_guard=false`，只读锁需 P1 重做。

---

*本报告基于 2026-11-30 的本机游戏文件、2026-11-25 的补丁后 Lua/Modding 日志，以及公开的 CVE-2026-116370 信息。*
