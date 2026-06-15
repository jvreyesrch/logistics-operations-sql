# Logistics Network & Asset Resilience Audit
**Tech Stack:** SQL Server (SSMS), Advanced T-SQL, Window Functions
**Dataset** : https://www.kaggle.com/datasets/yogape/logistics-operations-database

## 📌 Project Overview
In a multi-state logistics network, operational disruptions directly hit the bottom line. This project conducts a comprehensive operational audit of a highly normalized, 14-table logistics database. The goal is to isolate systemic failures, catch data quality leaks, identify facility bottlenecks, and track driver performance drift over time to protect service level agreements (SLAs).

---

## 🛠️ Core Business Problems Addressed

### 1. Data Quality Audit & Orphaned Records
* **The Business Risk:** System lag or unassigned trips often result in `NULL` values for drivers or trucks. Standard reports using inner joins completely drop these records, blinding leadership to unfulfilled customer demand.
* **The SQL Solution:** Utilized `LEFT JOIN` and a `CASE WHEN` statement (with data type casting) to explicitly catch and label these gaps as `'UNASSIGNED / PENDING DISPATCH'`.
* **Key Skills:** `LEFT JOIN`, `IS NULL`, `CASE WHEN`, `CAST()`.


### 2. Asset Failure & Maintenance Downtime Ranking

* **The Business Risk:** Fleet maintenance costs can skyrocket if specific vehicle makes and models suffer from systemic issues. Leadership needs to know exactly which assets are costing the most money and causing the most operational downtime.

* **The SQL Solution:** Consolidated operational maintenance logs using multi-table aggregations to rank vehicle models by total repair costs and cumulative breakdown hours.

* **Key Skills:** `SUM()`, `GROUP BY`, `ORDER BY`.


### 3. SLA Bottlenecks & Facility Performance

* **The Business Risk:** Excessive "detention time" (trucks stuck waiting at loading docks) kills supply chain efficiency. To optimize the network, management needs to isolate specific facilities that are performing worse than the global network average.

* **The SQL Solution:** Designed a query using an aggregated subquery inside the HAVING clause to dynamically isolate facilities whose average delay times strictly exceed the network baseline.

* **Key Skills:** Subqueries, `AVG()`, `HAVING` clause.


### 4. Tracking Operational Performance Drift

* **The Business Risk:** Operational failures don't happen overnight; efficiency drops gradually. Finding monthly performance trends manually across hundreds of drivers is impossible without advanced analytical functions.

* **The SQL Solution:** Applied the LAG() window function partitioned by driver and ordered by date to compare month-over-month on-time delivery rates, calculating real-time efficiency variance.

* **Key Skills:** Window Functions (`LAG()`, `OVER()`, `PARTITION BY`).

