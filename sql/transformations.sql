-- 1) Insere pick/drop timestamps distintos na dim_datetime
WITH normalized AS (
    SELECT DISTINCT
        to_timestamp(pickup_datetime, 'YYYY-MM-DD HH24:MI:SS')  AS ts
    FROM staging.staging_trips
    WHERE pickup_datetime IS NOT NULL
    UNION
    SELECT DISTINCT
        to_timestamp(dropoff_datetime, 'YYYY-MM-DD HH24:MI:SS') AS ts
    FROM staging.staging_trips
    WHERE dropoff_datetime IS NOT NULL
)
INSERT INTO marts.dim_datetime (ts, date, year, month, day, hour, dow)
SELECT
    n.ts,
    DATE(n.ts),
    EXTRACT(YEAR  FROM n.ts)::INT,
    EXTRACT(MONTH FROM n.ts)::INT,
    EXTRACT(DAY   FROM n.ts)::INT,
    EXTRACT(HOUR  FROM n.ts)::INT,
    EXTRACT(DOW   FROM n.ts)::INT
FROM normalized n
LEFT JOIN marts.dim_datetime d ON d.ts = n.ts
WHERE d.datetime_id IS NULL;

-- 2) Carrega fato (idempotente simples: aqui vamos truncar e recriar)
TRUNCATE TABLE marts.fact_trips RESTART IDENTITY;

INSERT INTO marts.fact_trips (
    pickup_datetime_id, dropoff_datetime_id,
    passenger_count, trip_distance, payment_type, total_amount
)
SELECT
    dpu.datetime_id  AS pickup_datetime_id,
    ddo.datetime_id  AS dropoff_datetime_id,
    NULLIF(trim(passenger_count), '')::INT,
    NULLIF(trim(trip_distance),  '')::NUMERIC(10,2),
    NULLIF(trim(payment_type),   ''),
    NULLIF(trim(total_amount),   '')::NUMERIC(10,2)
FROM staging.staging_trips s
JOIN marts.dim_datetime dpu ON dpu.ts = to_timestamp(s.pickup_datetime,  'YYYY-MM-DD HH24:MI:SS')
JOIN marts.dim_datetime ddo ON ddo.ts = to_timestamp(s.dropoff_datetime, 'YYYY-MM-DD HH24:MI:SS');
