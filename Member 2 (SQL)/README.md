# CS-117 Open-Ended Lab — Member 2 (SQL Database & Security)

- **Course:** CS-117: Application of ICT — Lab 14 (Open-Ended Lab)
- **Class:** BESE-17B
- **Project:** Student Management System (SEECS)
- **Role:** Member 2 — Relational Database Design, Queries & DB-Level Security

> All 6 departments, 14 sections, and **42 student records (IDs 101–142)** match Member 1 (`student_management_system.py`) and Member 3 (`records.html`, `dashboard.html`). The demo admin account (`admin` / `Seecs@2026`) also matches Member 1 using salted **PBKDF2-HMAC-SHA256** (100,000 iterations).

---

## Files in This Folder

| File | Description |
| :--- | :--- |
| `student_management_system.sql` | Official **MySQL 8.0+ / MariaDB** script: database creation, 5 normalized tables, constraints, 42 sample students, joined/filtered queries, CRUD examples, security view, audit trigger, prepared statement, and least-privilege RBAC setup. |
| `seecs_sms_verify.db` | Verified **SQLite** database built from the exact same schema and 42 records (used to validate constraints, trigger, and query outputs). |
| `Screenshots/` | 6 screenshots showing database objects, departments/sections, joined student outputs, filters, search, constraint/SQLi tests, restricted view, hashed users, and audit logs. |
| `README.md` | Documentation of schema, relationships, constraints, security risks, and DB-level measures (for Member 3's final report). |

---

## Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    DEPARTMENTS ||--o{ SECTIONS : "has"
    SECTIONS ||--o{ STUDENTS : "contains"
    USERS ||--o{ AUDIT_LOGS : "performs"

    DEPARTMENTS {
        int dept_id PK
        varchar dept_code UK
        varchar dept_name UK
        varchar degree_prefix UK
    }

    SECTIONS {
        int section_id PK
        int dept_id FK
        char section_name
    }

    STUDENTS {
        int student_id PK
        varchar full_name
        varchar email UK
        varchar phone UK
        int section_id FK
        tinyint semester
        timestamp created_at
    }

    USERS {
        int user_id PK
        varchar username UK
        char password_salt
        char password_hash
        enum role
        tinyint is_active
        timestamp created_at
    }

    AUDIT_LOGS {
        int log_id PK
        int user_id FK
        enum action_type
        varchar target_table
        int target_record_id
        varchar details
        timestamp logged_at
    }
```

### Relationships Summary
- **`departments` (1) → (M) `sections`:** Each department has one or more sections (e.g., SE has A and B; EE has A–D).
- **`sections` (1) → (M) `students`:** Each section contains zero or more students (EE A and EE C have 0 students, matching the Dashboard).
- **`users` (1) → (M) `audit_logs`:** Tracks which user performed each recorded database action (`ON DELETE SET NULL` preserves history if a user is removed).

---

## Constraints Applied

- **`PRIMARY KEY` & `AUTO_INCREMENT`:** On all 5 tables (`students.student_id` starts at `101`).
- **`FOREIGN KEY`:**
  - `sections.dept_id → departments.dept_id` (`ON UPDATE CASCADE ON DELETE RESTRICT`)
  - `students.section_id → sections.section_id` (`ON UPDATE CASCADE ON DELETE RESTRICT`)
  - `audit_logs.user_id → users.user_id` (`ON UPDATE CASCADE ON DELETE SET NULL`)
- **`NOT NULL`:** Applied to all required attributes across all tables.
- **`UNIQUE`:** `dept_code`, `dept_name`, `degree_prefix`, `(dept_id, section_name)`, `students.email`, `students.phone`, `users.username`.
- **`CHECK`:**
  - `section_name IN ('A','B','C','D','E')`
  - `semester BETWEEN 1 AND 8`
  - `email LIKE '%@seecs.edu.pk'`
  - `CHAR_LENGTH(username) >= 4`

---

## Identified Security Risks & DB-Level Measures

| Potential Risk | Impact | DB-Level Security Measure Implemented |
| :--- | :--- | :--- |
| **SQL Injection** | Attacker bypasses login or dumps/deletes tables via crafted input like `' OR '1'='1`. | **Prepared Statements** (`PREPARE` / `EXECUTE ... USING`) treat user input strictly as data. Verified returning 0 rows on `' OR '1'='1`. |
| **Weak / Plaintext Passwords** | Database leak exposes every user's credentials immediately. | `users` stores only a random 16-byte **`password_salt`** and 32-byte **PBKDF2-HMAC-SHA256 `password_hash`** (matching Member 1). |
| **Unauthorized / Over-Privileged Access** | Users with `root` access can view private phones or `DROP` tables. | **Restricted View (`v_public_student_directory`)** hides `phone`, `users`, salts, and hashes. **Least-Privilege RBAC** (`sms_viewer` read-only on view; `sms_app` limited CRUD, no `DROP`/`ALTER`/`GRANT`). |
| **Unvalidated / Tampered Data** | Duplicate emails, invalid semesters (e.g., `9`), or orphan section IDs corrupt records. | Enforced **`UNIQUE`**, **`CHECK`**, **`NOT NULL`**, and **`FOREIGN KEY`** constraints at the database engine level (verified all 4 invalid inserts are blocked). |
| **Missing Audit Trail** | Cannot trace who added or changed student records. | **`audit_logs` table** + **`AFTER INSERT` trigger (`trg_students_after_insert`)** automatically logs every new student registration. |

---

## How to Run `student_management_system.sql`

### Option A: MySQL CLI
```bash
mysql -u root -p < student_management_system.sql
```

### Option B: MySQL Workbench / phpMyAdmin
1. Open **MySQL Workbench** (or **phpMyAdmin → Import**).
2. Load `student_management_system.sql`.
3. Execute the entire script — it creates `seecs_sms`, populates all 5 tables (including all 42 students), runs all retrieval queries, creates the security view & trigger, and runs the prepared statement demo.
4. *(Optional, as DB admin)* Uncomment Section 6D to create the least-privilege `sms_viewer` and `sms_app` accounts.

---

## Screenshots Included

1. `Screenshots/01_schema_and_tables.png` — All 5 tables, security view, audit trigger, and exact row counts.
2. `Screenshots/02_departments_and_sections.png` — Departments table and section-wise student counts (including EE A & C with 0 students).
3. `Screenshots/03_students_sample_and_latest.png` — Joined student records sample (first 12) + latest 3 records (142, 141, 140).
4. `Screenshots/04_join_dept_summary_and_filter.png` — `LEFT JOIN` department summary (total = 42) + filtered query for SE Section B (12 students).
5. `Screenshots/05_search_and_security_tests.png` — Name/ID search, SQL Injection defense test, and 4 blocked constraint integrity tests.
6. `Screenshots/06_security_view_users_audit.png` — Restricted public view, hashed `users` table (no plaintext), and `audit_logs` join report.
