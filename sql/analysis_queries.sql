-- Task D.1: Total vaccinations and monthly percentage change for 3 months
WITH filtered AS(
  SELECT 
    country_id, 
    date, 
    total_vaccinations
  FROM Vaccination_Record
  WHERE date IN ('2021-05-30', '2021-06-02', '2021-06-03')
),
pivoted AS (
  SELECT 
    country_id,
    MAX(CASE WHEN date = '2021-05-30' THEN total_vaccinations END) AS VOM1,
    MAX(CASE WHEN date = '2021-06-02' THEN total_vaccinations END) AS VOM2,
    MAX(CASE WHEN date = '2021-06-03' THEN total_vaccinations END) AS VOM3
  FROM filtered
  GROUP BY country_id
),
calculated AS (
  SELECT 
    country_id,
    '2021-05-30' AS OM1,
    VOM1,
    '2021-06-02' AS OM2,
    VOM2,
    '2021-06-03' AS OM3,
    VOM3,
    ROUND(1.0 * ((VOM3 - VOM2) / VOM2 - (VOM2 - VOM1) / VOM1), 4) AS percentage_change
  FROM pivoted
  WHERE VOM1 IS NOT NULL AND VOM2 IS NOT NULL AND VOM3 IS NOT NULL
)
SELECT 
  c.name AS "Country Name",
  OM1 AS "Month 1 (OM1)",
  VOM1 AS "Vaccine on OM1 (VOM1)",
  OM2 AS "Month 2 (OM2)",
  VOM2 AS "Vaccine on OM2 (VOM2)",
  OM3 AS "Month 3 (OM3)",
  VOM3 AS "Vaccine on OM3 (VOM3)",
  percentage_change AS "Percentage change of totals"
FROM calculated
JOIN Country c ON calculated.country_id = c.country_id
ORDER BY percentage_change DESC
LIMIT 10;
--Task D.2 – Quarterly Growth Rate Compared to Global Average.
SELECT country_id, date, total_vaccinations
FROM Vaccination_Record
WHERE date BETWEEN '2021-01-01' AND '2021-03-31'
LIMIT 10;
SELECT country_id, date, total_vaccinations
FROM Vaccination_Record
WHERE date BETWEEN '2021-04-01' AND '2021-06-30'
LIMIT 10;
WITH monthly_totals AS (
    SELECT 
        country_id,
        strftime('%Y-%m', date) AS month,
        MAX(total_vaccinations) AS total_vax
    FROM Vaccination_Record
    WHERE total_vaccinations IS NOT NULL
      AND strftime('%Y-%m', date) IN ('2021-05', '2021-06')
    GROUP BY country_id, strftime('%Y-%m', date)
),
pivoted AS (
    SELECT 
        country_id,
        MAX(CASE WHEN month = '2021-05' THEN total_vax END) AS Q1_total,
        MAX(CASE WHEN month = '2021-06' THEN total_vax END) AS Q2_total
    FROM monthly_totals
    GROUP BY country_id
),
country_growth AS (
    SELECT 
        p.country_id,
        ROUND((1.0 * Q2_total - Q1_total) / NULLIF(Q1_total, 0), 4) AS growth_rate
    FROM pivoted p
    WHERE Q1_total IS NOT NULL AND Q2_total IS NOT NULL
),
global_avg AS (
    SELECT 
        ROUND(AVG(growth_rate), 4) AS avg_growth
    FROM country_growth
)
SELECT 
    c.name AS "Country Name",
    'Q2' AS Quarter,
    '2021' AS Year,
    ROUND(g.growth_rate * 100, 2) AS "Growth rate (%)",
    ROUND((g.growth_rate - a.avg_growth) * 100, 2) AS "Difference from global avg (%)"
FROM country_growth g
JOIN Country c ON c.country_id = g.country_id
CROSS JOIN global_avg a
WHERE g.growth_rate > a.avg_growth
ORDER BY "Difference from global avg (%)" DESC
LIMIT 10;
-- Task D.3: Top 5 market share percentages per country per vaccine
WITH country_vaccine_totals AS (
    SELECT
        vr.country_id,
        v.name AS vaccine_type,
        SUM(mv.total_doses) AS vaccine_total
    FROM Manufacturer_Vaccination mv
    JOIN Vaccine v ON mv.vaccine_id = v.vaccine_id
    JOIN Vaccination_Record vr ON mv.record_id = vr.record_id
    GROUP BY vr.country_id, v.name
),
country_totals AS (
    SELECT
        country_id,
        SUM(total_doses) AS total_all
    FROM Manufacturer_Vaccination mv
    JOIN Vaccination_Record vr ON mv.record_id = vr.record_id
    GROUP BY country_id
),
percentages AS (
    SELECT
        cvt.country_id,
        cvt.vaccine_type,
        ROUND(100.0 * cvt.vaccine_total / ct.total_all, 2) AS percentage
    FROM country_vaccine_totals cvt
    JOIN country_totals ct ON cvt.country_id = ct.country_id
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY country_id ORDER BY percentage DESC) AS rn
    FROM percentages
)
SELECT
    c.name AS "Country Name",
    r.vaccine_type AS "Vaccine Type",
    r.percentage AS "Percentage of vaccine type in a country"
FROM ranked r
JOIN Country c ON r.country_id = c.country_id
WHERE rn <= 5
ORDER BY c.name, r.percentage DESC;
--Task D.4 Country-wise Ratio of Administered Vaccines Relative to Global Average by Data Source
WITH monthly_country_source AS (
    SELECT
        vr.country_id,
        strftime('%Y-%m', vr.date) AS month,
        vr.source_url,
        MAX(vr.total_vaccinations) AS country_total
    FROM Vaccination_Record vr
    WHERE vr.total_vaccinations IS NOT NULL
      AND vr.source_url IS NOT NULL
    GROUP BY vr.country_id, month, vr.source_url
),
monthly_global_avg AS (
    SELECT
        month,
        source_url,
        ROUND(AVG(country_total), 2) AS avg_total
    FROM monthly_country_source
    GROUP BY month, source_url
),
final AS (
    SELECT
        mcs.country_id,
        mcs.month,
        mcs.source_url,
        ROUND(1.0 * mcs.country_total / mga.avg_total, 4) AS ratio
    FROM monthly_country_source mcs
    JOIN monthly_global_avg mga
      ON mcs.month = mga.month AND mcs.source_url = mga.source_url
)
SELECT
    c.name AS "Country Name",
    f.month AS "Month",
    f.source_url AS "Source Name (URL)",
    f.ratio AS "Ratio of Administered Vaccines"
FROM final f
JOIN Country c ON c.country_id = f.country_id
ORDER BY f.ratio DESC
LIMIT 20;
--Task d5 :Daily Increments in Full Vaccinations by Top 3 Vaccine Types (2022–2023)
-- Step 1: Get top 3 vaccine types by total people fully vaccinated
WITH top_vaccines AS (
    SELECT v.name AS vaccine_name
    FROM Manufacturer_Vaccination mv
    JOIN Vaccine v ON mv.vaccine_id = v.vaccine_id
    JOIN Vaccination_Record vr ON mv.record_id = vr.record_id
    WHERE vr.date BETWEEN '2022-01-01' AND '2023-12-31'
      AND vr.people_fully_vaccinated IS NOT NULL
    GROUP BY v.name
    ORDER BY SUM(vr.people_fully_vaccinated) DESC
    LIMIT 3
),

-- Step 2: Get daily fully vaccinated counts per vaccine
daily_totals AS (
    SELECT 
        vr.date,
        v.name AS vaccine_name,
        SUM(vr.people_fully_vaccinated) AS total_fully_vax
    FROM Vaccination_Record vr
    JOIN Manufacturer_Vaccination mv ON vr.record_id = mv.record_id
    JOIN Vaccine v ON mv.vaccine_id = v.vaccine_id
    WHERE vr.date BETWEEN '2022-01-01' AND '2023-12-31'
    GROUP BY vr.date, v.name
    HAVING v.name IN (SELECT vaccine_name FROM top_vaccines)
),

-- Step 3: Calculate daily increments
daily_increments AS (
    SELECT 
        date,
        vaccine_name,
        total_fully_vax - LAG(total_fully_vax) OVER (PARTITION BY vaccine_name ORDER BY date) AS daily_increment
    FROM daily_totals
)

-- Step 4: Pivot output
SELECT 
    date,
    MAX(CASE WHEN vaccine_name = (SELECT vaccine_name FROM top_vaccines LIMIT 1 OFFSET 0) THEN daily_increment END) AS "Vaccine Type 1",
    MAX(CASE WHEN vaccine_name = (SELECT vaccine_name FROM top_vaccines LIMIT 1 OFFSET 1) THEN daily_increment END) AS "Vaccine Type 2",
    MAX(CASE WHEN vaccine_name = (SELECT vaccine_name FROM top_vaccines LIMIT 1 OFFSET 2) THEN daily_increment END) AS "Vaccine Type 3"
FROM daily_increments
GROUP BY date
ORDER BY date;
