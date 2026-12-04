-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...

-- Medians of eligible individual quest XP records in Polestar forever-db 2026.11.2.
-- Derived 2026-12-04 by filtering, grouping by level and calculating medians.
-- See README.md and THIRD-PARTY-NOTICES.md for sources and licensing.
addon.referenceQuestXP = {
      40,   85,  250,  270,  340,  270,  625,  700,  600,  420, -- 1-10
     650,  900,  675,  750,  925,  875, 1250, 1350, 1450,  775, -- 11-20
    1250, 1750, 1850, 1950, 2000, 2100, 2200, 1150, 1750, 2450, -- 21-30
    2500, 2550, 2650, 2000, 2050, 2800, 2850, 2150, 3000, 3150, -- 31-40
    3300, 3450, 3600, 3750, 3900, 4050, 3150, 4400, 4550, 4700, -- 41-50
    4900, 5100, 5250, 5450, 4200, 4350, 4500, 6200, 6400,      -- 51-59
}
