# phonebook.py
import psycopg2
from connect import get_connection


# ==== ВЫЗОВЫ ФУНКЦИЙ ====

def search_contacts(pattern: str):
    """Call the search_by_pattern SQL function."""
    sql = "SELECT * FROM search_by_pattern(%s)"
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, (pattern,))
            rows = cur.fetchall()
            print(f"\nFound {len(rows)} record(s):")
            for row in rows:
                print(f"  ID: {row[0]} | Name: {row[1]} | Phone: {row[2]}")
    except Exception as e:
        print(f"Error: {e}")
    finally:
        conn.close()


def get_page(limit: int, page: int):
    """Call the paginated query function. Page numbering starts from 1."""
    offset = (page - 1) * limit   # страница 1 → offset=0, страница 2 → offset=limit
    sql = "SELECT * FROM get_contacts_paginated(%s, %s)"
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, (limit, offset))
            rows = cur.fetchall()
            print(f"\nPage {page} (limit={limit}, offset={offset}): {len(rows)} record(s)")
            for row in rows:
                print(f"  ID: {row[0]} | Name: {row[1]} | Phone: {row[2]}")
    except Exception as e:
        print(f"Error: {e}")
    finally:
        conn.close()


# ==== ВЫЗОВЫ ПРОЦЕДУР ====

def upsert_contact(name: str, phone: str):
    """Call the upsert_contact stored procedure."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("CALL upsert_contact(%s, %s)", (name, phone))
        conn.commit()
        print(f"Upsert done for '{name}'.")
    except Exception as e:
        conn.rollback()
        print(f"Error: {e}")
    finally:
        conn.close()


def bulk_insert(names: list, phones: list):
    """Call the bulk_insert_contacts stored procedure."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            # Передаём Python-списки как PostgreSQL-массивы
            cur.execute("CALL bulk_insert_contacts(%s, %s)", (names, phones))
            conn.commit()

            # Читаем невалидные данные из временной таблицы
            cur.execute("SELECT * FROM invalid_data")
            bad = cur.fetchall()
            if bad:
                print("\n⚠ Invalid entries (not inserted):")
                for row in bad:
                    print(f"  Name: {row[0]} | Phone: {row[1]}")
            else:
                print("All contacts inserted/updated successfully.")
    except Exception as e:
        conn.rollback()
        print(f"Error: {e}")
    finally:
        conn.close()


def delete_contact(search: str):
    """Call the delete_contact stored procedure."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute("CALL delete_contact(%s)", (search,))
        conn.commit()
        print(f"Delete operation done for '{search}'.")
    except Exception as e:
        conn.rollback()
        print(f"Error: {e}")
    finally:
        conn.close()


# ==== МЕНЮ ====

def display_menu():
    print("\n--- PhoneBook App (Practice 8) ---")
    print("1. Search contact (by name or phone)")
    print("2. Upsert contact (add or update)")
    print("3. Bulk insert from input")
    print("4. View contacts (paginated)")
    print("5. Delete contact (by name or phone)")
    print("0. Exit")


def main():
    while True:
        display_menu()
        choice = input("Select option: ").strip()

        if choice == '1':
            term = input("Enter search term: ")
            search_contacts(term)

        elif choice == '2':
            name = input("Enter name: ")
            phone = input("Enter phone (e.g. +77001234567): ")
            upsert_contact(name, phone)

        elif choice == '3':
            count = int(input("How many contacts to enter? "))
            names, phones = [], []
            for i in range(count):
                names.append(input(f"  Name {i+1}: "))
                phones.append(input(f"  Phone {i+1}: "))
            bulk_insert(names, phones)

        elif choice == '4':
            limit = int(input("Records per page: "))
            page  = int(input("Page number: "))
            get_page(limit, page)

        elif choice == '5':
            search = input("Enter name or phone to delete: ")
            delete_contact(search)

        elif choice == '0':
            print("Closing application...")
            break

        else:
            print("Invalid option. Please try again.")


if __name__ == '__main__':
    main()