ADVANCED DATABASE FINAL PROJECT - A06
DORM MAINTENANCE MANAGEMENT SYSTEM
Institut de Technologie du Cambodge | I4 GIC | 2026-2027
Instructor: OL Phearun
Submission: 29 December 2026

1. TEAM AND FILE OWNERS
-----------------------
Role 1 - Setup, access and system design:
  HOUR SAMNANG   E20230372
  sql/01_schema_seed.sql, sql/01_access.sql, sql/05_system_design.sql
Role 2 - Transaction and workflow:
  BE MENGSEANG   E20230455
  sql/02_workflow.sql
Role 3 - Query optimization and shard routing:
  HENG MEYLORNG  E20230260
  sql/03_query_routing.sql (use the updated 03_query_routing(1).sql)
Role 4 - Backup and restore:
  KHORN VICTOR   E20230078
  sql/04_verify.sql, backup.sql

Assigned distribution exercise: shard routing by building_id.
Selected additional system design concept: RANGE table partitioning.

2. SUBMISSION CONTENTS
----------------------
Final_Project_A06.zip should contain:
  Report.pdf
  Slides.pptx or Slides.pdf (4-6 slides)
  README.txt
  sql/01_schema_seed.sql
  sql/01_access.sql
  sql/02_workflow.sql
  sql/03_query_routing.sql
  sql/04_verify.sql
  sql/05_system_design.sql
  backup.sql (or backups/backup.sql)
  docker-compose.yml, .env.example (supporting setup files)
  evidence/ (R1-R4 test screenshots, if included separately)

The SQL files may be at the package root instead of sql/. Adjust paths
accordingly. Use only the updated Role 3 script, not both revisions.
Report.docx may be included as an editable copy, but the PDF is required.
Do not submit .env, live database files, .git, or passwords. Check SQL scripts,
configuration files and screenshots for exposed credentials before packaging.

3. ENVIRONMENT AND DATABASE CONNECTION
--------------------------------------
Verified project environment:
  Host: Windows 11 laptop; Docker Desktop and Tailscale
  Docker: 29.8.0; Docker Compose: v5.5.1
  MySQL server: 8.4.13 (Docker image mysql:8.4)
  Container: advdb-mysql
  Storage engine: InnoDB; persistent Docker volume
  Primary schema:  dorm_maintenance
  Recovery schema: dorm_maintenance_restore
  Host SQL port:   3307 (mapped to container port 3306)
  Local host:     127.0.0.1
  Original remote Tailscale host: 100.84.170.17
  Client: MySQL Workbench

All teammates used the same MySQL instance, not separate physical servers.
The original host exposed port 3307 on loopback and the Tailscale interface.
Windows Firewall was configured to allow TCP 3307 over Tailscale only.
All three teammates reported successful network connectivity tests.
Remote access requires the host and Tailscale to be online and authorized.
Use the current host's Tailscale IP, not the original IP if it has changed.
Do not expose MySQL to the public Internet.

Existing team accounts: samnang (project administrator), mengseang,
meylorng, victor and reporting_user (read-only reporting).
Root was restricted to the container/local administrative use.
Use the existing private credentials or provision new ones privately.

[TERMINAL / POWERSHELL - recommended setup for a fresh local instance]
From the extracted project directory:
  Copy-Item .env.example .env
Edit .env privately using the keys in the supplied example. Set the database
name to dorm_maintenance, host port to 3307 and private credentials.
Set TAILSCALE_IP to the new host's own Tailscale IP if remote access is needed.
If using only a local instance, remove the Tailscale port-binding entry from
a local copy of docker-compose.yml, leaving 127.0.0.1:3307 -> 3306.
Then run:
  docker compose pull
  docker compose up -d
  docker compose ps

Wait for advdb-mysql to show healthy. Do not recreate or delete an existing
database volume. An existing MySQL 8.4 installation can also be used instead
of Docker, with its own local connection port.

For administrative SQL when root is restricted to the container:
  docker exec -it advdb-mysql mysql -u root -p
Enter the private password at the prompt only. For Workbench:
  Connection method: Standard TCP/IP
  Hostname: 127.0.0.1 (or authorized Tailscale IP)
  Port: 3307
  Username: the privately provisioned project account
  Default schema: dorm_maintenance

[WORKBENCH SQL / ADMINISTRATIVE MYSQL SESSION - recommended]
  SELECT VERSION();
  SELECT CURRENT_USER();
  SELECT @@default_storage_engine;
  CREATE DATABASE IF NOT EXISTS dorm_maintenance;
  CREATE DATABASE IF NOT EXISTS dorm_maintenance_restore;

Use a new disposable instance or clean, empty schemas for the full rerun.
Check both schema names and contents before proceeding. Do not repeat
destructive setup, insert, index creation or restore commands against
the team's live instance. The supplied scripts target the fixed names above.

4. EXACT EXECUTION ORDER - FRESH REPRODUCTION
--------------------------------------------
Run each file/block in the order below. Save query results as needed.
All numbered SQL files are Workbench SQL unless otherwise stated.
Use an administrative connection or a properly authorized project account
for each role. For newly provisioned team accounts, reproduce the original
schema-level privileges below; do not grant unnecessary global privileges.

Step 1: sql/01_schema_seed.sql (Role 1)
  Select dorm_maintenance. Run the schema, synthetic seed data, and
  verification statements once on an empty schema.
  Expected seed row counts:
    buildings                  10
    rooms                     200
    maintenance_categories      5
    work_orders              2000
  All four tables use InnoDB. Each building has 20 rooms and 200 orders.
  Status totals: OPEN 600; IN_PROGRESS 400; CLOSED 1000.
  Each building initially has 100 unfinished jobs (OPEN + IN_PROGRESS).
  Counter consistency: all 10 match. Invalid references: 0.

Step 2: sql/01_access.sql (Role 1)
  Run administrative account creation and GRANT statements using an
  account permitted to create users. Root may use the container session
  if it cannot connect from Workbench. The access script must not contain
  a real password; use a private password or RANDOM PASSWORD when creating
  reporting_user. Keep generated credentials outside the submission.
  The original team grants on dorm_maintenance.* were:
    samnang: ALL PRIVILEGES with GRANT OPTION (schema only)
    mengseang: SELECT, INSERT, UPDATE, DELETE, EXECUTE,
              CREATE ROUTINE, ALTER ROUTINE
    meylorng: SELECT, INSERT, UPDATE, DELETE, CREATE, DROP,
             INDEX, ALTER, CREATE VIEW, SHOW VIEW
    victor: SELECT, LOCK TABLES, SHOW VIEW, TRIGGER
    reporting_user: SELECT only
  Victor also had ALL PRIVILEGES on dorm_maintenance_restore.*.
  Provision these accounts privately if they do not already exist.
  The example team grants are for the isolated classroom project;
  a production deployment should apply tighter least-privilege controls.

  Switch to a separate reporting_user Workbench connection for the
  read/write tests in 01_access.sql. Verify SELECT succeeds (10 buildings).
  Run the write test separately: expected MySQL error 1142 (UPDATE denied).
  Run ROLLBACK separately if the script opened a transaction. Confirm
  no counter changed. Switch back to the project connection afterward.

Step 3: sql/02_workflow.sql (Role 2)
  Use dorm_maintenance. Run Sections 1-4 in the same connection to
  create/verify create_work_order and execute the successful CALL once.
  Preserve @valid_room_id and @committed_work_order_id session variables.
  Expected successful commit: ID 2001, building 1, room 1, category 1,
  HIGH priority, OPEN status; description:
    Air conditioner not cooling - COMMIT test
  Work orders: 2000 -> 2001; Building 1 counter: 100 -> 101.
  The supplied test category is Plumbing, although the description refers
  to air conditioning. This is synthetic data for the transaction test.

  Run Section 5's invalid-room CALL alone. Expected: SQLSTATE 45000
  ("Room does not belong to this building"). This error is intentional;
  continue with the following verification statements separately.
  Run Section 6's explicit START TRANSACTION, INSERT, UPDATE and ROLLBACK
  in order, without switching connections or introducing a COMMIT.
  Then run Sections 7-8. The total must still be 2001, the Building 1
  recorded and actual unfinished-job counts must both be 101, and the
  rolled-back test row must be absent. ID 2002 is an inferred attempted
  ID; auto-increment gaps alone do not prove rollback.

Step 4: sql/03_query_routing.sql (Role 3)
  Use the updated file uploaded as 03_query_routing(1).sql.
  Run the report grouped by building and status. Run SHOW INDEX and
  the baseline EXPLAIN BEFORE the CREATE INDEX command on a fresh schema.
  Create the composite index exactly once:
    CREATE INDEX idx_work_orders_building_status
      ON work_orders (building_id, status);
  Run the subsequent EXPLAIN and remaining routing/reconciliation queries.
  On the already indexed project database, do not recreate the index.
  Instead use the following reconstructed comparison:

    EXPLAIN
    SELECT work_order_id, building_id, status
    FROM work_orders IGNORE INDEX (idx_work_orders_building_status)
    WHERE building_id = 3 AND status = 'OPEN';

    EXPLAIN
    SELECT work_order_id, building_id, status
    FROM work_orders
    WHERE building_id = 3 AND status = 'OPEN';

  Verified baseline estimate: 200 rows (fk_order_room, ref).
  Verified optimized estimate: 60 rows (composite index, ref/covering).
  Estimated row reduction: (200 - 60) / 200 * 100 = 70%.
  This is not a measured 70% reduction in elapsed time.
  Recommended additional check: run the same SELECTs without EXPLAIN
  and append ORDER BY work_order_id to both. Compare results; each
  should return the same 60 OPEN orders for Building 3.

  Expected and observed logical routing after the successful commit:
    SHARD_1: building IDs 1-5, 5 buildings, 1001 orders
    SHARD_2: building IDs 6-10, 5 buildings, 1000 orders
    Boundary ID 5: SHARD_1, 200 orders
    Boundary ID 6: SHARD_2, 200 orders
    UNION ALL: 1001 + 1000 = 2001; global count = 2001; PASS.
  The submitted script uses disjoint ranges on the original table.
  Separate copied shard tables were not created (see limitations).

Step 5: sql/05_system_design.sql (Role 1)
  Create building_partition_demo, a small snapshot of the buildings table.
  Run the INSERT, SHOW CREATE TABLE, partition counts and EXPLAIN tests.
  The primary key is building_id. Expected and observed:
    p_buildings_1_5:  VALUES LESS THAN (6), 5 rows
    p_buildings_6_10: VALUES LESS THAN (11), 5 rows
    Unfiltered EXPLAIN: both partitions, estimated 10 rows
    WHERE building_id = 3: first partition only, estimated 1 row
    WHERE building_id = 8: second partition only, estimated 1 row

  Example verification:
    EXPLAIN SELECT * FROM building_partition_demo;
    EXPLAIN SELECT * FROM building_partition_demo WHERE building_id = 3;
    EXPLAIN SELECT * FROM building_partition_demo WHERE building_id = 8;

  The EXPLAIN partitions column demonstrates partition pruning. These
  partitions exist inside one table on one server, not on two servers.
  The snapshot is not automatically synchronized with the buildings table.
  Do not rerun CREATE TABLE/INSERT over an existing populated demo table.

Step 6: Role 4 backup and recovery (see Section 5 below)
  Export the completed core tables after the single committed workflow
  and index creation. Restore into an empty, separate recovery schema.

Step 7: sql/04_verify.sql (Role 4)
  Run only after both source and recovery schemas contain the same
  final-state dataset. Verify row counts, known committed order 2001,
  NULL-safe match, Building 1 counter, absence of rollback rows, and
  routine metadata. A fresh run's source and backup must come from the
  same snapshot because timestamps may differ from the original dump.

5. BACKUP AND RESTORE
---------------------
Original verified artifacts:
  backup.sql is the supplied logical dump from MySQL server 8.4.13;
  the header identifies a MySQL 8.0.43 dump client. It contains structure
  and data for buildings, rooms, maintenance_categories and work_orders.
  Indexes and foreign keys are included. It excludes the partition demo
  and does not contain the CREATE PROCEDURE definition of create_work_order.
  The exact original export/import commands were not recorded. The
  following Workbench and terminal workflows are RECOMMENDED reproducible
  commands, not a claim about the commands originally executed.

Choose ONE backup/restore method below.

A. [WORKBENCH - recommended export/import]
  1. Connect to the source schema after Steps 1-5.
  2. Open Server > Data Export.
  3. Select dorm_maintenance and only the four core business tables.
  4. Choose Dump Structure and Data and Export to Self-Contained File.
  5. Use backup_reproduced.sql for a new export; preserve backup.sql.
     Do not include CREATE SCHEMA or a USE statement that selects the source.
     For the original core-only scope, leave routine export disabled.
  6. Start Export and check for success.
  7. Create dorm_maintenance_restore if it does not exist. Confirm empty.
  8. Open Server > Data Import, choose Import from Self-Contained File,
     select backup_reproduced.sql and set Default Target Schema to
     dorm_maintenance_restore. Confirm the target before starting.
  9. Start Import. Refresh schemas and run 04_verify.sql.

B. [TERMINAL / POWERSHELL - recommended Docker equivalent]
  Run from the project root. Passwords are entered only at prompts.
  Generate a new dump inside the container to avoid PowerShell encoding
  issues and preserve the submitted backup:
    docker exec -it advdb-mysql sh
  At the container shell, run this as one line:
    mysqldump -u root -p --single-transaction --no-tablespaces --set-gtid-purged=OFF dorm_maintenance buildings rooms maintenance_categories work_orders > /tmp/a06-backup.sql
  Check that mysqldump completed successfully, then:
    exit
  Back in PowerShell:
    docker cp advdb-mysql:/tmp/a06-backup.sql .\backup_reproduced.sql
    docker cp .\backup_reproduced.sql advdb-mysql:/tmp/a06-restore.sql
    docker exec -it advdb-mysql mysql -u root -p
  At the mysql> prompt (not PowerShell):
    CREATE DATABASE IF NOT EXISTS dorm_maintenance_restore;
    SHOW TABLES FROM dorm_maintenance_restore;
  Stop if it is not empty. In a separate clean recovery schema:
    USE dorm_maintenance_restore;
    SELECT DATABASE();
    SOURCE /tmp/a06-restore.sql;
    SHOW TABLES;
    EXIT;
  Run 04_verify.sql in Workbench.

C. [OPTIONAL - restore the supplied original backup.sql]
  Instead of generating a fresh dump, use the supplied backup for
  examination of the original final-state data. It contains DROP TABLE
  statements, so import it only into an empty disposable target.
  Copy the original backup instead of backup_reproduced.sql in Method B,
  or select it during the Workbench import. Check that it does not switch
  back to the source schema.
  For a standalone original-snapshot demonstration on a fresh instance,
  import the same supplied backup into BOTH empty primary and recovery
  schemas, selecting each target explicitly. Skip seed, workflow CALL and
  index creation, since the dump already contains their resulting data
  and index. This demonstrates snapshot restoration, not original
  transaction execution. Routines will be absent in both unless installed
  separately. The partition demo is not included in the dump.
  Do not compare a newly generated committed row with the old supplied
  dump as if they were the same transaction snapshot.

Expected recovery verification (original project data):
  Table                       Source     Restored     Result
  buildings                   10         10           MATCH
  rooms                       200        200          MATCH
  maintenance_categories      5          5            MATCH
  work_orders                 2001       2001         MATCH
  Committed ID 2001: present in both; displayed row values match.
  Building 1: stored and actual unfinished jobs = 101 in both.
  Rolled-back rows: 0 in both.
  Stored routines: source create_work_order exists; original dump does
  not include its definition. Routine visibility depends on privileges.
  A complete application recovery would also export routines (e.g.
  --routines with a sufficiently privileged account) and verify the
  restored procedure and its definer/security configuration. A routine-
  enabled export would be an improved backup, not the original artifact.

6. VERIFIED RESULTS, EVIDENCE AND LIMITATIONS
---------------------------------------------
Evidence folders use R1_, R2_, R3_ and R4_ prefixes. Refer to Report.pdf
for the figures, ERD, actual deployment, proposed two-server routing,
and detailed results.

  - Role 1: core table creation, seed counts, integrity checks, reporting
    SELECT allowed / UPDATE denied, and partition-pruning outputs.
  - Role 2: procedure exists, committed work order 2001 persists,
    counter consistency and absence of rollback records. The supplied
    transaction evidence verifies final state. The original before/after
    and transient rollback screenshots and invalid-room error were not
    captured. The earlier seed values are established by Role 1.
  - Role 3: report, composite index, EXPLAIN estimates, building 5/6
    boundary test, UNION ALL and reconciliation PASS. The original
    pre-index screenshot is missing; IGNORE INDEX reconstructed the
    baseline on the final dataset. Results-equivalence comparison above
    is recommended, not an independently captured original test.
  - Role 4: recovery tables and row counts, committed-row details,
    counter, rollback absence and routine verification. The backup
    restores the core data but not the stored procedure.

The teacher's brief asks for two copied shard tables. Our submitted
routing SQL uses CASE and disjoint WHERE ranges on a shared table, so it
validates logical routing and counts but does not fully demonstrate
the separate-table requirement. The two-server design is proposed only.
With physical sharding, the application would send building-specific
queries to the correct server and combine both servers for global
reports. Cross-server consistency, failures and moving shard keys need
additional handling. Partition pruning is separate from sharding;
queries without a suitable key filter may access both partitions.
The partition demo uses ten rows and does not measure runtime gains.
The laptop is a single point of failure and must remain online.
No full production deployment, failover, or measured performance
benchmark is claimed. Optimizer estimates can vary with data and statistics.

7. REFERENCES
--------------
OL Phearun, Advanced Database Final Project - Student Brief, pp. 1-2,
5-7 (required files, A06 shard routing, presentation, partitioning).
MySQL 8.4 Reference Manual:
  EXPLAIN Output Format:
    https://dev.mysql.com/doc/refman/8.4/en/explain-output.html
  Partition Pruning:
    https://dev.mysql.com/doc/refman/8.4/en/partitioning-pruning.html
  mysqldump:
    https://dev.mysql.com/doc/refman/8.4/en/mysqldump.html
  InnoDB Transaction Model:
    https://dev.mysql.com/doc/refman/8.4/en/innodb-transaction-model.html

END OF README
