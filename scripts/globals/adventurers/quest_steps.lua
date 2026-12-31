-----------------------------------
-- Quests for gear that adventurers can do on their own: the answer that accepts the quest, the answer to everything
-- after that, whom to visit in turn, and the quests that have to be done first.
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
        },

        [xi.quest.id.sandoria.THE_SEAMSTRESS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Hanaa_Punaa' },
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
        },

        [xi.quest.id.sandoria.LIZARD_SKINS] =
        {
            accept = 0,
            answer = 0,
            visit  =
            {
                { xi.zone.SOUTHERN_SAN_DORIA, 'Hanaa_Punaa' },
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
        },
    },
}
