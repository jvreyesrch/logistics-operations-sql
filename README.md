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

WITH unassigned AS (
	SELECT *
	FROM logistics_operations..trips
	WHERE driver_id IS NULL OR truck_id IS NULL
	-- To get all the entries with missiong driver_id or truck_id
)

SELECT 
	u.trip_id, 
	l.load_id,
	-- replacing the NULL entries with UNASSIGNED/PENDING DISPATCH 
	COALESCE(CAST(driver_id AS VARCHAR(50)),'UNASSIGNED/PENDING DISPATCH') AS driver_status,
	COALESCE(CAST(truck_id AS VARCHAR(50)), 'UNASSIGNED/PENDING DISPATCH') AS truck_status
FROM unassigned u
JOIN logistics_operations..loads l
ON u.load_id = l.load_id

### 2. Asset Failure & Maintenance Downtime Ranking

* **The Business Risk:** Fleet maintenance costs can skyrocket if specific vehicle makes and models suffer from systemic issues. Leadership needs to know exactly which assets are costing the most money and causing the most operational downtime.

* **The SQL Solution:** Consolidated operational maintenance logs using multi-table aggregations to rank vehicle models by total repair costs and cumulative breakdown hours.

* **Key Skills:** `SUM()`, `GROUP BY`, `ORDER BY`.

SELECT 
	tum.truck_id,
	t.make,
	t.model_year,
	--Get the total maintenance cost & total downtime
	ROUND(SUM(maintenance_cost),2) AS total_maintenance_cost,
	ROUND(SUM(downtime_hours),2) AS total_downtime
FROM logistics_operations..truck_utilization_metrics tum
JOIN logistics_operations..trucks t
ON tum.truck_id = t.truck_id
GROUP BY 
	tum.truck_id,
	t.make,
	t.model_year
-- Ordering from highest cost & downtime to lowest.
ORDER BY total_maintenance_cost DESC, total_downtime DESC

### 3. SLA Bottlenecks & Facility Performance

* **The Business Risk:** Excessive "detention time" (trucks stuck waiting at loading docks) kills supply chain efficiency. To optimize the network, management needs to isolate specific facilities that are performing worse than the global network average.

* **The SQL Solution:** Designed a query using an aggregated subquery inside the HAVING clause to dynamically isolate facilities whose average delay times strictly exceed the network baseline.

* **Key Skills:** Subqueries, `AVG()`, `HAVING` clause.

SELECT 
	location_city, 
	location_state, 
	AVG(detention_minutes) AS avg_detention_time
FROM logistics_operations..delivery_events
GROUP BY location_city, location_state
-- filtering the results to only show the rows with above average detention minutes
HAVING AVG(detention_minutes) > (
	SELECT AVG(detention_minutes)
	FROM logistics_operations..delivery_events
)
ORDER BY avg_detention_time DESC

### 4. Tracking Operational Performance Drift

* **The Business Risk:** Operational failures don't happen overnight; efficiency drops gradually. Finding monthly performance trends manually across hundreds of drivers is impossible without advanced analytical functions.

* **The SQL Solution:** Applied the LAG() window function partitioned by driver and ordered by date to compare month-over-month on-time delivery rates, calculating real-time efficiency variance.

* **Key Skills:** Window Functions (`LAG()`, `OVER()`, `PARTITION BY`).

WITH monthly_perf AS (
SELECT 
	driver_id, 
	month, 
	on_time_delivery_rate AS current_month_rate,
	-- using window function to get the previous row to another column for comparison
	LAG(on_time_delivery_rate, 1) OVER (
		PARTITION BY driver_id 
		ORDER BY month
	) AS previous_month_rate
FROM logistics_operations..driver_monthly_metrics
)

SELECT
	driver_id,
	month,
	current_month_rate,
	previous_month_rate,
	-- calculating for variance
	(current_month_rate - previous_month_rate) AS monthly_variance,
	-- categorizing the rows based on the computed variance
	CASE
		WHEN (current_month_rate - previous_month_rate) < 0 THEN 'PERFORMANCE DROP'
		WHEN (current_month_rate - previous_month_rate) > 0 THEN 'IMPROVING'
		ELSE 'STABLE'
	END AS operational_trend
FROM monthly_perf
ORDER BY driver_id, month
