# setup.py
import psycopg2
from config import load_config

def run_sql_file(filename):
    """Execute a .sql file against the database."""
    config = load_config()
    with open(filename, 'r', encoding='utf-8') as f:
        sql = f.read()
    
    conn = psycopg2.connect(**config)
    try:
        with conn.cursor() as cur:
            cur.execute(sql)
        conn.commit()
        print(f"✅ {filename} executed successfully.")
    except Exception as e:
        conn.rollback()
        print(f"❌ Error in {filename}: {e}")
    finally:
        conn.close()

if __name__ == '__main__':
    run_sql_file('functions.sql')
    run_sql_file('procedures.sql')