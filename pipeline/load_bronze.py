import json
import os
import psycopg2
from psycopg2.extras import execute_values
from datetime import datetime
from dotenv import load_dotenv

# --- Load environment variables ---
load_dotenv()

DB_CONFIG = {
    "host": os.getenv("DB_HOST"),
    "port": int(os.getenv("DB_PORT")),
    "dbname": os.getenv("DB_NAME"),
    "user": os.getenv("DB_USER"),
    "password": os.getenv("DB_PASSWORD")
}

NDJSON_DIR = os.getenv("NDJSON_DIR")

# Map NDJSON filenames to bronze tables
RESOURCE_MAP = {
    "Patient.ndjson": "bronze.raw_patient",
    "Encounter.ndjson": "bronze.raw_encounter",
    "Observation.ndjson": "bronze.raw_observation"
}

BATCH_SIZE = 500


def load_ndjson_to_bronze(conn, filepath, table_name):
    """Read an NDJSON file and insert records into the specified bronze table."""
    
    filename = os.path.basename(filepath)
    print(f"\n{'='*60}")
    print(f"Loading: {filename} -> {table_name}")
    print(f"{'='*60}")
    
    records = []
    line_count = 0
    skip_count = 0

    with open(filepath, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            
            line_count += 1
            resource = json.loads(line)
            resource_id = resource.get("id")

            if not resource_id:
                skip_count += 1
                print(f"  WARNING: Skipping record at line {line_count} - no id field")
                continue

            # Store as tuple: (id, full JSON string)
            records.append((resource_id, json.dumps(resource)))

            # Insert in batches
            if len(records) >= BATCH_SIZE:
                insert_batch(conn, table_name, records)
                records = []

    # Insert any remaining records
    if records:
        insert_batch(conn, table_name, records)

    print(f"  Total lines read:    {line_count}")
    print(f"  Skipped (no id):     {skip_count}")
    print(f"  Records loaded:      {line_count - skip_count}")


def insert_batch(conn, table_name, records):
    """Insert a batch of records using ON CONFLICT to handle duplicates."""
    
    sql = f"""
        INSERT INTO {table_name} (id, resource, loaded_at)
        VALUES %s
        ON CONFLICT (id) DO NOTHING
    """
    
    # Add timestamp to each record
    now = datetime.now()
    values = [(r[0], r[1], now) for r in records]

    with conn.cursor() as cur:
        execute_values(cur, sql, values)
    conn.commit()


def verify_counts(conn):
    """Query row counts for all bronze tables."""
    
    print(f"\n{'='*60}")
    print("Verification: Row counts")
    print(f"{'='*60}")
    
    with conn.cursor() as cur:
        for table in RESOURCE_MAP.values():
            cur.execute(f"SELECT COUNT(*) FROM {table}")
            count = cur.fetchone()[0]
            print(f"  {table}: {count} rows")


def main():
    print(f"FHIR Bronze Layer Loader")
    print(f"Started: {datetime.now()}")
    print(f"Source:  {NDJSON_DIR}")
    
    # Connect to PostgreSQL
    conn = psycopg2.connect(**DB_CONFIG)
    print(f"Connected to: {DB_CONFIG['dbname']}")

    try:
        for filename, table_name in RESOURCE_MAP.items():
            filepath = os.path.join(NDJSON_DIR, filename)

            if not os.path.exists(filepath):
                print(f"\n  WARNING: {filepath} not found, skipping.")
                continue

            load_ndjson_to_bronze(conn, filepath, table_name)

        verify_counts(conn)

    finally:
        conn.close()
        print(f"\nCompleted: {datetime.now()}")


if __name__ == "__main__":
    main()