-- =========================================
-- A06 DORM MAINTENANCE
-- ROLE 2: MENGSEANG
-- TRANSACTION AND STORED PROCEDURE
-- =========================================

SELECT VERSION();
SELECT CURRENT_USER();
SELECT DATABASE();
SHOW TABLES;
USE dorm_maintenance;
SHOW TABLES;

USE dorm_maintenance;

-- =========================================================
-- SECTION 1: INITIAL DATABASE VERIFICATION
-- =========================================================
-- Check initial record counts
SELECT COUNT(*) AS total_buildings FROM buildings;
SELECT COUNT(*) AS total_rooms FROM rooms;
SELECT COUNT(*) AS total_categories
FROM maintenance_categories;
SELECT COUNT(*) AS total_work_orders FROM work_orders;

-- Check building counters
SELECT
    building_id,
    building_name,
    open_job_count
FROM buildings
ORDER BY building_id;

-- Check work-order status
SELECT
    status,
    COUNT(*) AS total
FROM work_orders
GROUP BY status;

-- Check storage engines
SHOW TABLE STATUS
WHERE Name IN ('buildings', 'work_orders');


-- =========================================================
-- SECTION 2: CREATE STORED PROCEDURE
-- =========================================================

DROP PROCEDURE IF EXISTS create_work_order;

DELIMITER //

CREATE PROCEDURE create_work_order(
    IN p_building_id INT,
    IN p_room_id INT,
    IN p_category_id INT,
    IN p_description VARCHAR(255),
    IN p_priority VARCHAR(20)
)
BEGIN

    -- Automatically rollback on SQL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate building
    IF NOT EXISTS (
        SELECT 1
        FROM buildings
        WHERE building_id = p_building_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Building does not exist';
    END IF;

    -- Validate room and building relationship
    IF NOT EXISTS (
        SELECT 1
        FROM rooms
        WHERE room_id = p_room_id
          AND building_id = p_building_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Room does not belong to this building';
    END IF;

    -- Validate maintenance category
    IF NOT EXISTS (
        SELECT 1
        FROM maintenance_categories
        WHERE category_id = p_category_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Category does not exist';
    END IF;

    -- Start transaction
    START TRANSACTION;

    -- Insert new work order
    INSERT INTO work_orders (
        building_id,
        room_id,
        category_id,
        description,
        priority,
        status
    )
    VALUES (
        p_building_id,
        p_room_id,
        p_category_id,
        p_description,
        p_priority,
        'OPEN'
    );

    -- Increase unfinished job counter
    UPDATE buildings
    SET open_job_count = open_job_count + 1
    WHERE building_id = p_building_id;

    -- Save transaction permanently
    COMMIT;

END //

DELIMITER ;


-- =========================================================
-- SECTION 3: VERIFY STORED PROCEDURE
-- =========================================================

SHOW PROCEDURE STATUS
WHERE Db = 'dorm_maintenance'
AND Name = 'create_work_order';


-- =========================================================
-- SECTION 4: SUCCESSFUL TRANSACTION (COMMIT)
-- =========================================================

-- Select a valid room from Building 1
SET @valid_room_id = (
    SELECT room_id
    FROM rooms
    WHERE building_id = 1
    ORDER BY room_id
    LIMIT 1
);
SELECT @valid_room_id AS valid_room_id;

-- Show state before transaction
SELECT 'BEFORE COMMIT' AS phase;

SELECT
    building_id,
    open_job_count
FROM buildings
WHERE building_id = 1;

SELECT COUNT(*) AS total_work_orders
FROM work_orders;

-- Create a new work order
CALL create_work_order(
    1,
    @valid_room_id,
    1,
    'Air conditioner not cooling - COMMIT test',
    'HIGH'
);

-- Capture committed work-order ID
SET @committed_work_order_id = LAST_INSERT_ID();

-- Show state after transaction
SELECT 'AFTER COMMIT' AS phase;

SELECT
    @committed_work_order_id AS committed_work_order_id;

SELECT
    building_id,
    open_job_count
FROM buildings
WHERE building_id = 1;

SELECT COUNT(*) AS total_work_orders
FROM work_orders;

-- Verify inserted work order
SELECT *
FROM work_orders
WHERE work_order_id = @committed_work_order_id;


-- =========================================================
-- SECTION 5: FAILED OPERATION AND ROLLBACK HANDLER
-- =========================================================

-- This invalid room should trigger an error
-- No data should be inserted or updated

CALL create_work_order(
    1,
    99999,
    1,
    'Invalid room rollback test',
    'LOW'
);

-- Run these verification queries separately
-- after the expected CALL error

SELECT
    building_id,
    open_job_count
FROM buildings
WHERE building_id = 1;

SELECT COUNT(*) AS total_work_orders
FROM work_orders;


-- =========================================================
-- SECTION 6: EXPLICIT TRANSACTION ROLLBACK
-- =========================================================

-- Start manual transaction
START TRANSACTION;

-- Insert temporary work order
INSERT INTO work_orders (
    building_id,
    room_id,
    category_id,
    description,
    priority,
    status
)
VALUES (
    1,
    @valid_room_id,
    1,
    'Manual transaction rollback test',
    'LOW',
    'OPEN'
);

-- Increase building counter temporarily
UPDATE buildings
SET open_job_count = open_job_count + 1
WHERE building_id = 1;

-- Cancel both changes
ROLLBACK;

-- Verify changes were cancelled
SELECT
    building_id,
    open_job_count
FROM buildings
WHERE building_id = 1;

SELECT COUNT(*) AS total_work_orders
FROM work_orders;


-- =========================================================
-- SECTION 7: FINAL DATABASE CONSISTENCY VERIFICATION
-- =========================================================

SELECT
    b.building_id,
    b.building_name,
    b.open_job_count AS recorded_open_jobs,

    COUNT(
        CASE
            WHEN w.status IN ('OPEN', 'IN_PROGRESS')
            THEN 1
        END
    ) AS actual_open_jobs

FROM buildings b

LEFT JOIN work_orders w
    ON b.building_id = w.building_id

GROUP BY
    b.building_id,
    b.building_name,
    b.open_job_count

ORDER BY b.building_id;


-- =========================================================
-- SECTION 8: FINAL COMMITTED ID FOR VICTOR
-- =========================================================

SELECT
    @committed_work_order_id
    AS FINAL_COMMITTED_WORK_ORDER_ID;
    
SELECT *
FROM work_orders
WHERE work_order_id = 2001;

-- Verify stored procedure exists
SHOW PROCEDURE STATUS
WHERE Db = 'dorm_maintenance'
AND Name = 'create_work_order';
