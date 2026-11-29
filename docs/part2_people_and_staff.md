# Part 2 – People and Staff

**Project:** EventEase DB (Microsoft SQL Server)
**Owner:** Syeda Ume-Masooma (FA25-BCS-100)

This document describes everything built in Part 2: the **Staff**, **Attendee** and **Shift** tables, the overlapping-shift trigger, the staff coverage view, the Admin / Staff / Attendee security roles, and the tests that prove they work.

---

## 1. What Part 2 contains

| Type | Item | File |
|---|---|---|
| Table | Staff | `database/schema/01_Staff.sql` |
| Table | Attendee | `database/schema/02_Attendee.sql` |
| Table | Shift | `database/schema/06_Shift.sql` |
| Trigger | `trg_Shift_PreventOverlap` | `database/triggers/trg_Shift_PreventOverlap.sql` |
| View | `vw_StaffCoverage` | `database/views/vw_StaffCoverage.sql` |
| Security | Roles and permissions | `database/security/01_roles_and_permissions.sql` |
| Sample data | Staff and Attendee | `database/data/01_Staff_Attendee_sample.sql` |
| Sample data | Shift | `database/data/06_Shift_sample.sql` |
| Queries | 10 queries on Staff, Shift, Attendee | `queries/people_queries.sql` |
| Tests | Shift trigger and constraints | `tests/test_shift_overlap_trigger.sql` |
| Tests | Coverage view | `tests/test_staff_coverage_view.sql` |
| Tests | Role permissions | `tests/test_roles_permissions.sql` |

---

## 2. Tables

### 2.1 Staff

Stores the accounts of the **Admin** and of **Staff** members. Attendees are stored in their own table.

| Column | Type | Rules |
|---|---|---|
| StaffID | INT IDENTITY | Primary key |
| FullName | NVARCHAR(100) | NOT NULL |
| Phone | VARCHAR(20) | NOT NULL |
| Email | NVARCHAR(100) | NOT NULL, UNIQUE |
| Role | VARCHAR(10) | NOT NULL, CHECK in (`Admin`, `Staff`) |
| PasswordHash | VARBINARY(256) | NOT NULL (salted hash, never plain text) |
| AvailableFrom | TIME | Optional |
| AvailableTo | TIME | Optional, must be later than AvailableFrom when both are given |

### 2.2 Attendee

Stores the people who register for the event.

| Column | Type | Rules |
|---|---|---|
| AttendeeID | INT IDENTITY | Primary key |
| FullName | NVARCHAR(100) | NOT NULL |
| Phone | VARCHAR(20) | NOT NULL |
| Email | NVARCHAR(100) | NOT NULL, UNIQUE |
| PasswordHash | VARBINARY(256) | NOT NULL |
| CreatedAt | DATETIME2 | NOT NULL, default current time |

### 2.3 Shift

Stores which staff member works in which hall, on which date and at what time.

| Column | Type | Rules |
|---|---|---|
| ShiftID | INT IDENTITY | Primary key |
| StaffID | INT | NOT NULL, foreign key to `Staff(StaffID)` |
| HallID | INT | NOT NULL, foreign key to `Hall(HallID)` |
| ShiftDate | DATE | NOT NULL |
| StartTime | TIME | NOT NULL |
| EndTime | TIME | NOT NULL, CHECK `EndTime > StartTime` |
| Status | VARCHAR(10) | NOT NULL, default `Assigned`, CHECK in (`Assigned`, `Accepted`, `Declined`) |

Two indexes speed up the trigger and the common queries: `IX_Shift_Staff_Date (StaffID, ShiftDate)` and `IX_Shift_Hall_Date (HallID, ShiftDate)`.

---

## 3. Relationships

- `Staff` 1 → many `Shift` (a staff member can have many shifts).
- `Hall` 1 → many `Shift` (a hall can have many shifts).
- `Staff` 1 → many `Event` through `Event.CreatedBy` (Part 1).
- `Staff` 1 → many `Session` through `Session.ResponsibleStaffID` (Part 1).
- `Attendee` 1 → many `Registration` (one registration per attendee per event, Part 3).

Because `Event.CreatedBy` points to `Staff`, the Staff table has to be created **before** Event.

---

## 4. Business rules and how they are enforced

| Rule | Enforced by |
|---|---|
| Every account has exactly one role: Admin or Staff | `CK_Staff_Role` |
| Two staff or two attendees cannot share an email | `UQ_Staff_Email`, `UQ_Attendee_Email` |
| Passwords are stored only as salted hashes | `PasswordHash` column, filled with `HASHBYTES('SHA2_256', ...)` |
| A shift must end after it starts | `CK_Shift_Time` |
| A shift status can only be Assigned, Accepted or Declined | `CK_Shift_Status` |
| A shift must belong to a real staff member and a real hall | `FK_Shift_Staff`, `FK_Shift_Hall` |
| A staff member cannot have overlapping shifts on the same date | Trigger `trg_Shift_PreventOverlap` |
| Each role can only access the data it needs | SQL Server roles (section 7) |

---

## 5. Trigger: `trg_Shift_PreventOverlap`

**Fires on:** INSERT and UPDATE of `Shift`.

**What it does:** rejects a shift if the same staff member already has another shift on the same date whose time range overlaps. The check is: `existing.StartTime < new.EndTime AND existing.EndTime > new.StartTime`.

Behaviour:

| Situation | Result |
|---|---|
| New shift overlaps an existing one | Blocked, error 50001: *Overlapping shift: this staff member already has a shift at that time.* |
| Back-to-back shifts (one ends at 13:00, the next starts at 13:00) | Allowed |
| The existing shift is `Declined` | Ignored, new shift allowed |
| The new shift itself is `Declined` | Allowed |
| An UPDATE moves a shift so it now overlaps | Blocked |

Declined shifts are ignored because a declined shift is not worked, so it should not block a replacement.

---

## 6. View: `vw_StaffCoverage`

For every hall and date it counts the **different staff members assigned** (declined shifts are not counted) and compares the number with the hall's `MinStaff`.

| Column | Meaning |
|---|---|
| HallID, HallName | The hall |
| ShiftDate | The date (NULL when a hall has no shifts at all) |
| MinStaff | Minimum staff the hall needs (from `Hall`) |
| AssignedStaff | Number of different staff with a non-declined shift |
| CoverageStatus | `Understaffed` when AssignedStaff < MinStaff, otherwise `OK` |

Result with the sample data (event day 2026-12-05):

| HallName | MinStaff | AssignedStaff | CoverageStatus |
|---|---|---|---|
| Main Auditorium | 2 | 5 | OK |
| Exhibition Hall | 2 | 1 | Understaffed |
| Seminar Hall | 1 | 6 | OK |

---

## 7. Security: roles and permissions

Three database roles are created, plus three demo users (without login) that are used only for testing.

| Role | Demo user | Allowed | Not allowed |
|---|---|---|---|
| `role_Admin` | `demo_admin` | SELECT, INSERT, UPDATE, DELETE and EXECUTE on everything in `dbo` | – |
| `role_Staff` | `demo_staff` | Read `Shift`; accept or decline a shift (UPDATE of the `Status` column only); read `StaffID`, `FullName`, `Role` of `Staff`; read `Event`, `Hall`, `Session`, `vw_StaffCoverage` | Read `PasswordHash`; change shift times; any access to `Attendee` |
| `role_Attendee` | `demo_attendee` | Read public event information: `Event`, `Session`, `Hall` | Any access to `Staff` and `Shift` |

The script checks that every object exists before granting on it, so it can be **run again** whenever another part adds a table, view or procedure (grants for `Ticket` and `CheckIn` are already included and apply as soon as those tables exist).

---

## 8. Sample data

| Table | Rows | Notes |
|---|---|---|
| Staff | 15 | 1 Admin (StaffID 1) and 14 Staff |
| Attendee | 60 | 10 first names × 6 last names |
| Shift | 14 | All on 2026-12-05, the day of the event |

The sample is designed so the view and queries have something to show: Exhibition Hall has two declined shifts and is understaffed, and one staff member (StaffID 15) has no shift.

All passwords in the sample data are **demo values only**. They are stored as salted SHA-256 hashes and are not real credentials.

---

## 9. Tests and results

| Test file | Tests | Result |
|---|---|---|
| `tests/test_shift_overlap_trigger.sql` | 7 (overlap blocked, no overlap allowed, back-to-back allowed, declined ignored, overlapping update blocked, invalid time blocked, invalid status blocked) | All PASS |
| `tests/test_staff_coverage_view.sql` | 3 (view returns rows, status matches MinStaff, declined shifts not counted) | All PASS |
| `tests/test_roles_permissions.sql` | 9 (5 for Staff, 3 for Attendee, 1 for Admin) | All PASS |

Every trigger test runs inside a transaction that is rolled back, so the sample data is not changed.

**Shift trigger tests**

![Shift trigger tests](../screenshots/part2_shift_trigger_tests.png)

**Staff coverage view**

![Staff coverage view](../screenshots/part2_coverage_view.png)

**Role permission tests**

![Role permission tests](../screenshots/part2_roles_tests.png)

More screenshots in the `screenshots/` folder: `part2_shift_rows.png`, `part2_coverage_view_tests.png`, `part2_query_roster.png`, `part2_query_free_staff.png`, `part2_roles_list.png`.

---

## 10. How to run Part 2

Run in SSMS, with the database `EventEaseDB` selected. Part 2 needs Part 1's tables, so use this order:

1. `database/schema/01_Staff.sql`
2. `database/schema/02_Attendee.sql`
3. Part 1: `03_Event.sql`, `04_Hall.sql`, `05_Session.sql`
4. `database/schema/06_Shift.sql`
5. `database/triggers/trg_Shift_PreventOverlap.sql`
6. `database/views/vw_StaffCoverage.sql`
7. `database/data/01_Staff_Attendee_sample.sql`
8. Part 1's Event, Hall and Session sample data (the Shift sample needs `HallID` 1, 2 and 3)
9. `database/data/06_Shift_sample.sql`
10. `database/security/01_roles_and_permissions.sql` (run again after all tables of every part exist)

Then run the files in `tests/` and `queries/people_queries.sql`.

---

## 11. Notes and limitations

- **Availability is informational.** `Staff.AvailableFrom` and `AvailableTo` are not checked when a shift is created. They are used by the replacement-finder query (query 9), which lists staff who are free for a time slot.
- **Coverage is per date, not per hour.** The view counts the different staff assigned to a hall on a date. It does not check that the hall is covered at every hour.
- **Attendees see only their own data through stored procedures.** SQL Server table permissions cannot limit a user to their own rows, so registration and ticket access for attendees should be given through Part 3's stored procedures (`GRANT EXECUTE ... TO role_Attendee`). An example line is included, commented, in the security script.
