import mariadb


def migration_name():
    return "Adventurers have a home, remember when they were last seen, and make friends"


def check_preconditions(cur):
    return


def needs_to_run(cur):
    cur.execute("SHOW TABLES LIKE 'adventurers';")
    if not cur.fetchone():
        return False

    cur.execute("SHOW COLUMNS FROM `adventurers` LIKE 'last_seen';")
    return not cur.fetchone()


def migrate(cur, db):
    try:
        cur.execute("ALTER TABLE `adventurers` ADD COLUMN `home_zone` smallint(5) unsigned NOT NULL DEFAULT '0';")
        cur.execute("ALTER TABLE `adventurers` ADD COLUMN `last_seen` int(10) unsigned NOT NULL DEFAULT '0';")
        cur.execute(
            "CREATE TABLE IF NOT EXISTS `adventurer_bonds` ("
            "`charid` int(10) unsigned NOT NULL, `playerid` int(10) unsigned NOT NULL, "
            "`is_friend` tinyint(1) unsigned NOT NULL DEFAULT '0', `met` int(10) unsigned NOT NULL DEFAULT '0', "
            "`trust` int(10) unsigned NOT NULL DEFAULT '0', `last_seen` int(10) unsigned NOT NULL DEFAULT '0', "
            "PRIMARY KEY (`charid`,`playerid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;"
        )
        db.commit()
    except mariadb.Error as err:
        print("Something went wrong: {}".format(err))
