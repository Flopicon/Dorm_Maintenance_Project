SELECT VERSION();
SELECT CURRENT_USER();
use dorm_maintenance;
SELECT DATABASE();
SHOW TABLES;

-- =============================================
-- Advanced Database Final Project
-- Team: A06
-- Topic: Dorm Maintenance
-- Role 3: Query Optimization and Data Distribution
-- Author: Meylorng
-- Student ID: e20230260
-- File: 03_query_routing.sql
-- =============================================

-- Reporting query
SELECT
    b.building_id,
    b.building_name,
    wo.status,
    COUNT(*) AS total_work_orders
FROM buildings AS b
JOIN work_orders AS wo
    ON b.building_id = wo.building_id
GROUP BY
    b.building_id,
    b.building_name,
    wo.status
ORDER BY
    b.building_id,
    wo.status;

-- Check existing indexes
    SHOW INDEX FROM work_orders;
  
  
-- EXPLAIN before indexing
EXPLAIN
SELECT
    work_order_id,
    building_id,
    status
FROM work_orders
WHERE building_id = 3
  AND status = 'OPEN';
  
-- Create a composite index
CREATE INDEX idx_work_orders_building_status
ON work_orders (building_id, status);

-- EXPLAIN after indexing
EXPLAIN
SELECT
    work_order_id,
    building_id,
    status
FROM work_orders
WHERE building_id = 3
  AND status = 'OPEN';

-- Display the routing rules
SELECT
    building_id,
    building_name,
    CASE
        WHEN building_id BETWEEN 1 AND 5
            THEN 'SHARD_1'
        WHEN building_id BETWEEN 6 AND 10
            THEN 'SHARD_2'
        ELSE 'UNASSIGNED'
    END AS shard_name
FROM buildings
ORDER BY building_id;

-- Test boundary buildings 5 and 6
SELECT
    b.building_id,
    b.building_name,
    CASE
        WHEN b.building_id BETWEEN 1 AND 5
            THEN 'SHARD_1'
        WHEN b.building_id BETWEEN 6 AND 10
            THEN 'SHARD_2'
    END AS shard_name,
    COUNT(wo.work_order_id) AS total_work_orders
FROM buildings AS b
LEFT JOIN work_orders AS wo
    ON b.building_id = wo.building_id
WHERE b.building_id IN (5, 6)
GROUP BY
    b.building_id,
    b.building_name
ORDER BY b.building_id;

-- Verify total work orders in each shard
SELECT
    CASE
        WHEN b.building_id BETWEEN 1 AND 5
            THEN 'SHARD_1'
        WHEN b.building_id BETWEEN 6 AND 10
            THEN 'SHARD_2'
    END AS shard_name,
    COUNT(DISTINCT b.building_id) AS total_buildings,
    COUNT(wo.work_order_id) AS total_work_orders
FROM buildings AS b
LEFT JOIN work_orders AS wo
    ON b.building_id = wo.building_id
GROUP BY shard_name
ORDER BY shard_name;

-- Cross-shard UNION ALL
SELECT 'SHARD_1' AS shard_name,
       COUNT(*) AS total_work_orders
FROM work_orders
WHERE building_id BETWEEN 1 AND 5

UNION ALL

SELECT 'SHARD_2',
       COUNT(*)
FROM work_orders
WHERE building_id BETWEEN 6 AND 10;

-- Reconciliation
SELECT
    shard_total,
    global_total,
    IF(shard_total = global_total,
       'PASS', 'FAIL') AS result
FROM (
    SELECT SUM(total) AS shard_total
    FROM (
        SELECT COUNT(*) AS total
        FROM work_orders
        WHERE building_id BETWEEN 1 AND 5

        UNION ALL

        SELECT COUNT(*)
        FROM work_orders
        WHERE building_id BETWEEN 6 AND 10
    ) AS shards
) AS s
CROSS JOIN (
    SELECT COUNT(*) AS global_total
    FROM work_orders
) AS g;