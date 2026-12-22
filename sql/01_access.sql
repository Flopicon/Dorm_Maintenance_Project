-- =============================================
-- Advanced Database Final Project
-- Team: A06
-- Topic: Dorm Maintenance
-- Role 1: Setup and Concept
-- Author: Hour Samnang
-- Student ID: E20230372
-- File: 01_access.sql
-- =============================================

-- 1. Create reporting account (run as root)

CREATE USER 'reporting_user'@'%'
IDENTIFIED BY RANDOM PASSWORD;

-- 2. Assign read-only privileges

GRANT SELECT ON dorm_maintenance.*
TO 'reporting_user'@'%';

-- 3. Verify privileges

SHOW GRANTS FOR 'reporting_user'@'%';

GRANT USAGE ON *.* TO 'reporting_user'@'%';
GRANT SELECT ON `dorm_maintenance`.*
TO 'reporting_user'@'%';

-- 4. Permission tests
-- Run the following queries as reporting_user.

USE dorm_maintenance;

SELECT CURRENT_USER();

-- Test 1: Read permission
-- Expected: Success
-- Observed: 10 rows returned (PASS)

SELECT building_id, building_name, open_job_count
FROM buildings
ORDER BY building_id;

-- Test 2: Write permission
-- Expected: UPDATE denied
-- Observed: Error Code 1142 (PASS)

START TRANSACTION;

UPDATE buildings
SET open_job_count = open_job_count + 1
WHERE building_id = 1;

ROLLBACK;

-- Test 3: Verify unchanged data

SELECT building_id, open_job_count
FROM buildings
WHERE building_id = 1;