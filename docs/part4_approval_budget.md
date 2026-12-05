# Part 4 – Approval and Budget

**Project:** EventEase DB (Microsoft SQL Server)  
**Part:** 4 – Approval and Budget

This document describes Part 4 of EventEase DB: the **Approval**, **Budget** and **Expense** tables, the stored procedures for approving or rejecting requests and adding expenses, and the views for pending approvals, budget status and event reporting.

---

## 1. What Part 4 contains

| Type | Item | File |
|---|---|---|
| Table | Approval | `database/schema/10_Approval.sql` |
| Table | Budget | `database/schema/11_Budget.sql` |
| Table | Expense | `database/schema/12_Expense.sql` |
| Stored Procedure | Approve or Reject Request | `database/procedures/sp_ApproveRejectRequest.sql` |
| Stored Procedure | Add Expense | `database/procedures/sp_AddExpense.sql` |
| View | Pending Approvals | `database/views/vw_PendingApprovals.sql` |
| View | Budget Status | `database/views/vw_BudgetStatus.sql` |
| View | Event Report | `database/views/vw_EventReport.sql` |
| Sample Data | Approval, Budget and Expense | `database/data/10_Approval_Budget_Expense_sample.sql` |

---

## 2. Tables

### 2.1 Approval

Stores important requests submitted by staff members that require Admin approval.

| Column | Type | Rules |
|---|---|---|
| ApprovalID | INT IDENTITY | Primary key |
| EventID | INT | NOT NULL, foreign key to Event |
| RequestType | VARCHAR(20) | NOT NULL, CHECK: Mass Message, Schedule Change or Cancellation |
| Details | NVARCHAR(MAX) | NOT NULL, stores request details |
| RequestedBy | INT | NOT NULL, foreign key to Staff |
| RequestedAt | DATETIME2 | NOT NULL, default current date and time |
| Status | VARCHAR(10) | NOT NULL, default Pending, CHECK: Pending, Approved or Rejected |
| DecidedBy | INT | Optional, foreign key to Staff |
| DecidedAt | DATETIME2 | Optional, filled when the request is decided |

The table includes a decision constraint:

- A Pending request must have NULL values for DecidedBy and DecidedAt.
- An Approved or Rejected request must have both DecidedBy and DecidedAt filled.

### 2.2 Budget

Stores the allocated budget for each event.

| Column | Type | Rules |
|---|---|---|
| BudgetID | INT IDENTITY | Primary key |
| EventID | INT | NOT NULL, foreign key to Event, UNIQUE |
| TotalAmount | DECIMAL(12,2) | NOT NULL, CHECK greater than 0 |
| WarningPercent | INT | NOT NULL, default 90 |

The UNIQUE constraint on EventID ensures that each event has only one budget.

### 2.3 Expense

Stores expenses recorded against an event's budget.

| Column | Type | Rules |
|---|---|---|
| ExpenseID | INT IDENTITY | Primary key |
| BudgetID | INT | NOT NULL, foreign key to Budget |
| Category | VARCHAR(20) | NOT NULL, CHECK: Venue, Food, Decoration or Other |
| Description | NVARCHAR(200) | NOT NULL |
| Amount | DECIMAL(12,2) | NOT NULL, CHECK greater than 0 |
| ExpenseDate | DATE | NOT NULL, default current date |
| RecordedBy | INT | NOT NULL, foreign key to Staff |

---

## 3. Relationships

- One Event can have many Approval requests.
- One Event has exactly one Budget.
- One Budget can have many Expenses.
- One Staff member can submit many Approval requests.
- One Staff member can decide many Approval requests.
- One Staff member can record many Expenses.

The foreign keys maintain the relationships between these tables and the existing Event and Staff tables.

---

## 4. Stored Procedures

### 4.1 `sp_ApproveRejectRequest`

**File:** `database/procedures/sp_ApproveRejectRequest.sql`

**Purpose:** Allows an Admin to approve or reject a pending request.

The procedure accepts the following parameters:

- ApprovalID
- AdminID
- Decision
- SessionID (optional)
- NewStartTime (optional)
- NewEndTime (optional)
- NewHallID (optional)

**How it works:**

1. Validates that the decision is either Approved or Rejected.
2. Checks whether the approval request exists and is still Pending.
3. Verifies that the person making the decision has the Admin role.
4. If rejected, updates the request status and records the Admin and decision timestamp without modifying any session.
5. If approved, handles the request according to its type:
   - **Cancellation:** Changes the relevant session status to Cancelled.
   - **Schedule Change:** Updates the session's date/time and optionally its hall after validating the requested changes.
   - **Mass Message:** Records the approval decision. Actual message delivery requires a separate messaging service.
6. Records the Admin's decision and timestamp.
7. Uses a transaction so that related changes are handled together.

For schedule changes and cancellations, the procedure requires the relevant SessionID. Schedule changes also require the new start and end times.

**Important:** The Details column stores the request description as free text. The procedure does not automatically interpret that text. Structured parameters are supplied separately when applying schedule changes or cancellations.

### 4.2 `sp_AddExpense`

**File:** `database/procedures/sp_AddExpense.sql`

**Purpose:** Adds a new expense against an existing event budget.

The procedure accepts:

- BudgetID
- Category
- Description
- Amount
- RecordedBy
- ExpenseDate (optional)

**How it works:**

1. Checks that the BudgetID is provided and exists.
2. Validates the expense category.
3. Ensures the description is not empty.
4. Checks that the expense amount is greater than zero.
5. Verifies that RecordedBy refers to an existing Staff member.
6. Inserts the expense into the Expense table.
7. Uses today's date if no ExpenseDate is provided.
8. Returns the newly inserted expense with the event name and staff member's name.

The procedure uses a transaction and handles errors using TRY/CATCH.

---

## 5. Views

### 5.1 `vw_PendingApprovals`

**File:** `database/views/vw_PendingApprovals.sql`

Displays all approval requests that are currently Pending.

It joins Approval with Event and Staff to provide additional information.

| Column | Meaning |
|---|---|
| ApprovalID | Request identifier |
| EventID | Related event |
| EventName | Name of the event |
| RequestType | Type of request |
| Details | Request description |
| RequestedBy | Staff member ID |
| RequestedByName | Staff member's name |
| RequestedAt | Request submission date and time |
| ApprovalStatus | Current request status |

Only requests with Pending status are displayed.

### 5.2 `vw_BudgetStatus`

**File:** `database/views/vw_BudgetStatus.sql`

Displays budget utilization and identifies when spending reaches the configured warning percentage.

| Column | Meaning |
|---|---|
| BudgetID | Budget identifier |
| EventID | Related event |
| EventName | Event name |
| TotalBudget | Total allocated budget |
| WarningPercent | Configured warning percentage |
| TotalSpent | Total recorded expenses |
| RemainingBudget | Budget remaining |
| PercentSpent | Percentage of budget spent |
| BudgetStatus | Warning or Within Budget |

**Business rule:**

- If spending reaches or exceeds the configured WarningPercent, the status becomes Warning.
- Otherwise, the status remains Within Budget.

The default warning percentage is 90%.

The view uses aggregation to calculate the total expenses and remaining budget.

### 5.3 `vw_EventReport`

**File:** `database/views/vw_EventReport.sql`

Provides an event-level report containing event information, registration statistics and check-in/check-out statistics.

| Column | Meaning |
|---|---|
| EventID | Event identifier |
| EventName | Event name |
| StartDate | Event start date |
| EndDate | Event end date |
| EventStatus | Current event status |
| TotalCapacity | Total event capacity |
| TotalRegistrationRecords | Total registration records |
| ConfirmedRegistrations | Confirmed registrations |
| WaitlistedRegistrations | Waitlisted registrations |
| CancelledRegistrations | Cancelled registrations |
| EntryScanCount | Total entry scans |
| ExitScanCount | Total exit scans |
| UniqueAttendeesCheckedIn | Different registrations with at least one entry scan |

The view uses separate common table expressions (CTEs) to calculate registration and check-in statistics before joining them with Event.

It uses LEFT JOINs so that events without registrations or check-in records can still appear in the report with zero counts.

---

## 6. Sample Data

**File:** `database/data/10_Approval_Budget_Expense_sample.sql`

The sample data uses the existing Staff and Event records created by the other project members.

| Table | Sample Records | Details |
|---|---:|---|
| Approval | 6 | 3 Pending, 2 Approved and 1 Rejected |
| Budget | 1 | Rs. 500,000 allocated |
| Expense | 5 | Rs. 460,000 total expenses |

The sample budget demonstrates the 90% warning feature:

- Total budget: Rs. 500,000
- Total expenses: Rs. 460,000
- Remaining budget: Rs. 40,000
- Percentage spent: 92%
- Expected budget status: Warning

The sample data script uses a transaction and inserts records only when the relevant event does not already have records in the target table.

It also checks that the expected event and staff records exist before inserting the sample data.

---

## 7. How to Run Part 4

Run the SQL scripts in SQL Server Management Studio (SSMS), with the `EventEaseDB` database selected.

Part 4 depends on tables created by the other project members.

### 7.1 Required Table Creation Order

First, ensure that the existing project tables have been created in the following order:

1. `database/schema/01_Staff.sql`
2. `database/schema/02_Attendee.sql`
3. `database/schema/03_Event.sql`
4. `database/schema/04_Hall.sql`
5. `database/schema/05_Session.sql`
6. `database/schema/06_Shift.sql`
7. `database/schema/07_Registration.sql`
8. `database/schema/08_Ticket.sql`
9. `database/schema/09_CheckIn.sql`

Then execute the Part 4 tables:

10. `database/schema/10_Approval.sql`
11. `database/schema/11_Budget.sql`
12. `database/schema/12_Expense.sql`

### 7.2 Sample Data

After creating all required tables, execute the sample data files in this order:

1. `database/data/01_Staff_Attendee_sample.sql`
2. `database/data/02_Event_hall_session_sample.sql`
3. `database/data/06_Shift_sample.sql`
4. `database/data/07_Registration_Ticket_CheckIn_sample.sql`
5. `database/data/10_Approval_Budget_Expense_sample.sql`

### 7.3 Stored Procedures

After creating their required tables, execute:

1. `database/procedures/sp_ApproveRejectRequest.sql`
2. `database/procedures/sp_AddExpense.sql`

### 7.4 Views

After creating all their required tables, execute:

1. `database/views/vw_PendingApprovals.sql`
2. `database/views/vw_BudgetStatus.sql`
3. `database/views/vw_EventReport.sql`

**Important:** `vw_EventReport` requires Registration, Ticket and CheckIn to exist before it can be created.

---

## 8. Screenshots and Execution Evidence

The following screenshots should be collected after successfully executing the corresponding SQL scripts:

| Screenshot | Evidence |
|---|---|
| `part4_approval_rows.png` | Approval table with sample records |
| `part4_budget_rows.png` | Budget table |
| `part4_expense_rows.png` | Expense table with sample records |
| `part4_pending_approvals.png` | Pending approvals view |
| `part4_budget_status.png` | Budget status view showing the 90% warning |
| `part4_event_report.png` | Event report view |
| `part4_approve_reject.png` | Stored procedure execution result |
| `part4_add_expense.png` | Stored procedure execution result |

Screenshots will be stored in the existing `screenshots/` directory.

---

## 9. Implementation Notes

- Approval requests are restricted to the three supported request types: Mass Message, Schedule Change and Cancellation.
- Only Staff members with the Admin role can approve or reject requests through the approval procedure.
- Schedule changes are validated against event dates, hall operating hours and existing session schedules.
- Mass Message approval records the decision but does not send messages automatically.
- The expense procedure validates the expense details but does not prevent spending from exceeding the allocated budget.
- The budget status view provides a warning when spending reaches the configured percentage. It does not block additional expenses.
- The event report counts entry and exit scans separately and counts distinct registrations with an entry scan.

