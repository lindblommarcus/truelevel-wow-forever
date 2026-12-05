# TrueLevel for WoW Forever

TrueLevel displays progress toward actual level 60 as a level or percentage. It can replace the player frame badge, track the next whole TrueLevel on the XP bar, and celebrate milestones.

## Install and use

Copy the `TrueLevel` folder into `_forever_/Interface/AddOns/` so that `TrueLevel.toc` is directly inside it. If WoW is open, type `/reload`. Type `/tl` or `/truelevel` to open settings and select a method under **Active method**. **Actual level** keeps the standard badge and XP bar.

The settings table shows calculated levels and progression percentages to two decimals. The badge uses its saved precision, which starts at zero decimals. The chat reminder starts enabled.

## Mathematical model

### Shared inputs

| Symbol | Meaning |
| --- | --- |
| `i` | Actual level for a reference interval, from 1 through 59 |
| `L` | Current actual character level, from 1 through 60 |
| `x` | XP already earned within level `L` |
| `X(i)` | XP required to advance from actual level `i` to `i + 1` |
| `M(i)` | Base XP for a solo, same-level, non-elite monster kill |
| `Q(i)` | Median base reward for eligible quests of quest level `i` |
| `F` | Fraction of the current level completed, `x / X(L)` for `L < 60` |
| `P` | Normalized progression for the selected method, from 0 to 1 |

### Raw XP Level

Every earned XP point has the same value. `T` is the total required XP, `E` is earned XP including the current level, and the relative size of a full actual level is `X(i) / T` of total progress.

```text
T = sum(i = 1..59, X(i)) = 4,084,700 XP
E(L, x) = sum(i = 1..L−1, X(i)) + x
P_raw = E / T
```

### Reward-Adjusted Level

The model measures how far a character has progressed along two reference paths. `K(i)` and `J(i)` are the equivalent numbers of standard kills and median quests needed to finish actual level `i`. `K_total` and `J_total` sum those equivalents over all 59 level intervals.

```text
K(i) = X(i) / M(i)              J(i) = X(i) / Q(i)
K_total = sum(i = 1..59, K(i))  J_total = sum(i = 1..59, J(i))
k(i) = K(i) / K_total          j(i) = J(i) / J_total
s(i) = 0.5 × k(i) + 0.5 × j(i)
```

Each normalized curve sums to 1. `k(i)`, `j(i)` and `s(i)` are the shares of the complete journey attributed to level `i` by the monster, quest and combined curves. A full actual level adds `59 × s(i)` TrueLevel units. The partial level adds only the fraction `F` of its assigned share.

```text
P_monster(L, x) = (sum(i = 1..L−1, K(i)) + F × K(L)) / K_total
P_quest(L, x)   = (sum(i = 1..L−1, J(i)) + F × J(L)) / J_total
P_reward = (P_monster + P_quest) / 2
         = sum(i = 1..L−1, s(i)) + F × s(L)
```

TrueLevel averages **after** normalizing each path. The weights represent equal influence on the displayed progression. If every award in one path is multiplied by a constant, the factor cancels in that path's normalization. If the two reward series are proportional across all actual levels, the normalized paths are identical and every blend gives the same answer. The bundled reward series are not proportional. [Weighting analysis](docs/math-validation.md#weighting-sensitivity)

### Display, milestones and edge cases

```text
TrueLevel = 1 + 59 × P
Progression percentage = 100 × P
```

| Normalized progress | TrueLevel | Progression percentage |
| ---: | ---: | ---: |
| 0 | 1.00 | 0.00% |
| 0.5 | 30.50 | 50.00% |
| 1 | 60.00 | 100.00% |

The start of level 1 at zero XP and the level 60 cap return the endpoints directly. Empty sums are zero. With valid static data, the end of one actual level matches the start of the next. Progress is linear within an actual level and strictly increases with XP up to the cap. The **Actual level** row shows the native level and `100 × L / 60` independently of these two XP-based methods.

For a whole TrueLevel `t`, the milestone is the first whole earned XP at which `P ≥ (t − 1) / 59`. For Raw XP it is `ceil(T × (t − 1) / 59)`. For Reward-Adjusted Level, the code finds the containing actual level and searches its whole XP values. The XP bar displays the XP since the current milestone over the difference to the next milestone. At the cap it treats the last interval as filled. Automatic celebrations use the whole TrueLevel milestone before display rounding. A rounded badge can therefore show the next integer before the banner triggers. The percentage banner displays the percentage equivalent of the milestone.

Unavailable or out-of-range live XP withholds the calculated rows between the endpoints. A live XP requirement that disagrees with `X(L)` also withholds those values. Invalid bundled XP requirements disable both calculations. A missing, nonpositive, or non-finite bundled reward disables Reward-Adjusted Level while Raw XP stays available. A positive fractional quest median is valid. [Calculation and thresholds](TrueLevel/Progression.lua) · [Display formatting](TrueLevel/ProgressDisplay.lua) · [Celebrations](TrueLevel/LevelUp.lua)

### Reference data and assumptions

- **Level XP.** The 59 bundled requirements are the base-content rows of Forever's `LevelExperience` table. [Bundled XP requirements and monster formula](TrueLevel/Data.lua) · [Client table, build 1.60.1.70888](https://wago.tools/db2/LevelExperience?build=1.60.1.70888) · [Zephras cross-check](https://zephras.com/forever/enUS/experience/)
- **Monster XP.** `M(i) = 45 + 5 × i` uses the same-level base award without bonuses. Individual monsters and observed awards can vary. [Wowhead calculator](https://www.wowhead.com/forever/experience-calculator?level=1) · [Zephras kill measurements](https://zephras.com/forever/enUS/experience/#solo-and-not-rested)
- **Quest XP.** The bundled medians use 3,925 unique Polestar forever-db 2026.11.2 records. Keep quest levels 1–59 and positive base turn-in XP, exclude records flagged repeatable, and pool Alliance, Horde and neutral quests once per quest ID. For each level, sort rewards and take the middle value or the mean of the two middle values. All 59 levels had eligible records. If a rebuilt dataset has an empty level, the reference policy is to use the nearest populated level, choosing the lower level in a tie. TrueLevel does not fill a missing value at runtime. Missing records and unflagged repeatables can affect the medians. [Bundled quest medians](TrueLevel/QuestExperience.lua) · [Pinned quest records](https://github.com/fitzforge/polestar/blob/9997da6a723b56237949a1d0e8581733c167c2ae/forever-db/data/quest.jsonl) · [Polestar methodology](https://polestar.guide/docs/contributors/forge/data)

The model is deterministic at a given level and XP balance. Bonuses change the XP earned while the reference curves use base rewards. Reward-adjusted progress measures a share of the reference curves. It does not estimate playtime or show what fraction of XP a player gained from kills or quests.

## Reproduce the validation

From the repository root, run `node tools/validate-math.js` with Node.js 18+ and a local Lua interpreter. Set `TRUELEVEL_LUA` to the executable path if it is named something other than `lua`. An existing compatible local `lua.vm.js` can be supplied through `TRUELEVEL_LUA_VM`. Add `--check` to verify the generated files without writing them. The run reads the bundled data and needs no network access.

The validator compares the production Lua with an exact rational reference, checks every whole-XP state, and regenerates the analysis and charts. [Validation script](tools/validate-math.js) · [Automated Lua tests](tests/math-probe.lua) · [Complete numerical results](docs/math-validation.md) · [Weighting chart](docs/weighting-curves.svg)

## Licensing

Original code and artwork are copyright 2026 Smörgås and licensed under GNU GPL version 3 only. Polestar licenses its quest table under GPLv3. The license and attribution files document the remaining data-rights questions. [GPLv3 license](LICENSE) · [Third-party notices](THIRD-PARTY-NOTICES.md)
