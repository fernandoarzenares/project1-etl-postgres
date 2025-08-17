# Project 1 — Python + SQL ETL with Postgres & Docker

## Objective
This project demonstrates a **basic ETL pipeline** built with **Python + SQL** using **Postgres** as the database, all containerized with **Docker Compose**.  

The pipeline:
1. **Extracts** trip data from a CSV file.
2. **Loads** the raw data into a **staging table**.
3. **Transforms** the data into a **star schema** with:
   - `marts.dim_datetime` → time dimension table
   - `marts.fact_trips` → fact table for trips
4. Computes **KPIs** and runs **data quality checks**.

The goal is to practice **data engineering fundamentals**:
- Containerization with Docker
- SQL schema design
- ETL scripts in Python
- KPIs and data quality validations
- Documentation for reproducibility

---

## Tech Stack
- **Python 3.11** (pandas, SQLAlchemy, psycopg2)
- **Postgres 15** (database)
- **pgAdmin 4** (UI to explore Postgres)
- **Docker & Docker Compose**

---

## Project Structure
```
project1-python-sql-etl/
├── docker-compose.yml
├── README.md
├── requirements.txt
├── src/
│   ├── etl.py              # Main ETL pipeline
├── sql/
│   ├── create_tables.sql   # Schemas, tables, indexes
│   ├── transformations.sql # Populate dim_datetime + fact_trips
│   ├── kpis.sql            # Analytical queries
│   └── quality_checks.sql  # Data quality validations
└── data/
    ├── raw/
    │   └── trips_sample.csv # Input CSV file
    └── processed/           # Output KPIs exported as CSV
```

---

## Setup & Usage

### 1. Start services
From the project root:
```bash
docker compose up -d
```

Services started:
- **Postgres** → `localhost:5432`
- **pgAdmin** → [http://localhost:8080](http://localhost:8080)

Credentials:
- Postgres: `etl_user` / `etl_pass`, database `etl_db`
- pgAdmin: `admin@admin.com` / `admin`

---

### 2. Install Python dependencies inside container
```bash
docker compose exec python bash -lc "pip install -r /app/requirements.txt"
```

---

### 3. Run ETL
This loads the CSV into **staging**, builds the **dim_datetime** and **fact_trips** tables:
```bash
docker compose exec python bash -lc "python etl.py /data/raw/trips_sample.csv"
```

Check in pgAdmin:
```sql
SELECT COUNT(*) FROM staging.staging_trips;
SELECT COUNT(*) FROM marts.dim_datetime;
SELECT COUNT(*) FROM marts.fact_trips;
```

---

### 4. Run KPIs
```bash
docker compose exec postgres bash -lc "psql -U etl_user -d etl_db -f /docker-entrypoint-initdb.d/kpis.sql"
```

Example KPIs:
- Trips per day / revenue per day
- Average ticket per hour
- Payment method distribution
- Distance & fare percentiles

---

### 5. Run Data Quality Checks
```bash
docker compose exec postgres bash -lc "psql -U etl_user -d etl_db -f /docker-entrypoint-initdb.d/quality_checks.sql"
```

Checks include:
- Nulls in key fields
- Negative/zero distances or amounts
- Unexpected payment types
- Duplicated fact rows
- Trips with negative duration

---

## Data Model

### Star Schema
- **staging.staging_trips**  
  Raw copy of CSV data (all text columns).

- **marts.dim_datetime**  
  Time dimension derived from pickup & dropoff timestamps.
  - Granularity: timestamp
  - Attributes: date, year, month, day, hour, day of week

- **marts.fact_trips**  
  Fact table with references to `dim_datetime` (pickup & dropoff).
  - passenger_count
  - trip_distance
  - payment_type
  - total_amount

### Diagram (simplified)

```
marts.dim_datetime        marts.fact_trips
-----------------         ----------------
datetime_id (PK)   <--->  pickup_datetime_id (FK)
ts                        dropoff_datetime_id (FK)
date                      passenger_count
year                      trip_distance
month                     payment_type
day                       total_amount
hour
dow
```

---

## Improvements (Next Steps)
- Add **trip duration** as an explicit field in the fact.
- Normalize `payment_type` into its own dimension table.
- Add **unit tests** for transformations.
- Orchestrate with **Airflow** (future projects).
- Automate ingestion from an API or external dataset.

---

## Notes
- Indexes are created inside `create_tables.sql` (no separate `indexes.sql`).
- ETL script is **idempotent**: running it again truncates and reloads the fact.
- CSV format must match expected columns:  
  `trip_id, pickup_datetime, dropoff_datetime, passenger_count, trip_distance, payment_type, total_amount`.

---

## License
This project is provided for learning purposes. Use freely and adapt as needed.
