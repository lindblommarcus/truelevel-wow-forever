# Third-party notices

Copyright © 2026 TrueLevel contributors.

TrueLevel's original source and help icon are licensed under [GPL-3.0-only](LICENSE). The ZIP includes the Lua source and the help icon's [build script](TrueLevel/art/build-info-icon.js).

## Bundled reference data

- **Level XP.** `Data.lua` transcribes 59 numeric progression requirements from Blizzard's WoW Forever `LevelExperience` base-content table. The Lua table includes only the required XP in level order. The client database file, its schema and its other fields stay with the client. [Wago Tools export](https://wago.tools/db2/LevelExperience?build=1.60.1.70888) · [Zephras cross-check](https://zephras.com/forever/enUS/experience/)
- **Quest XP.** `QuestExperience.lua` contains 59 numeric medians derived on 2026-12-04 from Polestar's `forever-db` 2026.11.2 `data/quest.jsonl`. TrueLevel grouped eligible quest records by level, pooled factions and replaced the input records with their per-level medians. Polestar marks the quest table GPL-3.0-only and reserves Blizzard's game text to its owner. See the [pinned quest table](https://github.com/fitzforge/polestar/blob/9997da6a723b56237949a1d0e8581733c167c2ae/forever-db/data/quest.jsonl), [license manifest](https://github.com/fitzforge/polestar/blob/9997da6a723b56237949a1d0e8581733c167c2ae/forever-db/datapackage.json) and [upstream notices](licenses/Polestar-forever-db-NOTICE.md).
- **Quest data attribution.** Data from Efficient Games' EG Link contributed upstream and is credited under [CC BY 4.0](licenses/CC-BY-4.0.txt). The upstream notice also credits CMaNGOS classic-db, VMaNGOS through pfQuest, Factoruide, ForeverTDB, the Questie team and Blizzard's client tables. It preserves Eric Mauser's pfQuest MIT copyright and permission notice. [Efficient Games source](https://github.com/JIVESCORP/eg-link-output-wowf) · [Polestar upstream notice](licenses/Polestar-forever-db-NOTICE.md)
- **Monster XP.** `Progression.lua` implements `45 + 5 × level` as a reference formula. Wowhead and Zephras are credited for the formula and measurements respectively. Their site code, text and observation records stay with their publishers. [Wowhead calculator](https://www.wowhead.com/forever/experience-calculator?level=1) · [Zephras measurements](https://zephras.com/forever/enUS/experience/#solo-and-not-rested)

## WoW client and development tools

TrueLevel calls WoW APIs and asks the installed game to display its own templates, fonts, textures and sound. Blizzard's files stay with the game. World of Warcraft and Blizzard Entertainment are trademarks of Blizzard Entertainment, Inc. TrueLevel is an independent addon. The ZIP ships without third-party executable libraries. The local Lua VM used by the test harness and its test files are outside the distribution. [Blizzard's add-on development policy](https://eu.forums.blizzard.com/en/wow/t/wow-user-interface-add-on-development-policy/1642)

## Open questions before publication

- A redistribution grant for the 59-value Blizzard `LevelExperience` extract could not be verified. The file contains numeric game rules. Confirm that republishing the whole numeric sequence is permitted under the applicable client or export terms and any database rights.
- Polestar releases its quest table under GPL-3.0-only. Its upstream notices describe Questie data used by agreement with the maintainers and ForeverTDB as GPL-2.0. TrueLevel ships only numeric medians, but the public export does not identify which upstream source supplied each XP value. Confirm that any relevant upstream rights permit redistribution of the aggregate. Combining protected GPLv2-only material with GPLv3 would require additional permission. [Polestar source provenance](https://polestar.guide/docs/contributors/forge/data#the-public-database-forever-db) · [GNU GPL compatibility guidance](https://www.gnu.org/licenses/gpl-faq.html#v2v3Compatibility)
