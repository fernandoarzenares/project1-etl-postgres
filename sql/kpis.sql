-- ================
-- KPIs: DIÁRIOS
-- ================
-- Viagens por dia + Receita por dia
WITH per_day AS (
  SELECT
    d.date AS dt,
    COUNT(*) AS trips,
    SUM(f.total_amount) AS revenue
  FROM marts.fact_trips f
  JOIN marts.dim_datetime d ON d.datetime_id = f.pickup_datetime_id
  GROUP BY 1
)
SELECT * FROM per_day ORDER BY dt;

-- Ticket médio por dia
SELECT
  d.date AS dt,
  AVG(f.total_amount) AS avg_ticket
FROM marts.fact_trips f
JOIN marts.dim_datetime d ON d.datetime_id = f.pickup_datetime_id
GROUP BY 1
ORDER BY dt;

-- ================
-- KPIs: HORÁRIOS
-- ================
-- Distribuição de corridas por hora do dia
SELECT
  d.hour,
  COUNT(*) AS trips
FROM marts.fact_trips f
JOIN marts.dim_datetime d ON d.datetime_id = f.pickup_datetime_id
GROUP BY d.hour
ORDER BY d.hour;

-- Ticket médio por hora
SELECT
  d.hour,
  AVG(f.total_amount) AS avg_ticket
FROM marts.fact_trips f
JOIN marts.dim_datetime d ON d.datetime_id = f.pickup_datetime_id
GROUP BY d.hour
ORDER BY d.hour;

-- ================
-- KPIs: PAGAMENTO
-- ================
-- Mix de pagamento (%)
WITH base AS (
  SELECT payment_type, COUNT(*) AS trips
  FROM marts.fact_trips
  GROUP BY payment_type
)
SELECT
  payment_type,
  trips,
  ROUND(100.0 * trips / SUM(trips) OVER (), 2) AS pct
FROM base
ORDER BY trips DESC;

-- Ticket médio por forma de pagamento
SELECT
  payment_type,
  AVG(total_amount) AS avg_ticket,
  COUNT(*) AS trips
FROM marts.fact_trips
GROUP BY payment_type
ORDER BY trips DESC;

-- ================
-- KPIs: DISTÂNCIA/PREÇO
-- ================
-- Distância média e percentis
SELECT
  ROUND(AVG(trip_distance)::numeric, 2) AS avg_km,
  PERCENTILE_DISC(0.5)  WITHIN GROUP (ORDER BY trip_distance) AS p50_km,
  PERCENTILE_DISC(0.9)  WITHIN GROUP (ORDER BY trip_distance) AS p90_km,
  PERCENTILE_DISC(0.95) WITHIN GROUP (ORDER BY trip_distance) AS p95_km
FROM marts.fact_trips;

-- Valor médio e percentis
SELECT
  ROUND(AVG(total_amount)::numeric, 2) AS avg_total,
  PERCENTILE_DISC(0.5)  WITHIN GROUP (ORDER BY total_amount) AS p50_total,
  PERCENTILE_DISC(0.9)  WITHIN GROUP (ORDER BY total_amount) AS p90_total,
  PERCENTILE_DISC(0.95) WITHIN GROUP (ORDER BY total_amount) AS p95_total
FROM marts.fact_trips;

-- ================
-- “DURAÇÃO” (aprox.) em minutos
-- ================
-- Como não gravamos duração na fato, calculamos na hora via join duplo
SELECT
  AVG(EXTRACT(EPOCH FROM (ddo.ts - dpu.ts)) / 60.0) AS avg_minutes
FROM marts.fact_trips f
JOIN marts.dim_datetime dpu ON dpu.datetime_id = f.pickup_datetime_id
JOIN marts.dim_datetime ddo ON ddo.datetime_id = f.dropoff_datetime_id;

-- Distribuição por hora x dia (calor)
-- (útil para gráficos em BI)
SELECT
  d.hour,
  d.dow,
  COUNT(*) AS trips
FROM marts.fact_trips f
JOIN marts.dim_datetime d ON d.datetime_id = f.pickup_datetime_id
GROUP BY d.hour, d.dow
ORDER BY d.hour, d.dow;
