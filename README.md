# TrueLevel for WoW Forever

TrueLevel shows your progress to level 60 as a level or percentage.

<!-- BEGIN GENERATED LEVELING COMPARISON -->

**Reward-Adjusted Level** accounts for higher-level monsters and quests awarding more XP. It measures progress using two curves, one based on monster kill XP and one based on median quest XP, and gives each a 50% weight. At the start of actual level 42, you’re **50.1%** of the way to 60, which displays as **TrueLevel 30** with zero decimals. [How the model works](#mathematical-model)

## Actual level to TrueLevel

These values are calculated at the start of each actual level and rounded down to match the addon’s whole-number display. Progress continues as you earn XP within each level.

<details>
<summary>View all 60 levels</summary>

| Actual level | TrueLevel | Actual level | TrueLevel | Actual level | TrueLevel |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 1 | 21 | 9 | 41 | 29 |
| 2 | 1 | 22 | 10 | 42 | 30 |
| 3 | 1 | 23 | 11 | 43 | 31 |
| 4 | 1 | 24 | 11 | 44 | 33 |
| 5 | 1 | 25 | 12 | 45 | 34 |
| 6 | 2 | 26 | 13 | 46 | 36 |
| 7 | 2 | 27 | 13 | 47 | 37 |
| 8 | 2 | 28 | 14 | 48 | 39 |
| 9 | 3 | 29 | 15 | 49 | 40 |
| 10 | 3 | 30 | 16 | 50 | 42 |
| 11 | 3 | 31 | 17 | 51 | 43 |
| 12 | 4 | 32 | 18 | 52 | 45 |
| 13 | 4 | 33 | 19 | 53 | 47 |
| 14 | 5 | 34 | 20 | 54 | 48 |
| 15 | 5 | 35 | 21 | 55 | 50 |
| 16 | 6 | 36 | 22 | 56 | 52 |
| 17 | 7 | 37 | 24 | 57 | 54 |
| 18 | 7 | 38 | 25 | 58 | 56 |
| 19 | 8 | 39 | 26 | 59 | 58 |
| 20 | 8 | 40 | 27 | 60 | 60 |

</details>

## Compared with observed playtime

Icy Veins tracked players leveling from 1 to 60 between November 4 and December 2, 2026. Its **177-hour distribution across levels** is the basis for this comparison. The separately reported **187 hours** is the median total playtime per character. TrueLevel uses playtime only as an independent comparison. [Icy Veins analysis](https://www.icy-veins.com/wow-forever/news/level-30-in-wow-forever-youre-not-even-a-quarter-of-the-way-to-60/)

![Linear, Reward-Adjusted and observed playtime progression by actual character level](docs/leveling-progression.svg)

Filled teal dots show published rounded percentages. Open dots estimate percentages from the article’s rounded hours remaining. [Source data](docs/data/icy-veins-leveling.json)

| At the start of actual level | Reward-Adjusted | Observed playtime |
| ---: | ---: | ---: |
| 20 | 13.2% | 10% |
| 30 | 26.9% | 24% |
| 40 | 45.7% | 44% |
| 50 | 70.1% | 70% |
| 60 | 100% | 100% |

| Progress reached | Actual level in TrueLevel | Actual level in playtime data |
| ---: | ---: | ---: |
| 25% | 28.87 | ≈31.0 |
| 50% | 41.95 | ≈42.3 |
| 75% | 51.83 | ≈51.7 |

Decimal values show how far into an actual level the crossing falls. The playtime crossings are interpolated from rounded observations.

Both curves put halfway around actual level 42, and they agree closely at levels 40 and 50. That supports the model as a measure of progression for the sampled group. Predicting an individual’s playtime would require separate evidence. Downtime, professions, class and leveling strategy all affect time played, and the sample covers app users who reached 60 during the launch window.

<!-- END GENERATED LEVELING COMPARISON -->

## Mathematical model

<details>
<summary>Formulas, XP thresholds, and data sources</summary>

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

### Raw XP Level

Every earned XP point has the same value. `T` is the total required XP, `E` is earned XP including the current level, and the relative size of a full actual level is `X(i) / T` of total progress.

```text
T = sum(i = 1..59, X(i)) = 4,084,700 XP
E(L, x) = sum(i = 1..L−1, X(i)) + x
P_raw = E / T
```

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

Displayed levels and percentages round down to the selected precision. For example, TrueLevel 5.51 displays as 5 with zero decimals, and TrueLevel 5.45 displays as 5.4 with one decimal. The display advances as soon as the underlying progress reaches the displayed value.

In Level format, a whole TrueLevel `t` sets the target to `(t − 1) / 59`. In Percent format, a whole percent `p` sets the target to `p / 100`. A milestone is the first whole earned XP at which `P` meets or exceeds the target. For Raw XP it is `ceil(T × target)`. For Reward-Adjusted Level, the code finds the containing actual level and searches its whole XP values. The XP bar displays the XP since the current milestone over the difference to the next milestone. At the cap it treats the last interval as filled.

Automatic celebrations use the exact whole TrueLevel milestone. The automatic percentage banner displays the percentage equivalent of the milestone, rounded down. The percentage preview shows `min(100, floor(100 × P) + 1)`.

Unavailable or out-of-range live XP withholds the calculated rows between the endpoints. A live XP requirement that disagrees with `X(L)` also withholds those values. Invalid bundled XP requirements disable both calculations. A missing, nonpositive, or non-finite bundled reward disables Reward-Adjusted Level while Raw XP stays available. A positive fractional quest median is valid. [Calculation and thresholds](TrueLevel/Progression.lua) · [Display formatting](TrueLevel/ProgressDisplay.lua) · [Celebrations](TrueLevel/LevelUp.lua)

### Reference data and assumptions

- **Level XP.** The 59 bundled requirements are the base-content rows of Forever's `LevelExperience` table. [Bundled XP requirements and monster formula](TrueLevel/Data.lua) · [Client table, build 1.60.1.70888](https://wago.tools/db2/LevelExperience?build=1.60.1.70888) · [Zephras cross-check](https://zephras.com/forever/enUS/experience/)
- **Monster XP.** `M(i) = 45 + 5 × i` uses the same-level base award without bonuses. Individual monsters and observed awards can vary. [Wowhead calculator](https://www.wowhead.com/forever/experience-calculator?level=1) · [Zephras kill measurements](https://zephras.com/forever/enUS/experience/#solo-and-not-rested)
- **Quest XP.** The bundled medians use 3,925 unique Polestar forever-db 2026.11.2 records. Keep quest levels 1–59 and positive base turn-in XP, exclude records flagged repeatable, and pool Alliance, Horde and neutral quests once per quest ID. For each level, sort rewards and take the middle value or the mean of the two middle values. All 59 levels had eligible records. If a rebuilt dataset has an empty level, the reference policy is to use the nearest populated level, choosing the lower level in a tie. TrueLevel does not fill a missing value at runtime. Missing records and unflagged repeatables can affect the medians. [Bundled quest medians](TrueLevel/QuestExperience.lua) · [Pinned quest records](https://github.com/fitzforge/polestar/blob/9997da6a723b56237949a1d0e8581733c167c2ae/forever-db/data/quest.jsonl) · [Polestar methodology](https://polestar.guide/docs/contributors/forge/data)

The model is deterministic at a given level and XP balance. Bonuses change the XP earned while the reference curves use base rewards. Reward-adjusted progress measures a share of the reference curves. It does not estimate playtime or show what fraction of XP a player gained from kills or quests.

</details>

## Licensing

Original code and artwork are licensed under GNU GPL version 3 only. [GPLv3 license](LICENSE) · [Third-party notices](THIRD-PARTY-NOTICES.md)
