-- =====================================================================
-- File: 04_verify.sql
-- Role 4: Backup and Restore Verification
-- Owner: e20230078
-- Project: A06 - Dorm Maintenance
-- Purpose: Compare row counts, Role 2's committed work order, building
--          open-job counter, and stored routines between
--          dorm_maintenance and dorm_maintenance_restore.
-- =====================================================================

-- 1. Confirm both schemas exist and inspect core tables
SHOW DATABASES LIKE 'dorm\_maintenance%';
SHOW TABLES FROM dorm_maintenance;
SHOW TABLES FROM dorm_maintenance_restore;

-- 2. Compare record counts across all four core business tables
SELECT 'buildings' AS table_name,
       (SELECT COUNT(*) FROM dorm_maintenance.buildings)         AS source_count,
       (SELECT COUNT(*) FROM dorm_maintenance_restore.buildings) AS restored_count,
       IF((SELECT COUNT(*) FROM dorm_maintenance.buildings) =
          (SELECT COUNT(*) FROM dorm_maintenance_restore.buildings), 'MATCH', 'MISMATCH') AS status
UNION ALL
SELECT 'maintenance_categories',
       (SELECT COUNT(*) FROM dorm_maintenance.maintenance_categories),
       (SELECT COUNT(*) FROM dorm_maintenance_restore.maintenance_categories),
       IF((SELECT COUNT(*) FROM dorm_maintenance.maintenance_categories) =
          (SELECT COUNT(*) FROM dorm_maintenance_restore.maintenance_categories), 'MATCH', 'MISMATCH')
UNION ALL
SELECT 'rooms',
       (SELECT COUNT(*) FROM dorm_maintenance.rooms),
       (SELECT COUNT(*) FROM dorm_maintenance_restore.rooms),
       IF((SELECT COUNT(*) FROM dorm_maintenance.rooms) =
          (SELECT COUNT(*) FROM dorm_maintenance_restore.rooms), 'MATCH', 'MISMATCH')
UNION ALL
SELECT 'work_orders',
       (SELECT COUNT(*) FROM dorm_maintenance.work_orders),
       (SELECT COUNT(*) FROM dorm_maintenance_restore.work_orders),
       IF((SELECT COUNT(*) FROM dorm_maintenance.work_orders) =
          (SELECT COUNT(*) FROM dorm_maintenance_restore.work_orders), 'MATCH', 'MISMATCH');

-- 3. Verify Role 2's committed work order (ID 2001) exists and matches in both schemas
SELECT 'SOURCE' AS db_env,
       wo.work_order_id,
       wo.building_id,
       wo.room_id,
       wo.category_id,
       wo.description,
       wo.priority,
       wo.status,
       wo.created_at,
       wo.closed_at
FROM dorm_maintenance.work_orders wo
WHERE wo.work_order_id = 2001
UNION ALL
SELECT 'RESTORED' AS db_env,
       wo.work_order_id,
       wo.building_id,
       wo.room_id,
       wo.category_id,
       wo.description,
       wo.priority,
       wo.status,
       wo.created_at,
       wo.closed_at
FROM dorm_maintenance_restore.work_orders wo
WHERE wo.work_order_id = 2001;

-- 3b. NULL-safe column-by-column match check for work_order_id = 2001
SELECT IF(
           COUNT(*) = 1
           AND SUM(
               s.building_id   <=> r.building_id
               AND s.room_id   <=> r.room_id
               AND s.category_id <=> r.category_id
               AND s.description <=> r.description
               AND s.priority  <=> r.priority
               AND s.status    <=> r.status
               AND s.created_at <=> r.created_at
               AND s.closed_at <=> r.closed_at
           ) = 1,
           'MATCH',
           'MISMATCH'
       ) AS committed_row_check
FROM dorm_maintenance.work_orders s
JOIN dorm_maintenance_restore.work_orders r
  ON r.work_order_id = s.work_order_id
WHERE s.work_order_id = 2001;

-- 4. Verify the affected building's open-job counter (building_id = 1, Dormitory A)
SELECT 'SOURCE' AS db_env,
       b.building_id,
       b.building_name,
       b.open_job_count,
       (SELECT COUNT(*)
        FROM dorm_maintenance.work_orders wo
        WHERE wo.building_id = b.building_id
          AND wo.status IN ('OPEN', 'IN_PROGRESS')) AS actual_open_jobs
FROM dorm_maintenance.buildings b
WHERE b.building_id = 1
UNION ALL
SELECT 'RESTORED' AS db_env,
       b.building_id,
       b.building_name,
       b.open_job_count,
       (SELECT COUNT(*)
        FROM dorm_maintenance_restore.work_orders wo
        WHERE wo.building_id = b.building_id
          AND wo.status IN ('OPEN', 'IN_PROGRESS')) AS actual_open_jobs
FROM dorm_maintenance_restore.buildings b
WHERE b.building_id = 1;

-- 5. Confirm no rolled-back work order is present in either schema
--    (ID 2002 inferred from work_orders AUTO_INCREMENT=2003 with max row 2001;
--     verify against Role 2's script if a different ID was attempted.)
SELECT 'SOURCE' AS db_env, COUNT(*) AS rolled_back_rows
FROM dorm_maintenance.work_orders
WHERE work_order_id = 2002
   OR description LIKE '%ROLLBACK%'
UNION ALL
SELECT 'RESTORED' AS db_env, COUNT(*) AS rolled_back_rows
FROM dorm_maintenance_restore.work_orders
WHERE work_order_id = 2002
   OR description LIKE '%ROLLBACK%';

-- 6. Compare stored procedures / routines across both schemas
--    (If source lists routines missing in restored, re-export backup.sql with --routines.)
SELECT 'SOURCE' AS db_env, ROUTINE_NAME, ROUTINE_TYPE
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'dorm_maintenance'
UNION ALL
SELECT 'RESTORED' AS db_env, ROUTINE_NAME, ROUTINE_TYPE
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'dorm_maintenance_restore'
ORDER BY ROUTINE_TYPE, ROUTINE_NAME, db_env;
