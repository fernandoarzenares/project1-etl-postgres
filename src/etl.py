import os
import sys
import pandas as pd
from sqlalchemy import create_engine, text

PG_USER = os.getenv("PGUSER", "etl_user")
PG_PASS = os.getenv("PGPASS", "etl_pass")
PG_DB   = os.getenv("PGDB",   "etl_db")
PG_HOST = os.getenv("PGHOST", "postgres")
PG_PORT = int(os.getenv("PGPORT", "5432"))

def get_engine():
    url = f"postgresql+psycopg2://{PG_USER}:{PG_PASS}@{PG_HOST}:{PG_PORT}/{PG_DB}"
    return create_engine(url)

def load_csv_to_staging(engine, csv_path: str):
    if not os.path.exists(csv_path):
        raise FileNotFoundError(f"CSV not found: {csv_path}")

    df = pd.read_csv(csv_path)

    # Garante colunas esperadas; adiciona vazias se faltar
    expected_cols = [
        "trip_id","pickup_datetime","dropoff_datetime",
        "passenger_count","trip_distance","payment_type","total_amount"
    ]
    for c in expected_cols:
        if c not in df.columns:
            df[c] = None
    df = df[expected_cols]

    # Converte tudo pra string (staging é texto)
    for c in expected_cols:
        df[c] = df[c].astype(str).where(df[c].notna(), None)

    with engine.begin() as conn:
        conn.execute(text("TRUNCATE TABLE staging.staging_trips;"))
        # Usa schema 'staging', tabela 'staging_trips'
        df.to_sql("staging_trips", con=conn, schema="staging", if_exists="append", index=False)

def run_transformations(engine, sql_path: str):
    if not os.path.exists(sql_path):
        raise FileNotFoundError(f"SQL not found: {sql_path}")
    with open(sql_path, "r", encoding="utf-8") as f:
        sql = f.read()
    with engine.begin() as conn:
        for stmt in [s for s in sql.split(";") if s.strip()]:
            conn.execute(text(stmt))

def main():
    if len(sys.argv) < 2:
        csv_path = "/data/raw/trips_sample.csv"
        print(f"No CSV path provided. Using default: {csv_path}")
    else:
        csv_path = sys.argv[1]

    engine = get_engine()

    print("[1/3] Loading CSV to staging from {0} ...".format(csv_path))
    # Antes de truncar/usar staging, garanta que as tabelas existem:
    print("[2/3] Ensuring base tables exist (create_tables.sql) ...")
    create_sql = "/sql/create_tables.sql"   # <<-- mudou
    if os.path.exists(create_sql):
        run_transformations(engine, create_sql)
    else:
        print(f"Warning: {create_sql} not found. Skipping base DDL.")

    # Carrega CSV para staging
    load_csv_to_staging(engine, csv_path)

    print("[3/3] Running transformations (transformations.sql) ...")
    transf_sql = "/sql/transformations.sql"  # <<-- mudou
    run_transformations(engine, transf_sql)

    print("Done! Check marts.dim_datetime and marts.fact_trips.")

if __name__ == "__main__":
    main()
