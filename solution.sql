import sqlite3
from pathlib import Path

DATABASE = Path(__file__).with_name("college.db")


def show_table(title, headers, data):
    print(f"\n--- {title} ---")
    print(" | ".join(headers))
    print("-" * 40)
    for row in data:
        print(" | ".join(str(v) for v in row))


def create_tables(connection):
    connection.execute("PRAGMA foreign_keys = ON;")
    c = connection.cursor()

    c.execute("DROP TABLE IF EXISTS grades")
    c.execute("DROP TABLE IF EXISTS registrations")
    c.execute("DROP TABLE IF EXISTS students")

    c.execute("""
        CREATE TABLE students(
            id INTEGER PRIMARY KEY,
            full_name TEXT NOT NULL,
            age INTEGER
        )
    """)

    c.execute("""
        CREATE TABLE registrations(
            student_id INTEGER,
            course_id INTEGER,
            PRIMARY KEY(student_id, course_id),
            FOREIGN KEY(student_id) REFERENCES students(id)
        )
    """)

    c.execute("""
        CREATE TABLE grades(
            student_id INTEGER,
            course_id INTEGER,
            score REAL,
            PRIMARY KEY(student_id, course_id),
            FOREIGN KEY(student_id, course_id)
                REFERENCES registrations(student_id, course_id)
        )
    """)

    connection.commit()


def add_data(connection):
    c = connection.cursor()

    student_list = [
        (1, "Daniel", 19),
        (2, "Sara", 21),
        (3, "Omar", 22),
    ]

    c.executemany(
        "INSERT INTO students(id, full_name, age) VALUES (?, ?, ?)",
        student_list
    )

    registered = [
        (1, 201),
        (1, 202),
        (2, 201),
        (2, 203),
        (3, 202),
        (3, 203),
    ]

    c.executemany(
        "INSERT INTO registrations(student_id, course_id) VALUES (?, ?)",
        registered
    )

    grade_data = [
        (1, 201, 85),
        (1, 202, 93),
        (2, 201, 78),
        (2, 203, 88),
        (3, 202, 91),
        (3, 203, 91),
    ]

    c.executemany(
        "INSERT INTO grades(student_id, course_id, score) VALUES (?, ?, ?)",
        grade_data
    )

    connection.commit()


def get_max_scores(connection):
    c = connection.cursor()
    c.execute("""
        SELECT g.student_id, g.course_id, g.score
        FROM grades g
        JOIN (
            SELECT student_id, MAX(score) AS max_score
            FROM grades
            GROUP BY student_id
        ) m
        ON g.student_id = m.student_id
        AND g.score = m.max_score
        ORDER BY g.student_id;
    """)
    return c.fetchall()


def get_average_scores(connection):
    c = connection.cursor()
    c.execute("""
        SELECT student_id, ROUND(AVG(score), 2)
        FROM grades
        GROUP BY student_id
        ORDER BY student_id;
    """)
    return c.fetchall()


def run():
    conn = sqlite3.connect(DATABASE)

    try:
        create_tables(conn)
        add_data(conn)

        cursor = conn.cursor()

        for table in ["students", "registrations", "grades"]:
            cursor.execute(f"SELECT * FROM {table}")
            rows = cursor.fetchall()
            headers = [col[0] for col in cursor.description]
            show_table(table, headers, rows)

        max_results = get_max_scores(conn)
        show_table("Maximum score per student",
                   ["student_id", "course_id", "score"],
                   max_results)

        avg_results = get_average_scores(conn)
        show_table("Average score per student",
                   ["student_id", "average_score"],
                   avg_results)

    finally:
        conn.close()


if __name__ == "__main__":
    run()
