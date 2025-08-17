-- 1) Nulos em campos críticos
SELECT
  SUM(CASE WHEN pickup_datetime_id IS NULL THEN 1 ELSE 0 END) AS null_pickup_id,
  SUM(CASE WHEN dropoff_datetime_id IS NULL THEN 1 ELSE 0 END) AS null_dropoff_id,
  SUM(CASE WHEN total_amount IS NULL THEN 1 ELSE 0 END)       AS null_total_amount
FROM marts.fact_trips;

-- 2) Valores inválidos / suspeitos
-- Distância não pode ser negativa
SELECT COUNT(*) AS negative_distance
FROM marts.fact_trips
WHERE trip_distance < 0;

-- Valor total não pode ser negativo
SELECT COUNT(*) AS negative_total
FROM marts.fact_trips
WHERE total_amount < 0;

-- 3) Valores “zero” em distância (suspeito em alguns contextos)
SELECT COUNT(*) AS zero_distance
FROM marts.fact_trips
WHERE trip_distance = 0;

-- 4) Formas de pagamento inesperadas
SELECT payment_type, COUNT(*) AS trips
FROM marts.fact_trips
GROUP BY payment_type
HAVING payment_type NOT IN ('CARD','CASH');

-- 5) Duplicidade aproximada na fato
-- (como não carregamos trip_id na fato, usamos um conjunto de colunas)
WITH dup AS (
  SELECT
    pickup_datetime_id, dropoff_datetime_id,
    passenger_count, trip_distance, payment_type, total_amount,
    COUNT(*) AS c
  FROM marts.fact_trips
  GROUP BY 1,2,3,4,5,6
)
SELECT SUM(CASE WHEN c > 1 THEN c ELSE 0 END) AS duplicated_rows
FROM dup;

-- 6) Integridade temporal: duração negativa (dropoff < pickup)
SELECT COUNT(*) AS negative_duration_rows
FROM marts.fact_trips f
JOIN marts.dim_datetime dpu ON dpu.datetime_id = f.pickup_datetime_id
JOIN marts.dim_datetime ddo ON ddo.datetime_id = f.dropoff_datetime_id
WHERE ddo.ts < dpu.ts;
