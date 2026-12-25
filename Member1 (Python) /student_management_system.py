import hashlib
import hmac
import json
import os
import re
import secrets

DATA_FILE = "students.json"
USERS_FILE = "users.json"

DEPARTMENTS = [
    "Computer Science",
    "Software Engineering",
    "Data Science",
    "Artificial Intelligence",
    "Computer Engineering",
    "Electrical Engineering",
]


def hash_password(password: str, salt_hex: str | None = None) -> dict:
    salt = bytes.fromhex(salt_hex) if salt_hex else secrets.token_bytes(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, 100_000)
    return {"salt": salt.hex(), "hash": digest.hex()}


def verify_password(password: str, salt_hex: str, expected_hash_hex: str) -> bool:
    computed = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), bytes.fromhex(salt_hex), 100_000)
    return hmac.compare_digest(computed.hex(), expected_hash_hex)


def load_users() -> dict:
    if os.path.exists(USERS_FILE):
        with open(USERS_FILE, "r", encoding="utf-8") as f:
            return json.load(f)
    # Seeded demo admin account (password: Seecs@2026)
    users = {"admin": hash_password("Seecs@2026")}
    with open(USERS_FILE, "w", encoding="utf-8") as f:
        json.dump(users, f, indent=2)
    return users


def cli_login(users: dict) -> str | None:
    print("\n=== Student Management System (SEECS) - CLI Login ===")
    print("Rule: Username >= 4 chars, Password >= 8 chars.")
    for attempt in range(1, 4):
        username = input("Username: ").strip()
        password = input("Password: ").strip()

        if len(username) < 4 or len(password) < 8:
            print(f"[Validation Failed] Attempt {attempt}/3: Username must be >= 4 chars and password >= 8 chars.")
            continue

        user_rec = users.get(username)
        if user_rec and verify_password(password, user_rec["salt"], user_rec["hash"]):
            print(f"[OK] Welcome, {username}!")
            return username

        print(f"[Auth Failed] Attempt {attempt}/3: Invalid username or password.")

    print("[Locked] Too many failed login attempts.")
    return None


def seed_students() -> list[dict]:
    return [
        {
            "id": 101,
            "name": "Muhammad Haroon Sher Mirza",
            "email": "mharoon.bese26seecs@seecs.edu.pk",
            "phone": "0300-1112233",
            "department": "Software Engineering",
            "section": "B",
            "semester": 1,
        },
        {
            "id": 102,
            "name": "Arham Javed",
            "email": "ajaved.bese26seecs@seecs.edu.pk",
            "phone": "0301-2223344",
            "department": "Software Engineering",
            "section": "B",
            "semester": 1,
        },
        {
            "id": 103,
            "name": "Hassan Abbas",
            "email": "habbas.bese26seecs@seecs.edu.pk",
            "phone": "0302-3334455",
            "department": "Software Engineering",
            "section": "B",
            "semester": 1,
        },
    ]


def load_students() -> list[dict]:
    if not os.path.exists(DATA_FILE):
        data = seed_students()
        save_students(data)
        return data
    with open(DATA_FILE, "r", encoding="utf-8") as f:
        return json.load(f)


def save_students(students: list[dict]) -> None:
    with open(DATA_FILE, "w", encoding="utf-8") as f:
        json.dump(students, f, indent=2)


def validate_name(name: str) -> str | None:
    cleaned = " ".join(name.strip().split())
    if not re.fullmatch(r"[A-Za-z .'-]{2,80}", cleaned):
        return None
    return cleaned


def validate_email(email: str) -> str | None:
    cleaned = email.strip().lower()
    if not re.fullmatch(r"[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}", cleaned):
        return None
    return cleaned


def validate_phone(phone: str) -> str | None:
    cleaned = phone.strip()
    if not re.fullmatch(r"03\d{2}-?\d{7}", cleaned):
        return None
    return cleaned


def prompt_department(current: str | None = None) -> str:
    print("Departments:")
    for i, dept in enumerate(DEPARTMENTS, start=1):
        print(f"  {i}. {dept}")
    while True:
        raw = input(f"Choose department [1-{len(DEPARTMENTS)}]" + (f" ({current})" if current else "") + ": ").strip()
        if raw.isdigit():
            idx = int(raw)
            if 1 <= idx <= len(DEPARTMENTS):
                return DEPARTMENTS[idx - 1]
        print("[Invalid] Select a valid department number.")


def prompt_section(current: str | None = None) -> str:
    while True:
        sec = input(f"Section (A-E)" + (f" ({current})" if current else "") + ": ").strip().upper()
        if sec in {"A", "B", "C", "D", "E"}:
            return sec
        print("[Invalid] Section must be one of A, B, C, D, E.")


def prompt_semester(current: int | None = None) -> int:
    while True:
        raw = input(f"Semester (1-8)" + (f" ({current})" if current else "") + ": ").strip()
        if raw.isdigit() and 1 <= int(raw) <= 8:
            return int(raw)
        print("[Invalid] Semester must be an integer between 1 and 8.")


def next_student_id(students: list[dict]) -> int:
    if not students:
        return 101
    return max(s["id"] for s in students) + 1


def print_table(students: list[dict]) -> None:
    if not students:
        print("No matching student records found.")
        return
    print(f"\n{'ID':<5} {'Name':<28} {'Email':<36} {'Department':<22} {'Sec':<3} {'Sem':<3}")
    print("-" * 116)
    for s in students:
        print(
            f"{s['id']:<5} {s['name']:<28} {s['email']:<36} "
            f"{s['department']:<22} {s['section']:<3} {s['semester']:<3}"
        )


def add_student(students: list[dict]) -> None:
    print("\n--- Register a Student ---")
    while True:
        name = validate_name(input("Full name: "))
        if name:
            break
        print("[Invalid] Use letters/spaces only (no digits like Ali123).")

    while True:
        email = validate_email(input("SEECS email: "))
        if email and any(s["email"].lower() == email for s in students):
            print("[Duplicate] A student with this email already exists.")
            continue
        if email:
            break
        print("[Invalid] Enter a valid email address.")

    while True:
        phone = validate_phone(input("Phone (e.g., 0300-1234567): "))
        if phone:
            break
        print("[Invalid] Use format 03XX-XXXXXXX or 11 digits.")

    department = prompt_department()
    section = prompt_section()
    semester = prompt_semester()

    record = {
        "id": next_student_id(students),
        "name": name,
        "email": email,
        "phone": phone,
        "department": department,
        "section": section,
        "semester": semester,
    }
    students.append(record)
    save_students(students)
    print(f"[Added] Student registered with ID {record['id']}.")


def search_students(students: list[dict]) -> None:
    print("\n--- Search Records ---")
    query = input("Enter Name or ID: ").strip().lower()
    if not query:
        print("[Invalid] Search query cannot be empty.")
        return

    matches = [
        s for s in students
        if str(s["id"]) == query or query in s["name"].lower()
    ]
    print(f"Records found: {len(matches)}")
    print_table(matches)


def update_student(students: list[dict]) -> None:
    print("\n--- Update Student Record ---")
    raw_id = input("Enter Student ID to update: ").strip()
    if not raw_id.isdigit():
        print("[Invalid] ID must be numeric.")
        return

    target = next((s for s in students if s["id"] == int(raw_id)), None)
    if not target:
        print("[Not Found] No record with that ID.")
        return

    print(f"Updating ID {target['id']} ({target['name']}) — press Enter to keep current value.")

    name_in = input(f"Full name [{target['name']}]: ").strip()
    if name_in:
        v_name = validate_name(name_in)
        if not v_name:
            print("[Invalid] Name unchanged.")
        else:
            target["name"] = v_name

    email_in = input(f"SEECS email [{target['email']}]: ").strip()
    if email_in:
        v_email = validate_email(email_in)
        if not v_email:
            print("[Invalid] Email unchanged.")
        else:
            target["email"] = v_email

    phone_in = input(f"Phone [{target['phone']}]: ").strip()
    if phone_in:
        v_phone = validate_phone(phone_in)
        if not v_phone:
            print("[Invalid] Phone unchanged.")
        else:
            target["phone"] = v_phone

    if input("Change department/section/semester? (y/n): ").strip().lower() == "y":
        target["department"] = prompt_department(target["department"])
        target["section"] = prompt_section(target["section"])
        target["semester"] = prompt_semester(target["semester"])

    save_students(students)
    print(f"[Updated] Record {target['id']} saved.")


def delete_student(students: list[dict]) -> None:
    print("\n--- Delete Student Record ---")
    raw_id = input("Enter Student ID to delete: ").strip()
    if not raw_id.isdigit():
        print("[Invalid] ID must be numeric.")
        return

    target_id = int(raw_id)
    for idx, s in enumerate(students):
        if s["id"] == target_id:
            confirm = input(f"Delete {s['name']} (ID {s['id']})? (yes/no): ").strip().lower()
            if confirm == "yes":
                students.pop(idx)
                save_students(students)
                print(f"[Deleted] Record {target_id} removed.")
            else:
                print("[Cancelled] Deletion aborted.")
            return

    print("[Not Found] No record with that ID.")


def main_menu() -> None:
    users = load_users()
    if not cli_login(users):
        return

    students = load_students()

    while True:
        print("\n=== Student Management System (SEECS) ===")
        print("1. Add a new student")
        print("2. View all students")
        print("3. Search student (by Name or ID)")
        print("4. Update student record")
        print("5. Delete student record")
        print("6. Exit")

        choice = input("Select an option (1-6): ").strip()
        if choice == "1":
            add_student(students)
        elif choice == "2":
            print(f"\nTotal students: {len(students)}")
            print_table(students)
        elif choice == "3":
            search_students(students)
        elif choice == "4":
            update_student(students)
        elif choice == "5":
            delete_student(students)
        elif choice == "6":
            save_students(students)
            print("Saved and exited. Goodbye.")
            break
        else:
            print("[Invalid] Enter a number from 1 to 6.")


if __name__ == "__main__":
    main_menu()
