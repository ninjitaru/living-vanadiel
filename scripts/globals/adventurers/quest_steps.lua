-----------------------------------
-- Quests for gear that adventurers can do on their own: the answer that accepts the quest, the answer to everything
-- after that, whom to visit in turn, and the quests that have to be done first.
-- together is how a player does it: whom to visit, what to trade, and how to tell that it worked. later means they have to
-- leave the area in between, and given are the things they get on the way. show is what they have to carry to get there.
-- Each of these was done with its own script, and scripts/tests/systems/unattended_quests.lua does them all again.
-----------------------------------
return
{
    fame =
    {
        [xi.questLog.SANDORIA   ] = xi.fameArea.SANDORIA,
        [xi.questLog.BASTOK     ] = xi.fameArea.BASTOK,
        [xi.questLog.WINDURST   ] = xi.fameArea.WINDURST,
        [xi.questLog.JEUNO      ] = xi.fameArea.JEUNO,
        [xi.questLog.OTHER_AREAS] = xi.fameArea.SELBINA_RABAO,
        [xi.questLog.OUTLANDS   ] = xi.fameArea.NORG,
    },

    -- These are in no quest log. It is over once they have what it gives, and can be done again when that is gone.
    favour =
    {
        ['SAHAGIN_KEY'] =
        {
            gives    = xi.item.SAHAGIN_KEY,
            progress = 'SahaginKeyProgress',
            accept   = 0,
            answer   = 0,
            visit    =
            {
                { xi.zone.NORG, 'Gimb' },
                { xi.zone.SEA_SERPENT_GROTTO, 'Bou_the_Righteous' },
                { xi.zone.SEA_SERPENT_GROTTO, 'Hurr_the_Betrayer' },
            },
            together =
            {
                { visit = 1, var = { 'SahaginKeyProgress', 1 } },
                {
                    visit = 2,
                    var   = { 'SahaginKeyProgress', 2 },
                    show  = { { xi.item.GOLD_BEASTCOIN, 1 } },
                    tip   = 'Bou is behind the Gold Door. Check that door until it asks for a Gold Beastcoin, then trade it one. You keep the coin.',
                },
                {
                    visit = 3,
                    var   = { 'SahaginKeyItems', 1 },
                    show  = { { xi.item.SILVER_BEASTCOIN, 1 } },
                    tip   = 'Hurr is behind the Silver Door. Check that door until it asks for a Silver Beastcoin, then trade it one. You keep the coin.',
                },
                {
                    visit = 3,
                    trade = { { xi.item.MYTHRIL_BEASTCOIN, 3 }, { xi.item.NORG_SHELL, 1 } },
                    ends  = true,

                    -- For another key Hurr may want something else, and says so in the step before
                    instead = { var = { 'SahaginKeyItems', 2 }, trade = { { xi.item.GOLD_BEASTCOIN, 1 }, { xi.item.NORG_SHELL, 1 } } },
                },
            },
        },
    },

    [xi.questLog.SANDORIA] =
    {
        [xi.quest.id.sandoria.A_SENTRYS_PERIL] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Glenne' },
                { xi.zone.WEST_RONFAURE, 'Aaveleon' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, trade = { { xi.item.DOSE_OF_OINTMENT, 1 } }, var = { 'Quest[0][0]TradedAaveleon', 1 } },
                { visit = 1, trade = { { xi.item.OINTMENT_CASE, 1 } }, ends = true },
            },
            given = set{ xi.item.DOSE_OF_OINTMENT, xi.item.OINTMENT_CASE },
        },

        [xi.quest.id.sandoria.WATERS_OF_THE_CHEVAL] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.NORTHERN_SAN_DORIA, 'Miageau' },
                { xi.zone.NORTHERN_SAN_DORIA, 'Nouveil' },
                { xi.zone.EAST_RONFAURE, 'Cheval_River' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, trade = { { 'gil', 10 } }, item = xi.item.BLESSED_WATERSKIN },
                { visit = 3, trade = { { xi.item.BLESSED_WATERSKIN, 1 } }, item = xi.item.SKIN_OF_CHEVAL_RIVER_WATER },
                { visit = 1, trade = { { xi.item.SKIN_OF_CHEVAL_RIVER_WATER, 1 } }, ends = true },
            },
            given = set{ xi.item.BLESSED_WATERSKIN, xi.item.SKIN_OF_CHEVAL_RIVER_WATER },
        },

        [xi.quest.id.sandoria.FATHER_AND_SON] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Helbort' },
                { xi.zone.NORTHERN_SAN_DORIA, 'Ailbeche' },
                { xi.zone.SOUTHERN_SAN_DORIA, 'Exoroche' },
            },
            together =
            {
                { visit = 2, starts = true },
                { visit = 3, var = { 'Quest[0][4]Prog', 1 } },
                { visit = 2, ends = true },
            },
        },

        [xi.quest.id.sandoria.THE_SEAMSTRESS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Hanaa_Punaa' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.SHEEPSKIN, 3 } }, ends = true },
            },
        },

        [xi.quest.id.sandoria.THE_VICASQUES_SERMON] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.NORTHERN_SAN_DORIA, 'Abioleget' },
                { xi.zone.EAST_RONFAURE, 'Andelain' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, trade = { { xi.item.POD_OF_BLUE_PEAS, 1 } }, var = { 'Quest[0][9]Prog', 1 } },
                { visit = 1, ends = true },
            },
            after  = { { xi.questLog.SANDORIA, xi.quest.id.sandoria.WATERS_OF_THE_CHEVAL } },
        },

        [xi.quest.id.sandoria.A_SQUIRES_TEST] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Balasiel' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.REVIVAL_TREE_ROOT, 1 } }, ends = true },
            },
        },

        [xi.quest.id.sandoria.LIZARD_SKINS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Hanaa_Punaa' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.LIZARD_SKIN, 3 } }, ends = true },
            },
            after  = { { xi.questLog.SANDORIA, xi.quest.id.sandoria.THE_SEAMSTRESS } },
        },

        [xi.quest.id.sandoria.A_KNIGHTS_TEST] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Balasiel' },
                { xi.zone.SOUTHERN_SAN_DORIA, 'Baunise' },
                { xi.zone.SOUTHERN_SAN_DORIA, 'Cahaurme' },
                { xi.zone.DAVOI, 'Disused_Well' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, key = xi.keyItem.BOOK_OF_THE_WEST },
                { visit = 3, key = xi.keyItem.BOOK_OF_THE_EAST },
                { visit = 4, key = xi.keyItem.KNIGHTS_SOUL },
                { visit = 1, ends = true },
            },
            after  = { { xi.questLog.SANDORIA, xi.quest.id.sandoria.A_SQUIRES_TEST_II } },
        },

        [xi.quest.id.sandoria.BLACK_TIGER_SKINS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Hanaa_Punaa' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.TIGER_HIDE, 3 } }, ends = true },
            },
            after  = { { xi.questLog.SANDORIA, xi.quest.id.sandoria.LIZARD_SKINS } },
        },

        [xi.quest.id.sandoria.THE_GENERALS_SECRET] =
        {
            accept = 1,
            answer = 1,
            visit  =
            {
                { xi.zone.CHATEAU_DORAGUILLE, 'Curilla' },
                { xi.zone.HORLAIS_PEAK, 'Hot_Springs' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, key = xi.keyItem.CURILLAS_BOTTLE_FULL },
                { visit = 1, ends = true },
            },
        },

        [xi.quest.id.sandoria.DISTANT_LOYALTIES] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Femitte' },
                { xi.zone.SOUTHERN_SAN_DORIA, 'Rouva' },
                { xi.zone.BASTOK_MARKETS, 'Michea' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 3, var = { 'Quest[0][74]Prog', 1 } },
                { visit = 3, trade = { { xi.item.MYTHRIL_INGOT, 1 } }, var = { 'Quest[0][74]Prog', 2 } },
                { visit = 3, later = true, key = xi.keyItem.MYTHRIL_HEARTS },
                { visit = 1, ends = true },
            },
        },
    },

    [xi.questLog.BASTOK] =
    {
        [xi.quest.id.bastok.HEARTS_OF_MYTHRIL] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.BASTOK_MINES, 'Elki' },
                { xi.zone.NORTH_GUSTABERG, 'Monument' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, var = { 'Quest[1][6]Prog', 1 } },
                { visit = 1, ends = true },
            },
        },

        [xi.quest.id.bastok.THE_ELEVENTHS_HOUR] =
        {
            accept = 1,
            answer = 0,
            visit  =
            {
                { xi.zone.BASTOK_MINES, 'Elki' },
                { xi.zone.BASTOK_MINES, 'Babenn' },
                { xi.zone.BASTOK_MINES, 'Parraggoh' },
                { xi.zone.BASTOK_MINES, 'Pavvke' },
                { xi.zone.PALBOROUGH_MINES, 'Old_Toolbox' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 5, key = xi.keyItem.OLD_TOOLBOX },
                { visit = 1, var = { 'Quest[1][7]Prog', 1 } },
                { visit = 2, ends = true },
            },
            after  = { { xi.questLog.BASTOK, xi.quest.id.bastok.HEARTS_OF_MYTHRIL } },
        },

        [xi.quest.id.bastok.THE_SIGNPOST_MARKS_THE_SPOT] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.BASTOK_MARKETS, 'Nbu_Latteh' },
                { xi.zone.KONSCHTAT_HIGHLANDS, 'Signpost3' },
                { xi.zone.BASTOK_MINES, 'Roh_Latteh' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 2, key = xi.keyItem.PAINTING_OF_A_WINDMILL },
                { visit = 3, ends = true },
            },
            after  = { { xi.questLog.BASTOK, xi.quest.id.bastok.MOM_THE_ADVENTURER } },
        },

        [xi.quest.id.bastok.PAST_PERFECT] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.PORT_BASTOK, 'Evi' },
                { xi.zone.KONSCHTAT_HIGHLANDS, 'qm2' },
            },
            together =
            {
                { visit = 1, var = { 'Quest[1][23]Prog', 1 } },
                { visit = 1, starts = true },
                { visit = 2, key = xi.keyItem.TATTERED_MISSION_ORDERS },
                { visit = 1, ends = true },
            },
        },
    },

    [xi.questLog.WINDURST] =
    {
        [xi.quest.id.windurst.BLAST_FROM_THE_PAST] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.WINDURST_WALLS, 'Koru-Moru' },
                { xi.zone.WINDURST_WALLS, 'Yoran-Oran' },
                { xi.zone.PORT_WINDURST, 'Tokaka' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.BURNITE_SHELL_STONE, 1 } }, ends = true },
            },
            after  = { { xi.questLog.WINDURST, xi.quest.id.windurst.STAR_STRUCK } },
        },

        [xi.quest.id.windurst.SAY_IT_WITH_FLOWERS] =
        {
            accept = 1,
            answer = 1,
            visit  =
            {
                { xi.zone.WINDURST_WATERS, 'Moari-Kaaori' },
                { xi.zone.TAHRONGI_CANYON, 'Tahrongi_Cacti' },
                { xi.zone.WINDURST_WATERS, 'Kenapa-Keppa' },
                { xi.zone.WINDURST_WATERS, 'Ohbiru-Dohbiru' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.TAHRONGI_CACTUS, 1 } }, ends = true },
            },
        },

        [xi.quest.id.windurst.THE_PROMISE] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.PORT_WINDURST, 'Kohlo-Lakolo' },
                { xi.zone.PORT_WINDURST, 'Pichichi' },
                { xi.zone.PORT_WINDURST, 'Shanruru' },
                { xi.zone.WINDURST_WATERS, 'Chamama' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 4, var = { 'Quest[2][78]Chamama', 1 } },
                { visit = 4, trade = { { xi.item.SHOALWEED, 1 } }, key = xi.keyItem.INVISIBLE_MAN_STICKER },
                { visit = 1, ends = true },
            },
            after  = { { xi.questLog.WINDURST, xi.quest.id.windurst.WILD_CARD } },
        },
    },

    [xi.questLog.JEUNO] =
    {
        [xi.quest.id.jeuno.THE_CLOCKMASTER] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.UPPER_JEUNO, '_6s2' },
                { xi.zone.UPPER_JEUNO, 'Collet' },
            },
            together =
            {
                { visit = 1, ends = true },
            },
            after  = { { xi.questLog.JEUNO, xi.quest.id.jeuno.SAVE_THE_CLOCK_TOWER } },
        },
    },

    [xi.questLog.AHT_URHGAN] =
    {
        [xi.quest.id.ahtUrhgan.SUCH_SWEET_SORROW] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.AHT_URHGAN_WHITEGATE, 'Dabhuh' },
            },
            together =
            {
                { visit = 1, starts = true },
                { visit = 1, trade = { { xi.item.MERROW_SCALE, 1 } }, ends = true },
            },
        },
    },

    [xi.questLog.CRYSTAL_WAR] =
    {
        [xi.quest.id.crystalWar.MESSAGE_ON_THE_WINDS] =
        {
            accept = 1,
            answer = 1,
            visit  =
            {
                { xi.zone.METALWORKS, 'Romualdo' },
                { xi.zone.BATALLIA_DOWNS_S, 'Romualdo' },
                { xi.zone.GRAUBERG_S, 'Childerich' },
                { xi.zone.GRAUBERG_S, 'qm3' },
            },
            together =
            {
                { visit = 1, var = { 'Quest[7][1]Prog', 1 } },
                { visit = 2, starts = true },
                { visit = 3, var = { 'Quest[7][1]Prog', 3 } },
                { visit = 4, var = { 'Quest[7][1]Prog', 4 } },
                { visit = 3, var = { 'Quest[7][1]Prog', 5 } },
                { visit = 2, ends = true },
            },
        },

        [xi.quest.id.crystalWar.THE_FIGHTING_FOURTH] =
        {
            accept = 1,
            answer = 1,
            visit  =
            {
                { xi.zone.THE_ELDIEME_NECROPOLIS_S, 'Turbulent_Storm' },
                { xi.zone.BASTOK_MARKETS_S, 'Adelbrecht' },
                { xi.zone.NORTH_GUSTABERG_S, 'Gebhardt' },
                { xi.zone.NORTH_GUSTABERG_S, 'Roderich' },
                { xi.zone.NORTH_GUSTABERG_S, 'Barricade' },
            },
            together =
            {
                { visit = 2, starts = true },
                { visit = 3, var = { 'Quest[7][7]Prog', 1 } },
                { visit = 4, var = { 'Quest[7][7]Prog', 2 } },
                { visit = 5, var = { 'Quest[7][7]Prog', 3 } },
                { visit = 2, ends = true },
            },
        },

        [xi.quest.id.crystalWar.STEAMED_RAMS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.GARLAIGE_CITADEL_S, 'Randecque' },
                { xi.zone.SOUTHERN_SAN_DORIA_S, 'Mainchelite' },
                { xi.zone.EAST_RONFAURE_S, 'qm3' },
                { xi.zone.EAST_RONFAURE_S, 'qm4' },
                { xi.zone.EAST_RONFAURE_S, 'qm5' },
            },
            together =
            {
                { visit = 1, key = xi.keyItem.RED_RECOMMENDATION_LETTER },
                { visit = 2, starts = true },
                { visit = 3, key = xi.keyItem.CHARRED_PROPELLER },
                { visit = 4, key = xi.keyItem.PIECE_OF_SHATTERED_LUMBER },
                { visit = 5, key = xi.keyItem.OXIDIZED_PLATE },
                { visit = 2, ends = true },
            },
        },
    },
}
