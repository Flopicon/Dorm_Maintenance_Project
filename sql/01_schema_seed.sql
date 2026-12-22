-- =============================================
-- Advanced Database Final Project
-- Team: A06
-- Topic: Dorm Maintenance
-- Role 1: Setup and Concept
-- Author: Hour Samnang
-- Student ID: E20230372
-- File: 01_schema_seed.sql
-- =============================================

USE dorm_maintenance;

SELECT VERSION();
SELECT CURRENT_USER();
SELECT DATABASE();

-- 1. Create buildings table

CREATE TABLE buildings (
    building_id INT AUTO_INCREMENT PRIMARY KEY,
    building_name VARCHAR(100) NOT NULL UNIQUE,
    open_job_count INT NOT NULL DEFAULT 0,

    CONSTRAINT chk_open_job_count
        CHECK (open_job_count >= 0)
) ENGINE=InnoDB;

-- 2. Create rooms table

CREATE TABLE rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    building_id INT NOT NULL,
    room_number VARCHAR(10) NOT NULL,

    CONSTRAINT uq_building_room
        UNIQUE (building_id, room_number),

    CONSTRAINT uq_building_room_id
        UNIQUE (building_id, room_id),

    CONSTRAINT fk_room_building
        FOREIGN KEY (building_id)
        REFERENCES buildings(building_id)
) ENGINE=InnoDB;

-- 3. Create maintenance categories table

CREATE TABLE maintenance_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 4. Create work orders table

CREATE TABLE work_orders (
    work_order_id INT AUTO_INCREMENT PRIMARY KEY,
    building_id INT NOT NULL,
    room_id INT NOT NULL,
    category_id INT NOT NULL,
    description VARCHAR(255) NOT NULL,

    priority ENUM(
        'LOW',
        'MEDIUM',
        'HIGH',
        'URGENT'
    ) NOT NULL DEFAULT 'MEDIUM',

    status ENUM(
        'OPEN',
        'IN_PROGRESS',
        'CLOSED'
    ) NOT NULL DEFAULT 'OPEN',

    created_at DATETIME NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    closed_at DATETIME DEFAULT NULL,

    CONSTRAINT fk_order_building
        FOREIGN KEY (building_id)
        REFERENCES buildings(building_id),

    CONSTRAINT fk_order_room
        FOREIGN KEY (building_id, room_id)
        REFERENCES rooms(building_id, room_id),

    CONSTRAINT fk_order_category
        FOREIGN KEY (category_id)
        REFERENCES maintenance_categories(category_id),

    CONSTRAINT chk_closed_at
        CHECK (
            (status = 'CLOSED' AND closed_at IS NOT NULL)
            OR
            (status IN ('OPEN', 'IN_PROGRESS')
             AND closed_at IS NULL)
        ),

    CONSTRAINT chk_order_dates
        CHECK (
            closed_at IS NULL OR closed_at >= created_at
        )
) ENGINE=InnoDB;

-- 5. Seed buildings

INSERT INTO buildings (building_id, building_name)
VALUES
    (1, 'Dormitory A'),
    (2, 'Dormitory B'),
    (3, 'Dormitory C'),
    (4, 'Dormitory D'),
    (5, 'Dormitory E'),
    (6, 'Dormitory F'),
    (7, 'Dormitory G'),
    (8, 'Dormitory H'),
    (9, 'Dormitory I'),
    (10, 'Dormitory J');
    
-- 6. Seed maintenance categories

INSERT INTO maintenance_categories
    (category_id, category_name)
VALUES
    (1, 'Plumbing'),
    (2, 'Electrical'),
    (3, 'Furniture'),
    (4, 'Air Conditioning'),
    (5, 'General Maintenance');
    
-- 7. Generate 200 rooms

INSERT INTO rooms (room_id, building_id, room_number)
WITH RECURSIVE room_numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1
    FROM room_numbers
    WHERE n < 20
)
SELECT
    (b.building_id - 1) * 20 + r.n,
    b.building_id,
    CONCAT('R', LPAD(r.n, 3, '0'))
FROM buildings b
CROSS JOIN room_numbers r
ORDER BY b.building_id, r.n;

-- 8. Generate 2000 synthetic work orders

INSERT INTO work_orders (
    work_order_id,
    building_id,
    room_id,
    category_id,
    description,
    priority,
    status,
    created_at,
    closed_at
)
WITH RECURSIVE numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1
    FROM numbers
    WHERE n < 200
),
seed_data AS (
    SELECT
        (b.building_id - 1) * 200 + n.n AS order_id,
        b.building_id,
        (b.building_id - 1) * 20
            + MOD(n.n - 1, 20) + 1 AS room_id,
        MOD(n.n + b.building_id, 5) + 1 AS category_id,

        CASE
            WHEN MOD(n.n, 20) = 0 THEN 'URGENT'
            WHEN MOD(n.n, 5) = 0 THEN 'HIGH'
            WHEN MOD(n.n, 3) = 0 THEN 'LOW'
            ELSE 'MEDIUM'
        END AS priority,

        CASE
            WHEN MOD(n.n, 10) < 3 THEN 'OPEN'
            WHEN MOD(n.n, 10) < 5 THEN 'IN_PROGRESS'
            ELSE 'CLOSED'
        END AS job_status,

        DATE_ADD(
            '2026-01-01 08:00:00',
            INTERVAL MOD(n.n * 7 + b.building_id, 300) DAY
        ) AS created_date

    FROM buildings b
    CROSS JOIN numbers n
)
SELECT
    s.order_id,
    s.building_id,
    s.room_id,
    s.category_id,

    CONCAT(c.category_name, ' maintenance request #',
           s.order_id),

    s.priority,
    s.job_status,
    s.created_date,

    CASE
        WHEN s.job_status = 'CLOSED'
        THEN DATE_ADD(s.created_date, INTERVAL 2 DAY)
        ELSE NULL
    END

FROM seed_data s
JOIN maintenance_categories c
    ON s.category_id = c.category_id
ORDER BY s.order_id;

-- 9. Initialize building open-job counters

UPDATE buildings b
SET open_job_count = (
    SELECT COUNT(*)
    FROM work_orders w
    WHERE w.building_id = b.building_id
      AND w.status IN ('OPEN', 'IN_PROGRESS')
)
WHERE b.building_id BETWEEN 1 AND 10;

-- 10. Verify building counter consistency

SELECT
    b.building_id,
    b.building_name,
    b.open_job_count AS stored_count,
    COUNT(w.work_order_id) AS actual_count,
    CASE
        WHEN b.open_job_count = COUNT(w.work_order_id)
        THEN 'PASS'
        ELSE 'FAIL'
    END AS result
FROM buildings b
LEFT JOIN work_orders w
    ON b.building_id = w.building_id
    AND w.status IN ('OPEN', 'IN_PROGRESS')
GROUP BY
    b.building_id,
    b.building_name,
    b.open_job_count
ORDER BY b.building_id;

-- 11. Verify referential integrity

SELECT 'Invalid building' AS integrity_check,
       COUNT(*) AS invalid_records
FROM work_orders w
LEFT JOIN buildings b
    ON w.building_id = b.building_id
WHERE b.building_id IS NULL

UNION ALL

SELECT 'Invalid room or building', COUNT(*)
FROM work_orders w
LEFT JOIN rooms r
    ON w.room_id = r.room_id
    AND w.building_id = r.building_id
WHERE r.room_id IS NULL

UNION ALL

SELECT 'Invalid category', COUNT(*)
FROM work_orders w
LEFT JOIN maintenance_categories c
    ON w.category_id = c.category_id
WHERE c.category_id IS NULL;

-- 12. Verify work-order distribution

SELECT
    building_id,
    COUNT(*) AS total_work_orders,
    SUM(status = 'OPEN') AS open_jobs,
    SUM(status = 'IN_PROGRESS') AS in_progress_jobs,
    SUM(status = 'CLOSED') AS closed_jobs
FROM work_orders
GROUP BY building_id
ORDER BY building_id;