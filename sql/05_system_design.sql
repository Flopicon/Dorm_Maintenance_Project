-- =============================================
-- Advanced Database Final Project
-- Team: A06
-- Topic: Dorm Maintenance
-- Role 1: Setup and Concept
-- Author: Hour Samnang
-- Student ID: E20230372
-- File: 05_system_design.sql
-- Concept: Table Partitioning
-- =============================================

USE dorm_maintenance;

-- 1. Create partitioned demonstration table

CREATE TABLE building_partition_demo (
    building_id INT NOT NULL PRIMARY KEY,
    building_name VARCHAR(100) NOT NULL,
    open_job_count INT NOT NULL
)
ENGINE = InnoDB
PARTITION BY RANGE (building_id) (
    PARTITION p_buildings_1_5 VALUES LESS THAN (6),
    PARTITION p_buildings_6_10 VALUES LESS THAN (11)
);

-- 2. Copy sample building data

INSERT INTO building_partition_demo
    (building_id, building_name, open_job_count)
SELECT
    building_id,
    building_name,
    open_job_count
FROM buildings;

-- 3. Verify copied data

SELECT *
FROM building_partition_demo
ORDER BY building_id;

-- 4. Verify partition structure

SELECT
    PARTITION_NAME,
    PARTITION_METHOD,
    PARTITION_EXPRESSION,
    PARTITION_DESCRIPTION
FROM information_schema.PARTITIONS
WHERE TABLE_SCHEMA = 'dorm_maintenance'
  AND TABLE_NAME = 'building_partition_demo'
ORDER BY PARTITION_ORDINAL_POSITION;

-- 5. Verify partition distribution

SELECT 'p_buildings_1_5' AS partition_name,
       COUNT(*) AS total_records
FROM building_partition_demo
PARTITION (p_buildings_1_5)

UNION ALL

SELECT 'p_buildings_6_10',
       COUNT(*)
FROM building_partition_demo
PARTITION (p_buildings_6_10);

-- 6. Test A: Unfiltered SELECT

EXPLAIN
SELECT *
FROM building_partition_demo;

-- 7. Test B: First partition

EXPLAIN
SELECT *
FROM building_partition_demo
WHERE building_id = 3;

-- 8. Test C: Second partition

EXPLAIN
SELECT *
FROM building_partition_demo
WHERE building_id = 8;

-- =============================================
-- TEST RESULTS
-- =============================================

-- Partition creation: PASS
-- Expected: Two RANGE partitions
-- Observed: Two RANGE partitions

-- Record distribution: PASS
-- Expected: Five records per partition
-- Observed: Five records per partition

-- Test A: PASS
-- Expected: Both partitions
-- Observed: p_buildings_1_5, p_buildings_6_10
-- Access type: ALL
-- Estimated rows: 10

-- Test B: PASS
-- Expected: First partition only
-- Observed: p_buildings_1_5
-- Access type: const
-- Estimated rows: 1

-- Test C: PASS
-- Expected: Second partition only
-- Observed: p_buildings_6_10
-- Access type: const
-- Estimated rows: 1

-- Conclusion:
-- RANGE partitioning allows MySQL to skip
-- irrelevant partitions when filtering by
-- the partition key.

-- Trade-off:
-- Partitioning adds maintenance complexity.
-- Queries without partition-key filtering
-- may still access all partitions.

-- Note:
-- This is a separate demonstration table,
-- not a live copy of the business tables.