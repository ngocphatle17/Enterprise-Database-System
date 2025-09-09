import mysql.connector
from mysql.connector import Error

def connect():
    try:
        connection = mysql.connector.connect(
            host='localhost',
            user='simon',
            password='simon',
            database='XYZ_Company_Project'
        )
        if connection.is_connected():
            return connection
    except Error as e:
        print(f"Connection error: {e}")
        return None

def insert_into_table(conn):
    try:
        cursor = conn.cursor()

        cursor.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'XYZ_Company_Project' AND table_type = 'BASE TABLE'
        """)
        all_tables = [row[0] for row in cursor.fetchall()]
        excluded_keywords = ['view', 'WORK_AT', 'WORK_FOR', 'PRODUCT_PART', 'SUPERVISION']
        tables = [t for t in all_tables if not any(excl.lower() in t.lower() for excl in excluded_keywords)]

        if not tables:
            print("No insertable tables found.")
            return

        print("\nTables available for insertion:")
        for i, table in enumerate(tables, start=1):
            print(f"{i}. {table}")

        choice = input("Select a table number to insert into: ")
        if not choice.isdigit() or int(choice) < 1 or int(choice) > len(tables):
            print("Invalid table selection.")
            return

        selected_table = tables[int(choice) - 1]

        cursor.execute(f"""
            SELECT column_name, extra
            FROM information_schema.columns
            WHERE table_schema = 'XYZ_Company_Project' AND table_name = %s
        """, (selected_table,))
        columns = [(col[0], col[1]) for col in cursor.fetchall()]
        insertable_columns = [col[0] for col in columns if "auto_increment" not in col[1].lower()]

        if not insertable_columns:
            print(f"No insertable columns found for table {selected_table}.")
            return

        values = []
        for col in insertable_columns:
            val = input(f"Enter value for {col} (type 'NULL' for null): ")
            values.append(None if val.lower() == 'null' else val)

        placeholders = ', '.join(['%s'] * len(insertable_columns))
        column_names = ', '.join(insertable_columns)
        sql = f"INSERT INTO {selected_table} ({column_names}) VALUES ({placeholders})"
        cursor.execute(sql, values)
        conn.commit()
        print(f"Inserted successfully into {selected_table}.")

    except Error as e:
        print(f"Insert failed: {e}")
    finally:
        cursor.close()

def view_table(conn):
    try:
        cursor = conn.cursor()
        cursor.execute("SELECT table_name FROM information_schema.tables WHERE table_schema = 'XYZ_Company_Project' AND table_type = 'BASE TABLE'")
        tables = [row[0] for row in cursor.fetchall()]

        if not tables:
            print("No tables found.")
            return

        print("\nTables available in the database:")
        for i, table in enumerate(tables, start=1):
            print(f"{i}. {table}")

        choice = input("Select a table number to view: ")
        if not choice.isdigit() or int(choice) < 1 or int(choice) > len(tables):
            print("Invalid selection.")
            return

        selected_table = tables[int(choice) - 1]
        cursor.execute(f"SELECT * FROM {selected_table}")
        rows = cursor.fetchall()

        column_names = [desc[0] for desc in cursor.description]
        print(f"\nContents of {selected_table}:\n")
        print(" | ".join(column_names))
        print("-" * 80)
        for row in rows:
            print(" | ".join(str(item) if item is not None else "NULL" for item in row))

    except Error as e:
        print(f"Error viewing table: {e}")
    finally:
        cursor.close()

def update_table(conn):
    try:
        cursor = conn.cursor()

        cursor.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'XYZ_Company_Project' AND table_type = 'BASE TABLE'
        """)
        all_tables = [row[0] for row in cursor.fetchall()]
        excluded_keywords = ['view', 'WORK_AT', 'WORK_FOR', 'PRODUCT_PART', 'SUPERVISION']
        tables = [t for t in all_tables if not any(excl.lower() in t.lower() for excl in excluded_keywords)]

        if not tables:
            print("No updatable tables found.")
            return

        print("\nTables available to update:")
        for i, table in enumerate(tables, start=1):
            print(f"{i}. {table}")
        choice = input("Select a table number to update: ")

        if not choice.isdigit() or int(choice) < 1 or int(choice) > len(tables):
            print("Invalid selection.")
            return

        selected_table = tables[int(choice) - 1]

        cursor.execute(f"""
            SELECT column_name, extra
            FROM information_schema.columns
            WHERE table_schema = 'XYZ_Company_Project' AND table_name = %s
        """, (selected_table,))
        columns = [(col[0], col[1]) for col in cursor.fetchall()]
        updatable_columns = [col[0] for col in columns if "auto_increment" not in col[1].lower()]

        if not updatable_columns:
            print(f"No updatable columns in {selected_table}.")
            return

        print(f"\nColumns in {selected_table} you can update:")
        for i, col in enumerate(updatable_columns, start=1):
            print(f"{i}. {col}")
        col_choice = input("Select column number to update: ")

        if not col_choice.isdigit() or int(col_choice) < 1 or int(col_choice) > len(updatable_columns):
            print("Invalid column selection.")
            return

        column_to_update = updatable_columns[int(col_choice) - 1]
        new_value = input(f"Enter new value for column '{column_to_update}': ")

        condition = input(f"Enter a condition (e.g., personID = 1) to select rows to update: ")

        sql = f"UPDATE {selected_table} SET {column_to_update} = %s WHERE {condition}"
        cursor.execute(sql, (new_value,))
        conn.commit()

        print(f"{cursor.rowcount} row(s) updated in {selected_table}.")

    except Error as e:
        print(f"Update failed: {e}")
    finally:
        cursor.close()

def delete_from_table(conn):
    try:
        cursor = conn.cursor()
 
        cursor.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'XYZ_Company_Project' AND table_type = 'BASE TABLE'
        """)
        all_tables = [row[0] for row in cursor.fetchall()]
        excluded_keywords = ['view', 'WORK_AT', 'WORK_FOR', 'PRODUCT_PART', 'SUPERVISION']
        tables = [t for t in all_tables if not any(excl.lower() in t.lower() for excl in excluded_keywords)]

        if not tables:
            print("No deletable tables found.")
            return

        print("\nTables available for deletion:")
        for i, table in enumerate(tables, start=1):
            print(f"{i}. {table}")
        choice = input("Select a table number to delete from: ")

        if not choice.isdigit() or int(choice) < 1 or int(choice) > len(tables):
            print("Invalid selection.")
            return

        selected_table = tables[int(choice) - 1]

        cursor.execute(f"""
            SELECT column_name 
            FROM information_schema.columns
            WHERE table_schema = 'XYZ_Company_Project' AND table_name = %s
        """, (selected_table,))
        columns = [col[0] for col in cursor.fetchall()]

        print(f"\nColumns in {selected_table}:")
        for i, col in enumerate(columns, start=1):
            print(f"{i}. {col}")
        col_choice = input("Select a column number to use for deletion: ")

        if not col_choice.isdigit() or int(col_choice) < 1 or int(col_choice) > len(columns):
            print("Invalid column selection.")
            return

        column_to_filter = columns[int(col_choice) - 1]
        value = input(f"Enter value for '{column_to_filter}' to match (type NULL for null): ")

        if value.lower() == "null":
            sql = f"DELETE FROM {selected_table} WHERE {column_to_filter} IS NULL"
            cursor.execute(sql)
        else:
            sql = f"DELETE FROM {selected_table} WHERE {column_to_filter} = %s"
            cursor.execute(sql, (value,))

        conn.commit()
        print(f"{cursor.rowcount} row(s) deleted from {selected_table}.")

    except Error as e:
        print(f"Delete failed: {e}")
    finally:
        cursor.close()

def main():
    while True:
        print("\nMain Menu:")
        print("1. Insert Data")
        print("2. View Table")
        print("3. Update Data")
        print("4. Delete Data")
        print("5. Exit")

        choice = input("Select an option (1-5): ")
        conn = connect()
        if not conn:
            print("Could not connect to the database. Exiting.")
            break

        if choice == "1":
            insert_into_table(conn)
        elif choice == "2":
            view_table(conn)
        elif choice == "3":
            update_table(conn)
        elif choice == "4":
            delete_from_table(conn)
        elif choice == "5":
            print("Exit.")
            conn.close()
            break
        else:
            print("Invalid option.")

        conn.close()

if __name__ == "__main__":
    main()
