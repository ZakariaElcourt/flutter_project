import sqlite3

connection = sqlite3.connect("learning.db")
print("sqlite", connection.execute("select sqlite_version()").fetchone()[0])
rows = connection.execute(
    "SELECT type, name, sql FROM sqlite_master ORDER BY type, name"
).fetchall()
for kind, name, sql in rows:
    print("---", kind, name)
    print(sql)
print("--- counts")
tables = connection.execute(
    "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
).fetchall()
for (name,) in tables:
    count = connection.execute(f"SELECT COUNT(*) FROM [{name}]").fetchone()[0]
    print(name, count)
