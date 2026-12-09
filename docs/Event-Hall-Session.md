
# Part 1 – Venue and Schedule
**Project:** EventEase DB (Microsoft SQL Server)  
**By:** Muhammad Yousaf Arshad Fa25-bcs-172

This document describes everything built in Part 1: the Event, Hall and Session tables, the session double-booking prevention trigger, the Hall Schedule Report view, the relationships between entities, and the SQL queries and tests that demonstrate their functionality.

---

## 1. What Part 1 Contains

| Type | Item | File |
|---|---|---|
| Table | Event | database/schema/03_Event.sql |
| Table | Hall | database/schema/04_Hall.sql |
| Table | Session | database/schema/05_Session.sql |
| Trigger | trg_Session_PreventDoubleBooking | database/triggers/trg_Session_PreventDoubleBooking.sql |
| View | vw_HallScheduleReport | database/views/vw_HallScheduleReport.sql |
| Queries | Event, Hall and Session queries | queries/part1_queries.sql |
| Tests | Session double-booking trigger | tests/test_session_double_booking.sql |
| Tests | Hall schedule view | tests/test_hall_schedule_view.sql |
| Documentation | Event and Hall ERD section | docs/part1_venue_schedule.md |

---

## 2. Tables

### 2.1 Event

Stores the main information about events organized through EventEase.

| Column | Description | Rules |
|---|---|---|
| EventID | Unique event identifier | Primary key |
| EventName | Name of the event | NOT NULL |
| EventType | Type of event | Wedding, University Function or Other |
| StartDate | Event starting date | NOT NULL |
| EndDate | Event ending date | Must not be earlier than StartDate |
| Description | Event description | Optional |
| TotalCapacity | Maximum event capacity | Positive value |
| Status | Current event status | Draft, Active, Completed or Cancelled |
| CreatedBy | Staff member who created the event | Foreign key to Staff(StaffID) |

**Primary Key:** EventID

**Foreign Key:** CreatedBy references Staff(StaffID).

**Business Rules:**
- An event must have a valid name and event type.
- An event can have multiple halls.
- An event can have multiple sessions.
- The end date cannot be earlier than the starting date.
- Total capacity must be a positive value.

### 2.2 Hall

Stores the information about halls and venues assigned to individual events.

| Column | Description | Rules |
|---|---|---|
| HallID | Unique hall identifier | Primary key |
| EventID | Event to which the hall belongs | Foreign key to Event(EventID) |
| HallName | Name of the hall | NOT NULL |
| Capacity | Maximum number of people the hall can accommodate | Positive value |
| OpenTime | Hall opening time | NOT NULL |
| CloseTime | Hall closing time | Must be later than OpenTime |
| NoiseLimitDb | Maximum permitted noise level | As defined by schema |
| MinStaff | Minimum staff required for the hall | As defined by schema |

**Primary Key:** HallID

**Foreign Key:** EventID references Event(EventID).

**Business Rules:**
- Every hall must belong to an existing event.
- One event can have multiple halls.
- Each hall has its own capacity and operating hours.
- Hall capacity must be positive.
- Each event can have a maximum of three halls, as required by the project rules.

### 2.3 Session

Stores the individual activities and functions scheduled within event halls.

| Column | Description | Rules |
|---|---|---|
| SessionID | Unique session identifier | Primary key |
| EventID | Event associated with the session | Foreign key to Event(EventID) |
| HallID | Hall assigned to the session | Foreign key to Hall(HallID) |
| Title | Session title | NOT NULL |
| FunctionName | Name of the function | As defined by schema |
| StartTime | Session starting time | NOT NULL |
| EndTime | Session ending time | Must be later than StartTime |
| ResponsibleStaffID | Staff member responsible for the session | Foreign key to Staff(StaffID) |
| Status | Current session status | Scheduled, Changed or Cancelled |

**Primary Key:** SessionID

**Foreign Keys:**
- EventID references Event(EventID).
- HallID references Hall(HallID).
- ResponsibleStaffID references Staff(StaffID).

**Business Rules:**
- Every session must belong to an existing event.
- Every session must be assigned to a hall.
- The assigned hall must belong to the same event as the session.
- EndTime must be later than StartTime.
- Active sessions cannot overlap in the same hall.
- Cancelled sessions do not block the scheduling of new sessions.

---

## 3. Relationships

The Event, Hall and Session tables establish the main relationships of the Venue and Schedule module.

| Relationship | Cardinality | Description |
|---|---|---|
| Event → Hall | 1 : Many | One event can have multiple halls. |
| Event → Session | 1 : Many | One event can contain multiple sessions. |
| Hall → Session | 1 : Many | One hall can accommodate multiple sessions at different times. |
| Staff → Event | 1 : Many | One staff member can create multiple events. |
| Staff → Session | 1 : Many | One staff member can be responsible for multiple sessions. |

### 3.1 ERD Representation

```text
                 STAFF
                   |
                   | 1 : Many
                   |
                 EVENT
                   |
          +--------+--------+
          |                 |
        1 : M              1 : M
          |                 |
         HALL             SESSION
          |                 |
          +------ 1 : M ----+
                   |
             ResponsibleStaffID
                   |
                  STAFF
```

**Main Relationships:**

- Event.EventID → Hall.EventID
- Event.EventID → Session.EventID
- Hall.HallID → Session.HallID
- Staff.StaffID → Event.CreatedBy
- Staff.StaffID → Session.ResponsibleStaffID

---

## 4. Business Rules and How They Are Enforced

| Rule | Enforced By |
|---|---|
| Every hall must belong to an existing event | FK_Hall_Event |
| Every session must belong to an existing event | FK_Session_Event |
| Every session must be assigned to an existing hall | FK_Session_Hall |
| Every event creator must be a valid staff member | FK_Event_CreatedBy |
| Every session's responsible staff member must exist | FK_Session_ResponsibleStaff |
| Hall capacity must be positive | Hall capacity CHECK constraint |
| Session must end after it starts | Session time CHECK constraint |
| Event end date must not be earlier than start date | Event date CHECK constraint |
| An event can have a maximum of three halls | Project business rule |
| Two active sessions cannot overlap in the same hall | trg_Session_PreventDoubleBooking |

---

## 5. Trigger: trg_Session_PreventDoubleBooking

**Fires on:** INSERT and UPDATE of Session.

### What it does

Prevents two active sessions from being scheduled in the same hall during overlapping time periods.

The trigger checks whether another session already exists in the same hall with an overlapping time range.

### Overlap Condition

The trigger uses the following condition:

```sql
Existing.StartTime < New.EndTime
AND Existing.EndTime > New.StartTime
```

### Behaviour

| Situation | Result |
|---|---|
| New session does not overlap with an existing session | Allowed |
| New session overlaps with another active session in the same hall | Blocked |
| Two sessions start and end consecutively | Allowed |
| Existing session is Cancelled | Ignored |
| New session is Cancelled | Allowed |
| An UPDATE changes a session to an overlapping time | Blocked |
| Two sessions are assigned to different halls | Allowed |

### Example

| Session | Hall | Start | End | Result |
|---|---|---|---|---|
| AI Workshop | Hall A | 09:00 | 11:00 | Accepted |
| Database Seminar | Hall A | 10:00 | 12:00 | Rejected |
| Networking Session | Hall A | 11:00 | 12:00 | Accepted |

The second session is rejected because it overlaps with the first session.

The third session is allowed because it starts exactly when the first session ends.

### Error Handling

When an overlap is detected, the trigger rolls back the transaction and generates:

**Error Number:** 50002

**Error Message:**

"Double booking detected: this hall already has a session scheduled at that time."

This ensures that invalid scheduling records are not saved.

---

## 6. View: vw_HallScheduleReport

### Purpose

The Hall Schedule Report view combines information from the Event, Hall and Session tables into one consolidated report.

It allows users to view event details, assigned halls and scheduled sessions without repeatedly writing JOIN queries.

### Tables Used

- Event
- Hall
- Session

### View Columns

| Column | Meaning |
|---|---|
| HallID | Unique hall identifier |
| HallName | Name of the hall |
| HallCapacity | Maximum hall capacity |
| EventID | Associated event identifier |
| EventName | Name of the event |
| EventType | Type of event |
| SessionID | Unique session identifier |
| SessionTitle | Title of the session |
| FunctionName | Function associated with the session |
| StartTime | Session starting time |
| EndTime | Session ending time |
| SessionStatus | Current session status |
| SessionDuration | Calculated session duration in minutes |

### How It Works

The view uses:

- INNER JOIN between Hall and Event.
- LEFT JOIN between Hall and Session.
- DATEDIFF to calculate session duration.

The LEFT JOIN ensures that halls without any scheduled sessions are also displayed in the report.

### Benefits

1. Provides a centralized hall scheduling report.
2. Reduces repeated JOIN operations.
3. Makes it easier to view event and session information.
4. Displays halls even when they have no sessions.
5. Calculates session duration automatically.

---

## 7. SQL Queries

The Part 1 module contains ten queries demonstrating basic, intermediate and advanced SQL concepts.

### Basic Queries

| Query | Description | SQL Concepts |
|---|---|---|
| 1 | Display all events | SELECT, ORDER BY |
| 2 | Display halls with their event names | INNER JOIN |
| 3 | Display sessions with event and hall details | Multiple JOINs |

### Join Queries

| Query | Description | SQL Concepts |
|---|---|---|
| 4 | Complete event schedule | Multiple INNER JOINs |
| 5 | Events without assigned halls | LEFT JOIN, NULL |

### Aggregate Queries

| Query | Description | SQL Concepts |
|---|---|---|
| 6 | Number of halls assigned to each event | COUNT, GROUP BY |
| 7 | Number of sessions in each hall | COUNT, GROUP BY |
| 8 | Total session duration per event | SUM, DATEDIFF |

### Advanced Queries

| Query | Description | SQL Concepts |
|---|---|---|
| 9 | Identify overlapping sessions | Self JOIN |
| 10 | Compare event capacity with total hall capacity | COALESCE, GROUP BY |

---

## 8. Tests and Results

The module includes separate tests for the double-booking trigger and Hall Schedule Report view.

### 8.1 Trigger Tests

| Test Case | Expected Result |
|---|---|
| Insert a session without overlap | PASS |
| Insert an overlapping session in the same hall | PASS - Blocked |
| Insert a session in a different hall | PASS |
| Insert a back-to-back session | PASS |
| Insert a session overlapping a cancelled session | PASS |
| Update an existing session to an overlapping time | PASS - Blocked |

### 8.2 View Tests

| Test Case | Expected Result |
|---|---|
| View returns event and hall information | PASS |
| View returns session details | PASS |
| View displays halls without sessions | PASS |
| Session duration is calculated correctly | PASS |
| View supports filtering by HallID | PASS |

**Note:** PASS indicates that the test produced its expected result. Actual test execution results should be recorded after running the test scripts in SSMS.

---

## 9. How to Run Part 1

Run the scripts in SQL Server Management Studio (SSMS), using the EventEaseDB database.

Part 1 depends on the Staff table from Part 2 because Event.CreatedBy and Session.ResponsibleStaffID reference Staff.

Recommended execution order:

1. database/schema/01_Staff.sql (Part 2 dependency)
2. database/schema/03_Event.sql
3. database/schema/04_Hall.sql
4. database/schema/05_Session.sql
5. database/triggers/trg_Session_PreventDoubleBooking.sql
6. database/views/vw_HallScheduleReport.sql
7. Part 1 sample data scripts
8. tests/test_session_double_booking.sql
9. tests/test_hall_schedule_view.sql
10. queries/part1_queries.sql

**Important:** If Staff and the Part 1 tables have already been created, do not recreate them unnecessarily. Execute only the required trigger, view, data, query and test scripts.

---

## 10. Notes and Limitations

1. **Session Date:** The current Session structure uses StartTime and EndTime. If sessions can occur on multiple dates, a SessionDate column is needed to distinguish sessions scheduled on different days.

2. **Double-Booking:** The trigger checks overlapping time ranges for sessions assigned to the same hall. For a multi-day scheduling system, the date must also be included in the overlap condition.

3. **Cancelled Sessions:** Cancelled sessions are excluded from overlap detection because they no longer occupy the hall.

4. **Hall Capacity:** The capacity comparison query compares the event's total capacity with the combined capacity of its assigned halls. It does not guarantee that attendees are distributed correctly.

5. **Hall Operating Hours:** Hall opening and closing times should also be checked when scheduling sessions if the project requires sessions to remain within operating hours.

6. **Concurrency:** The trigger provides the basic double-booking protection required by the project. Additional transaction-level concurrency protection may be required for simultaneous scheduling operations in a production system.

7. **Security:** Access permissions for Admin, Staff and Attendee are managed through the shared security scripts and roles rather than this module's trigger or view.

---

## 11. Conclusion

Part 1 provides the core Venue and Schedule Management functionality of EventEaseDB.

The Event, Hall and Session tables establish the relationships required to organize events, manage venues and schedule activities.

The `trg_Session_PreventDoubleBooking` trigger protects the scheduling system against overlapping sessions in the same hall, while `vw_HallScheduleReport` provides a consolidated view of event, hall and session information.

The SQL queries and testing scripts demonstrate the correct operation of the module and its business rules.

Together, these components provide a structured foundation for managing event venues and schedules within EventEaseDB.

---

**Project:** EventEase DB  
**Module:** Part 1 – Venue and Schedule  
**Owner:** Muhammad Yousaf Arshad  Fa25-bcs-172
**Database:** EventEaseDB  
**DBMS:** Microsoft SQL Server
