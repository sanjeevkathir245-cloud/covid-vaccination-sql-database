# COVID-19 Vaccination Database (SQL / SQLite)

A normalised relational database built from global COVID-19 vaccination data, with analytical SQL to compare countries and vaccines.
Built for **ISYS1055 Database Concepts**, Master of Analytics, RMIT University (2025).

## What I did
1. **Data modelling:** designed an ER model and normalised the raw vaccination data into related tables (countries, vaccines, vaccination records, manufacturer-level doses).
2. **Build:** created the schema and loaded the data in SQLite.
3. **Analysis:** wrote SQL for five business-style questions.

## Questions answered (`sql/analysis_queries.sql`)
| # | Question | Techniques |
|---|---|---|
| D.1 | Which countries had the biggest change in total vaccinations across three dates? | CTEs, CASE pivot, joins |
| D.2 | Which countries' growth rate beat the global average, and by how much? | CTEs, `strftime`, `NULLIF`, CROSS JOIN to an aggregate |
| D.3 | What are the top 5 vaccines by market share in each country? | CTEs, window function `ROW_NUMBER() OVER (PARTITION BY …)` |
| D.4 | How does each country compare with the global average by data source? | Grouped CTEs, ratio to average |
| D.5 | What were the daily increments in full vaccinations for the top 3 vaccines (2022–2023)? | Window function `LAG()`, subqueries, pivot |

## Skills shown
SQL (SQLite), ER modelling, normalisation, CTEs, window functions, conditional aggregation and multi-table joins.

## Data
Public global COVID-19 vaccination data (country-level daily records and vaccinations by manufacturer). The database file is not included because of its size.
