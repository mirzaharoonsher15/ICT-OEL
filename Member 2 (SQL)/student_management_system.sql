-- ============================================================================
-- CS-117: Application of ICT — Lab 14: Open-Ended Lab (Class: BESE-17B)
-- Project : Student Management System (SEECS)
-- Role    : Member 2 — Relational Database Design, Queries & DB Security
-- Dialect : MySQL 8.0+ / MariaDB 10.5+
-- ============================================================================
-- Note: Schema, 6 departments, 14 sections, and all 42 student records
--       (IDs 101–142) match Member 1 (Python CLI) and Member 3 (HTML/CSS UI).
--       Demo admin account matches Member 1: admin / Seecs@2026 (PBKDF2-SHA256).
-- ============================================================================

-- 1. DATABASE CREATION
CREATE DATABASE IF NOT EXISTS seecs_sms
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE seecs_sms;

-- Drop existing objects in foreign-key-safe order for clean re-runs
DROP VIEW IF EXISTS v_public_student_directory;
DROP TRIGGER IF EXISTS trg_students_after_insert;
DROP TABLE IF EXISTS audit_logs;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS sections;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS users;

-- ============================================================================
-- 2. TABLE DEFINITIONS (5 Normalized Related Tables + Constraints)
--    Relationships:
--      departments (1) ---> (M) sections
--      sections    (1) ---> (M) students
--      users       (1) ---> (M) audit_logs
-- ============================================================================

-- Table 1: Departments
CREATE TABLE departments (
    dept_id       INT          NOT NULL AUTO_INCREMENT,
    dept_code     VARCHAR(10)  NOT NULL,
    dept_name     VARCHAR(60)  NOT NULL,
    degree_prefix VARCHAR(10)  NOT NULL,
    PRIMARY KEY (dept_id),
    UNIQUE KEY uq_departments_code (dept_code),
    UNIQUE KEY uq_departments_name (dept_name),
    UNIQUE KEY uq_departments_prefix (degree_prefix)
) ENGINE=InnoDB;

-- Table 2: Sections (linked to Departments)
CREATE TABLE sections (
    section_id   INT     NOT NULL AUTO_INCREMENT,
    dept_id      INT     NOT NULL,
    section_name CHAR(1) NOT NULL,
    PRIMARY KEY (section_id),
    UNIQUE KEY uq_dept_section (dept_id, section_name),
    CONSTRAINT fk_sections_department
        FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_section_name
        CHECK (section_name IN ('A', 'B', 'C', 'D', 'E'))
) ENGINE=InnoDB;

-- Table 3: Students (linked to Sections; IDs start at 101)
CREATE TABLE students (
    student_id INT          NOT NULL AUTO_INCREMENT,
    full_name  VARCHAR(80)  NOT NULL,
    email      VARCHAR(100) NOT NULL,
    phone      VARCHAR(15)  NOT NULL,
    section_id INT          NOT NULL,
    semester   TINYINT      NOT NULL DEFAULT 1,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (student_id),
    UNIQUE KEY uq_students_email (email),
    UNIQUE KEY uq_students_phone (phone),
    KEY idx_students_name (full_name),
    KEY idx_students_section (section_id),
    CONSTRAINT fk_students_section
        FOREIGN KEY (section_id) REFERENCES sections(section_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_students_semester
        CHECK (semester BETWEEN 1 AND 8),
    CONSTRAINT chk_students_email_format
        CHECK (email LIKE '%@seecs.edu.pk')
) ENGINE=InnoDB AUTO_INCREMENT=101;

-- Table 4: Users (for role-based login with salted PBKDF2-SHA256 hashes)
CREATE TABLE users (
    user_id       INT                              NOT NULL AUTO_INCREMENT,
    username      VARCHAR(40)                      NOT NULL,
    password_salt CHAR(32)                         NOT NULL,
    password_hash CHAR(64)                         NOT NULL,
    role          ENUM('admin', 'staff', 'viewer') NOT NULL DEFAULT 'viewer',
    is_active     TINYINT(1)                       NOT NULL DEFAULT 1,
    created_at    TIMESTAMP                        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_users_username (username),
    CONSTRAINT chk_users_username_len
        CHECK (CHAR_LENGTH(username) >= 4)
) ENGINE=InnoDB;

-- Table 5: Audit Logs (linked to Users for accountability & tracking)
CREATE TABLE audit_logs (
    log_id           INT                                                      NOT NULL AUTO_INCREMENT,
    user_id          INT                                                      NULL,
    action_type      ENUM('INSERT', 'UPDATE', 'DELETE', 'LOGIN', 'SECURITY') NOT NULL,
    target_table     VARCHAR(40)                                              NOT NULL,
    target_record_id INT                                                      NULL,
    details          VARCHAR(255)                                             NOT NULL,
    logged_at        TIMESTAMP                                                NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id),
    KEY idx_audit_user (user_id),
    CONSTRAINT fk_audit_user
        FOREIGN KEY (user_id) REFERENCES users(user_id)
        ON UPDATE CASCADE
        ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================================
-- 3. SAMPLE DATA INSERTION
-- ============================================================================

-- 3.1 Insert 6 SEECS Departments
INSERT INTO departments (dept_id, dept_code, dept_name, degree_prefix) VALUES
    (1, 'CS', 'Computer Science', 'bscs'),
    (2, 'SE', 'Software Engineering', 'bese'),
    (3, 'DS', 'Data Science', 'bsds'),
    (4, 'AI', 'Artificial Intelligence', 'bsai'),
    (5, 'CE', 'Computer Engineering', 'bsce'),
    (6, 'EE', 'Electrical Engineering', 'bee');

-- 3.2 Insert 14 Sections (matches Dashboard table; EE A and EE C have 0 students)
INSERT INTO sections (section_id, dept_id, section_name) VALUES
    (1, 1, 'A'),
    (2, 1, 'B'),
    (3, 1, 'C'),
    (4, 1, 'D'),
    (5, 1, 'E'),
    (6, 2, 'A'),
    (7, 2, 'B'),
    (8, 3, 'A'),
    (9, 4, 'A'),
    (10, 5, 'A'),
    (11, 6, 'A'),
    (12, 6, 'B'),
    (13, 6, 'C'),
    (14, 6, 'D');

-- 3.3 Insert 42 Students (IDs 101–142; exact match with Member 1 & Member 3)
INSERT INTO students (student_id, full_name, email, phone, section_id, semester) VALUES
    (101, 'Muhammad Haroon Sher Mirza', 'mharoon.bese26seecs@seecs.edu.pk', '0300-1112233', 7, 1),
    (102, 'Arham Javed', 'ajaved.bese26seecs@seecs.edu.pk', '0301-2223344', 7, 1),
    (103, 'Hassan Abbas', 'habbas.bese26seecs@seecs.edu.pk', '0302-3334455', 7, 1),
    (104, 'Muhammad Abdullah Khan Orazkai', 'mabdullah.bese26seecs@seecs.edu.pk', '0303-1823576', 7, 1),
    (105, 'Minahil Farooq', 'mfarooq.bese26seecs@seecs.edu.pk', '0304-1831495', 7, 1),
    (106, 'Mahad Ehtisham Hashmi', 'mhashmi.bese26seecs@seecs.edu.pk', '0305-1839414', 7, 1),
    (107, 'Hafsa Ehtisham', 'hehtisham.bese26seecs@seecs.edu.pk', '0306-1847333', 7, 1),
    (108, 'Syed Haris Ul Haq Aljilani', 'sharis.bese26seecs@seecs.edu.pk', '0307-1855252', 7, 1),
    (109, 'Muneeb Ahmed', 'mahmed.bese26seecs@seecs.edu.pk', '0308-1863171', 7, 1),
    (110, 'Areesha Imran', 'aimran.bese26seecs@seecs.edu.pk', '0309-1871090', 7, 1),
    (111, 'Haniya Rizwan', 'hrizwan.bese26seecs@seecs.edu.pk', '0310-1879009', 7, 1),
    (112, 'Muhammad Ahmad Nasir', 'mahmad.bese26seecs@seecs.edu.pk', '0311-1886928', 7, 1),
    (113, 'Muhammad Hassan', 'mhassan.bese26seecs@seecs.edu.pk', '0312-1894847', 6, 1),
    (114, 'Abdullah Anwar', 'aanwar.bese26seecs@seecs.edu.pk', '0313-1902766', 6, 1),
    (115, 'Yahya Shahzad', 'yshahzad.bese26seecs@seecs.edu.pk', '0314-1910685', 6, 1),
    (116, 'Affan Akbar', 'aakbar.bese26seecs@seecs.edu.pk', '0315-1918604', 6, 1),
    (117, 'Abdul Salam', 'asalam.bscs26seecs@seecs.edu.pk', '0316-1926523', 1, 1),
    (118, 'Arham Idrees', 'aidrees.bscs26seecs@seecs.edu.pk', '0317-1934442', 1, 1),
    (119, 'Muhammad Ahmed Asif', 'mahmed.bscs26seecs@seecs.edu.pk', '0318-1942361', 2, 1),
    (120, 'Sahibzada Hamza', 'shamza.bscs26seecs@seecs.edu.pk', '0319-1950280', 2, 1),
    (121, 'Waheed Ahmed', 'wahmed.bscs26seecs@seecs.edu.pk', '0320-1958199', 2, 1),
    (122, 'Hafiz Shoaib Muhammad', 'hshoaib.bscs26seecs@seecs.edu.pk', '0321-1966118', 3, 1),
    (123, 'Rida Fatima', 'rfatima.bscs26seecs@seecs.edu.pk', '0322-1974037', 3, 1),
    (124, 'Abdul Moiz', 'amoiz.bscs26seecs@seecs.edu.pk', '0323-1981956', 3, 1),
    (125, 'Muhammad Faizan', 'mfaizan.bscs26seecs@seecs.edu.pk', '0324-1989875', 4, 1),
    (126, 'Muhammad Zaid', 'mzaid.bscs26seecs@seecs.edu.pk', '0325-1997794', 4, 1),
    (127, 'Aayan', 'aayan.bscs26seecs@seecs.edu.pk', '0326-2005713', 4, 1),
    (128, 'Hitesh Asnani', 'hasnani.bscs26seecs@seecs.edu.pk', '0327-2013632', 4, 1),
    (129, 'Muhammad Arslan Faisal', 'marslan.bscs26seecs@seecs.edu.pk', '0328-2021551', 5, 1),
    (130, 'Muhammad Fahad Huzaifa', 'mfahad.bscs26seecs@seecs.edu.pk', '0329-2029470', 5, 1),
    (131, 'Abdul Moiz', 'amoiz1.bscs26seecs@seecs.edu.pk', '0330-2037389', 5, 1),
    (132, 'Asad Rehman', 'arehman.bsai26seecs@seecs.edu.pk', '0331-2045308', 9, 1),
    (133, 'Abdul Rafay Kamran', 'akamran.bsai26seecs@seecs.edu.pk', '0332-2053227', 9, 1),
    (134, 'Hassan Nadeem', 'hnadeem.bsds26seecs@seecs.edu.pk', '0333-2061146', 8, 1),
    (135, 'Muhammad Tashfeen Saleem', 'mtashfeen.bsce26seecs@seecs.edu.pk', '0334-2069065', 10, 1),
    (136, 'Muhammad Muneeb Ahsan', 'mmuneeb.bsce26seecs@seecs.edu.pk', '0335-2076984', 10, 1),
    (137, 'Abdullah Rehan', 'arehan.bsce26seecs@seecs.edu.pk', '0336-2084903', 10, 1),
    (138, 'Roshanay Abid', 'roshanay.bsce26seecs@seecs.edu.pk', '0337-2092822', 10, 1),
    (139, 'Eman Naveed', 'enaveed.bsce26seecs@seecs.edu.pk', '0338-2100741', 10, 1),
    (140, 'Faizan Dar', 'fdar.bee26seecs@seecs.edu.pk', '0339-2108660', 14, 1),
    (141, 'Muhammad', 'muhammad.bee26seecs@seecs.edu.pk', '0340-2116579', 14, 1),
    (142, 'Abdul Moeez', 'amoeez.bee26seecs@seecs.edu.pk', '0341-2124498', 12, 1);

-- 3.4 Insert System Users (NEVER store plaintext passwords — salted PBKDF2-SHA256)
--     Demo credentials: admin / Seecs@2026 (same as Member 1 Python CLI)
INSERT INTO users (user_id, username, password_salt, password_hash, role, is_active) VALUES
    (1, 'admin', 'a1b2c3d4e5f60718293a4b5c6d7e8f90', '9e10ac203c2026e215fa4eaaf7093b813abd30e693892d020baec25cb5e71d4e', 'admin', 1),
    (2, 'staff_seecs', '11223344556677889900aabbccddeeff', '0dd2f34c9a3b0f7868509fbf69f9c88e805ba60d7f061c7cbb328b8cc600e941', 'staff', 1),
    (3, 'viewer_seecs', 'ffeeddccbbaa00998877665544332211', 'daa52dae7ef0db2878059c16018ae9d1f0ac7769f150442ac0a08cd44e319566', 'viewer', 1);

-- 3.5 Insert Initial Audit Log Entries
INSERT INTO audit_logs (user_id, action_type, target_table, target_record_id, details) VALUES
    (1, 'LOGIN',    'users',    1,   'Admin authenticated via CLI using salted PBKDF2-SHA256'),
    (1, 'INSERT',   'students', 101, 'Seeded initial Software Engineering Section B records'),
    (2, 'INSERT',   'students', 142, 'Registered latest Electrical Engineering Section B student'),
    (1, 'SECURITY', 'users',    3,   'Configured least-privilege read-only viewer account');

-- ============================================================================
-- 4. RETRIEVAL QUERIES (JOINED, AGGREGATED, FILTERED & SEARCH)
-- ============================================================================

-- Q1: View all students joined with their Department and Section
SELECT
    s.student_id AS id,
    s.full_name,
    s.email,
    d.dept_name AS department,
    sec.section_name AS section,
    s.semester
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id
ORDER BY s.student_id ASC;

-- Q2: Department-wise student count (matches Member 3 Dashboard summary cards)
SELECT
    d.dept_code,
    d.dept_name AS department,
    COUNT(s.student_id) AS total_students
FROM departments d
LEFT JOIN sections sec ON d.dept_id = sec.dept_id
LEFT JOIN students s ON sec.section_id = s.section_id
GROUP BY d.dept_id, d.dept_code, d.dept_name
ORDER BY d.dept_id ASC;

-- Q3: Section-wise student count (includes empty sections EE A & EE C)
SELECT
    d.dept_name AS department,
    sec.section_name AS section,
    COUNT(s.student_id) AS student_count
FROM sections sec
INNER JOIN departments d ON sec.dept_id = d.dept_id
LEFT JOIN students s ON sec.section_id = s.section_id
GROUP BY d.dept_id, d.dept_name, sec.section_id, sec.section_name
ORDER BY d.dept_id ASC, sec.section_name ASC;

-- Q4: Filter students by Department ('Software Engineering')
SELECT
    s.student_id,
    s.full_name,
    s.email,
    sec.section_name AS section,
    s.semester
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id
WHERE d.dept_name = 'Software Engineering'
ORDER BY sec.section_name ASC, s.student_id ASC;

-- Q5: Filter students by Department AND Section ('SE' Section 'B')
SELECT
    s.student_id,
    s.full_name,
    s.email,
    s.phone
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id
WHERE d.dept_code = 'SE' AND sec.section_name = 'B'
ORDER BY s.student_id ASC;

-- Q6: Search student by Name (partial match) OR ID
SELECT
    s.student_id,
    s.full_name,
    d.dept_name AS department,
    sec.section_name AS section,
    s.email
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id
WHERE s.full_name LIKE '%Haroon%' OR s.student_id = 101;

-- Q7: Latest 3 registered students (matches Member 3 Dashboard 'Latest records')
SELECT
    s.student_id,
    s.full_name,
    s.email,
    d.dept_name AS department,
    sec.section_name AS section,
    s.semester
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id
ORDER BY s.student_id DESC
LIMIT 3;

-- Q8: Audit log report joined with Users (without exposing password hashes)
SELECT
    a.log_id,
    COALESCE(u.username, 'system') AS performed_by,
    COALESCE(u.role, 'system') AS role,
    a.action_type,
    a.target_table,
    a.target_record_id,
    a.details,
    a.logged_at
FROM audit_logs a
LEFT JOIN users u ON a.user_id = u.user_id
ORDER BY a.log_id ASC;

-- ============================================================================
-- 5. CRUD OPERATION EXAMPLES (Commented out to preserve clean 42-record seed)
-- ============================================================================
/*
-- CREATE (Add a new student — ID auto-assigned as 143)
INSERT INTO students (full_name, email, phone, section_id, semester)
VALUES ('Zainab Tariq', 'ztariq.bese26seecs@seecs.edu.pk', '0333-9998877', 7, 1);

-- UPDATE (Promote student 101 to semester 2)
UPDATE students
SET semester = 2
WHERE student_id = 101;

-- DELETE (Remove test student 143)
DELETE FROM students
WHERE student_id = 143;
*/

-- ============================================================================
-- 6. DATABASE-LEVEL SECURITY MEASURES
-- ============================================================================
-- Identified Potential Security Risks:
--   1. SQL Injection: Unsanitized user input concatenated into SQL strings.
--   2. Weak / Plaintext Passwords: Storing raw passwords exposes accounts if leaked.
--   3. Unauthorized Access / Over-privileged Accounts: Giving every user root access.
--   4. Missing Audit Trail: No record of who inserted/modified sensitive student data.
--   5. Invalid / Tampered Data: Missing DB-level CHECK/UNIQUE/FOREIGN KEY constraints.

-- Security Measure A: Restricted Public View (Data Minimization)
--   Exposes directory info only; hides phone numbers, users table, salts, and hashes.
CREATE VIEW v_public_student_directory AS
SELECT
    s.student_id,
    s.full_name,
    s.email,
    d.dept_name AS department,
    sec.section_name AS section,
    s.semester
FROM students s
INNER JOIN sections sec ON s.section_id = sec.section_id
INNER JOIN departments d ON sec.dept_id = d.dept_id;

-- Verify the restricted view
SELECT * FROM v_public_student_directory LIMIT 5;

-- Security Measure B: Automated Audit Trigger
--   Automatically logs every new student insertion into audit_logs.
DELIMITER $$
CREATE TRIGGER trg_students_after_insert
AFTER INSERT ON students
FOR EACH ROW
BEGIN
    INSERT INTO audit_logs (user_id, action_type, target_table, target_record_id, details)
    VALUES (NULL, 'INSERT', 'students', NEW.student_id,
            CONCAT('New student registered: ', NEW.full_name));
END$$
DELIMITER ;

-- Security Measure C: Prepared Statement (Prevents SQL Injection)
--   Even if an attacker supplies "' OR '1'='1", it is treated strictly as literal data.
SET @search_term = 'Haroon';
PREPARE stmt_safe_search FROM
    'SELECT student_id, full_name, email, department, section
     FROM v_public_student_directory
     WHERE full_name LIKE CONCAT("%", ?, "%")';
EXECUTE stmt_safe_search USING @search_term;
DEALLOCATE PREPARE stmt_safe_search;

-- Security Measure D: Principle of Least Privilege (RBAC Users — run as DB admin)
/*
-- Read-only viewer: can ONLY read the safe public directory view
CREATE USER IF NOT EXISTS 'sms_viewer'@'localhost' IDENTIFIED BY 'StrongView#2026!';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'sms_viewer'@'localhost';
GRANT SELECT ON seecs_sms.v_public_student_directory TO 'sms_viewer'@'localhost';

-- Application user: CRUD on students & read on lookups, NO DROP/ALTER/GRANT rights
CREATE USER IF NOT EXISTS 'sms_app'@'localhost' IDENTIFIED BY 'StrongApp#2026!';
GRANT SELECT ON seecs_sms.departments TO 'sms_app'@'localhost';
GRANT SELECT ON seecs_sms.sections TO 'sms_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON seecs_sms.students TO 'sms_app'@'localhost';
GRANT SELECT, INSERT ON seecs_sms.audit_logs TO 'sms_app'@'localhost';

FLUSH PRIVILEGES;
*/
