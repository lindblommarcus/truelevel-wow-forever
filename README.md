# TrueLevel for WoW Forever

TrueLevel shows your progress to level 60 as a level or percentage. It can update the player frame badge, show progress toward the next TrueLevel on the XP bar, and celebrate milestones with a banner.

## Install and use

1. Copy the `TrueLevel` folder into `_forever_/Interface/AddOns/`. Check that `TrueLevel.toc` is directly inside the `TrueLevel` folder.
2. If WoW is open, type `/reload` in chat. Restart WoW if TrueLevel still doesn't appear in the AddOns list.
3. Type `/tl` or `/truelevel` to open settings. Choose a method under **Active method**. **Actual level** keeps the standard badge and XP bar.

The player frame defaults to zero decimal places, and the settings reminder starts enabled. The **Active method** table always shows two decimal places for calculated levels and progression percentages. The actual character level is shown as a whole number.

## How progression is calculated

**Raw XP level** gives every XP point equal weight. Add the XP required for completed levels to your XP within the current level, then calculate `60 × earned XP ÷ 4,084,700`.

**Reward-adjusted level** accounts for higher-level monsters and quests awarding more XP. Reaching actual level 42 puts you at about TrueLevel 30, or halfway to 60 on this scale.

At each level `i`, `X(i)` is XP required to reach the next level, `M(i)` is base monster XP, and `Q(i)` is median base quest XP. At your current level `L`, `F = current XP ÷ X(L)`.

```text
K(i) = X(i) ÷ M(i)
J(i) = X(i) ÷ Q(i)

MonsterLevel = 60 × (sum K(1..L−1) + F × K(L)) ÷ sum K(1..59)
QuestLevel   = 60 × (sum J(1..L−1) + F × J(L)) ÷ sum J(1..59)
RewardAdjustedLevel = (MonsterLevel + QuestLevel) ÷ 2
```

Both XP methods run from 0 to 60, and progress percent is `100 × calculated level ÷ 60`. The optional XP bar shows XP between consecutive whole TrueLevels. Raw XP intervals are equal apart from whole-XP rounding. Reward-adjusted intervals vary. Reward-adjusted progress measures a share of the reference XP curves rather than elapsed playtime.

## Data sources and licensing

- **XP requirements.** Forever's bundled `LevelExperience` base-content rows total 4,084,700 XP. If a live requirement differs, the addon withholds the calculated levels for that character level. [Client table, build 1.60.1.70888](https://wago.tools/db2/LevelExperience?build=1.60.1.70888) · [Zephras cross-check](https://zephras.com/forever/enUS/experience/)
- **Monster XP.** `M(i) = 45 + 5 × i` models a solo, same-level, non-elite kill before bonuses. Observed rewards can vary. [Wowhead calculator](https://www.wowhead.com/forever/experience-calculator?level=1) · [Zephras kill measurements](https://zephras.com/forever/enUS/experience/#solo-and-not-rested)
- **Quest XP.** Per-level medians use 3,925 unique XP-granting quests across both factions, including neutral quests, from Polestar forever-db 2026.11.2. Quests flagged as repeatable were excluded. All 59 levels had eligible records. Incomplete coverage and unflagged repeatables can affect the medians. [Polestar quest data](https://github.com/fitzforge/polestar/blob/9997da6a723b56237949a1d0e8581733c167c2ae/forever-db/data/quest.jsonl) · [Polestar methodology](https://polestar.guide/docs/contributors/forge/data)

All reference values are bundled. XP bonuses affect your earned XP balance, while the reference curves use base rewards.

Original addon code and artwork are copyright 2026 Smörgås and licensed under [GNU GPL version 3 only](LICENSE). Polestar licenses its quest table under GPL-3.0-only. The ZIP includes the license, upstream credits and the CC BY 4.0 text for attributed upstream data. See [Third-party notices](THIRD-PARTY-NOTICES.md) for attribution and outstanding data permissions.
