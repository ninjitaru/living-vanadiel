import mariadb


def migration_name():
    return "Adventurers save their whole journey instead of only where it ends"


def check_preconditions(cur):
    return


def needs_to_run(cur):
    cur.execute("SHOW TABLES LIKE 'adventurers';")
    if not cur.fetchone():
        return False

    cur.execute("SHOW COLUMNS FROM `adventurers` LIKE 'trip';")
    return not cur.fetchone()


def migrate(cur, db):
    try:
        cur.execute("ALTER TABLE `adventurers` DROP COLUMN IF EXISTS `goal_zone`;")
        cur.execute("ALTER TABLE `adventurers` ADD COLUMN `trip` text NOT NULL DEFAULT '';")
        db.commit()
    except mariadb.Error as err:
        print("Something went wrong: {}".format(err))
