SET FOREIGN_KEY_CHECKS=0;
-- --------------------------------------
-- Table structure for adventurers
-- Characters the server plays by itself, see docs/living-adventurers/design.md
-- --------------------------------------
CREATE TABLE IF NOT EXISTS `adventurers` (
  `charid` int(10) unsigned NOT NULL,
  -- Personality, 0 to 100. Set once when the adventurer is created
  `courage` tinyint(3) unsigned NOT NULL,
  `kindness` tinyint(3) unsigned NOT NULL,
  `curiosity` tinyint(3) unsigned NOT NULL,
  `patience` tinyint(3) unsigned NOT NULL,
  `sociability` tinyint(3) unsigned NOT NULL,
  `favourite_job` tinyint(3) unsigned NOT NULL,
  `second_job` tinyint(3) unsigned NOT NULL,
  -- What it is busy with when nobody needs it
  `errand` varchar(16) NOT NULL DEFAULT '',
  `errand_since` int(10) unsigned NOT NULL DEFAULT '0',
  `trip` text NOT NULL DEFAULT '', -- the rest of its journey, written by adventurers.cpp
  `home_zone` smallint(5) unsigned NOT NULL DEFAULT '0', -- 0 for those who live anywhere
  `last_seen` int(10) unsigned NOT NULL DEFAULT '0', -- when it was last online
  PRIMARY KEY (`charid`),
  CONSTRAINT `fk_adventurers_charid` FOREIGN KEY (`charid`) REFERENCES `chars` (`charid`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- What adventurers remember of players
CREATE TABLE IF NOT EXISTS `adventurer_bonds` (
  `charid` int(10) unsigned NOT NULL,
  `playerid` int(10) unsigned NOT NULL,
  `is_friend` tinyint(1) unsigned NOT NULL DEFAULT '0',
  `met` int(10) unsigned NOT NULL DEFAULT '0',
  `trust` int(10) unsigned NOT NULL DEFAULT '0',
  `last_seen` int(10) unsigned NOT NULL DEFAULT '0',
  `relation` tinyint(3) unsigned NOT NULL DEFAULT '0', -- what they agreed to be, see bonds.lua
  `last_talk` int(10) unsigned NOT NULL DEFAULT '0', -- when it last wrote to them by itself
  PRIMARY KEY (`charid`,`playerid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- What they remember: about a player, or with playerid 0 about their own life
CREATE TABLE IF NOT EXISTS `adventurer_memories` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `charid` int(10) unsigned NOT NULL,
  `playerid` int(10) unsigned NOT NULL,
  `kind` varchar(16) NOT NULL,
  `detail` varchar(200) NOT NULL DEFAULT '',
  `happened` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `who` (`charid`,`playerid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Questions for tools/adventurer_ai.py, and its answers until the game picks them up
CREATE TABLE IF NOT EXISTS `adventurer_chat` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `charid` int(10) unsigned NOT NULL,
  `playerid` int(10) unsigned NOT NULL,
  `kind` varchar(16) NOT NULL,
  `scene` text NOT NULL,
  `asked` int(10) unsigned NOT NULL,
  `answer` text NOT NULL DEFAULT '',
  `answered` int(10) unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Where the tokens went, by day and by kind of chat. stopped counts what the budget did not allow.
CREATE TABLE IF NOT EXISTS `adventurer_ai_usage` (
  `day` date NOT NULL,
  `kind` varchar(16) NOT NULL,
  `calls` int(10) unsigned NOT NULL DEFAULT '0',
  `tokens_in` int(10) unsigned NOT NULL DEFAULT '0',
  `tokens_out` int(10) unsigned NOT NULL DEFAULT '0',
  `stopped` int(10) unsigned NOT NULL DEFAULT '0',
  PRIMARY KEY (`day`,`kind`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS `adventurer_ai_state` (
  `id` tinyint(3) unsigned NOT NULL,
  `seen` int(10) unsigned NOT NULL DEFAULT '0', -- when the program last looked for questions
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
