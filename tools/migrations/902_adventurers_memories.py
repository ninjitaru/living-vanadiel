import mariadb

TABLES = [
    "CREATE TABLE IF NOT EXISTS `adventurer_memories` ( `id` int(10) unsigned NOT NULL AUTO_INCREMENT, "
    "`charid` int(10) unsigned NOT NULL, `playerid` int(10) unsigned NOT NULL, `kind` varchar(16) NOT NULL, "
    "`detail` varchar(200) NOT NULL DEFAULT '', `happened` int(10) unsigned NOT NULL, PRIMARY KEY (`id`), KEY "
    "`who` (`charid`,`playerid`) ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;",
    "CREATE TABLE IF NOT EXISTS `adventurer_chat` ( `id` int(10) unsigned NOT NULL AUTO_INCREMENT, `charid` "
    "int(10) unsigned NOT NULL, `playerid` int(10) unsigned NOT NULL, `kind` varchar(16) NOT NULL, `scene` "
    "text NOT NULL, `asked` int(10) unsigned NOT NULL, `answer` text NOT NULL DEFAULT '', `answered` int(10) "
    "unsigned NOT NULL DEFAULT '0', PRIMARY KEY (`id`) ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 "
    "COLLATE=utf8mb4_general_ci;",
    "CREATE TABLE IF NOT EXISTS `adventurer_ai_usage` ( `day` date NOT NULL, `kind` varchar(16) NOT NULL, "
    "`calls` int(10) unsigned NOT NULL DEFAULT '0', `tokens_in` int(10) unsigned NOT NULL DEFAULT '0', "
    "`tokens_out` int(10) unsigned NOT NULL DEFAULT '0', `stopped` int(10) unsigned NOT NULL DEFAULT '0', "
    "PRIMARY KEY (`day`,`kind`) ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;",
    "CREATE TABLE IF NOT EXISTS `adventurer_ai_state` ( `id` tinyint(3) unsigned NOT NULL, `seen` int(10) "
    "unsigned NOT NULL DEFAULT '0', PRIMARY KEY (`id`) ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 "
    "COLLATE=utf8mb4_general_ci;",
]


def migration_name():
    return "Adventurers keep memories and relations, and can chat through tools/adventurer_ai.py"


def check_preconditions(cur):
    return


def needs_to_run(cur):
    cur.execute("SHOW TABLES LIKE 'adventurer_bonds';")
    if not cur.fetchone():
        return False

    cur.execute("SHOW COLUMNS FROM `adventurer_bonds` LIKE 'relation';")
    return not cur.fetchone()


def migrate(cur, db):
    try:
        cur.execute(
            "ALTER TABLE `adventurer_bonds` ADD COLUMN `relation` tinyint(3) unsigned NOT NULL DEFAULT '0';"
        )
        cur.execute(
            "ALTER TABLE `adventurer_bonds` ADD COLUMN `last_talk` int(10) unsigned NOT NULL DEFAULT '0';"
        )
        for table in TABLES:
            cur.execute(table)
        db.commit()
    except mariadb.Error as err:
        print("Something went wrong: {}".format(err))
