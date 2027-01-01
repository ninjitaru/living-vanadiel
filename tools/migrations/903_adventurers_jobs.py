import mariadb


def migration_name():
    return "Adventurers choose again what they like to be, now that there are 22 jobs"


def check_preconditions(cur):
    return


# The first adventurers only knew the six basic jobs
def needs_to_run(cur):
    cur.execute("SHOW TABLES LIKE 'adventurers';")
    if not cur.fetchone():
        return False

    cur.execute("SELECT COUNT(*), COALESCE(MAX(favourite_job), 0) FROM adventurers;")
    count, highest = cur.fetchone()
    return count > 0 and 0 < highest <= 6


def migrate(cur, db):
    try:
        cur.execute("UPDATE adventurers SET favourite_job = 0;")
        db.commit()
    except mariadb.Error as err:
        print("Something went wrong: {}".format(err))
