--Logistics Operations Data base Project
--Skills used: CTEs, COALESCE, JOINs, CAST, ISNULL, Aggregate Functions, GROUP BY, ORDER BY, subqueries, HAVING, window functions, PARTITION BY, OVER()

--Find the trips that doesn't have assigned trucks/drivers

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

--Asset Failure Ranking: Ranking of the trucks that fails the most and costs the most money in maintenance.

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

--Bottleneck Operations: Facilities whose average detention time is higher than the overall average detention time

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

--Operational Drift Performance: Check the monthly performance of the drivers in terms of on-time delivery date. 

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