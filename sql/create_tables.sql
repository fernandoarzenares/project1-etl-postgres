-- Schemas
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS marts;

-- Tabelas
-- staging: espelho do CSV (campos como texto para facilitar ingestão)
CREATE TABLE IF NOT EXISTS staging.staging_trips (
    trip_id              TEXT,
    pickup_datetime      TEXT,
    dropoff_datetime     TEXT,
    passenger_count      TEXT,
    trip_distance        TEXT,
    payment_type         TEXT,
    total_amount         TEXT
);

-- Dimensão de tempo
CREATE TABLE IF NOT EXISTS marts.dim_datetime (
    datetime_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ts               TIMESTAMP NOT NULL UNIQUE,
    date             DATE,
    year             INT,
    month            INT,
    day              INT,
    hour             INT,
    dow              INT
);

-- Fato (referencia pick/drop time via chaves para a dimensão)
CREATE TABLE IF NOT EXISTS marts.fact_trips (
    trip_key          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pickup_datetime_id   BIGINT NOT NULL,
    dropoff_datetime_id  BIGINT NOT NULL,
    passenger_count      INT,
    trip_distance        NUMERIC(10,2),
    payment_type         VARCHAR(10),
    total_amount         NUMERIC(10,2),
    CONSTRAINT fk_pickup_dt  FOREIGN KEY (pickup_datetime_id)  REFERENCES marts.dim_datetime(datetime_id),
    CONSTRAINT fk_dropoff_dt FOREIGN KEY (dropoff_datetime_id) REFERENCES marts.dim_datetime(datetime_id)
);


-- Índices úteis para análises (idempotentes)
CREATE INDEX IF NOT EXISTS idx_fact_trips_pickup_dt  ON marts.fact_trips(pickup_datetime_id);
CREATE INDEX IF NOT EXISTS idx_fact_trips_dropoff_dt ON marts.fact_trips(dropoff_datetime_id);
CREATE INDEX IF NOT EXISTS idx_fact_trips_paytype    ON marts.fact_trips(payment_type);
