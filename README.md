# EventEase-DB

A relational database management system for event operations, hall scheduling, attendee registration, ticketing, staff management, and financial tracking, developed using Microsoft SQL Server.

## Project Overview

**EventEase-DB** is a database system designed to manage event operations across multiple halls.

The system organizes event sessions, hall allocations, attendee registrations, capacity management, waitlists, QR-based tickets, check-in and check-out records, staff shifts, approval requests, and budget and expense tracking.

It provides a centralized relational database structure to maintain data integrity, reduce redundancy, and support efficient event management and reporting.

## Database Scope

The database consists of **12 relational tables**:

| # | Table Name | Purpose |
|---|---|---|
| 1 | Staff | Stores staff information. |
| 2 | Attendee | Stores attendee information. |
| 3 | Event | Maintains event details. |
| 4 | Hall | Stores hall information and capacity details. |
| 5 | Session | Manages event sessions and scheduling. |
| 6 | Shift | Maintains staff shift records. |
| 7 | Registration | Manages attendee registrations. |
| 8 | Ticket | Stores ticket and QR-related information. |
| 9 | CheckIn | Maintains attendee entry and exit records. |
| 10 | Approval | Manages approval requests and decisions. |
| 11 | Budget | Stores event budget information. |
| 12 | Expense | Tracks event-related expenses. |

## Core Features

- Event and hall management
- Session scheduling and hall allocation
- Staff and attendee management
- Staff shift scheduling
- Attendee registration management
- Registration cancellation and waitlist promotion
- Capacity management
- Ticket generation and QR-based ticket scanning
- Check-in and check-out tracking
- Hall occupancy and live headcount reporting
- Staff coverage and scheduling reports
- Approval request management
- Budget and expense tracking
- Role-based database security and permissions
- SQL views for reporting
- Database integrity through constraints and triggers

## Database Components

The repository organizes database development into separate components.

### 1. Database Schema

Contains the SQL scripts for creating all 12 relational tables.

Location: `database/schema/`

### 2. Sample Data

Contains sample SQL scripts for populating the database with records.

Location: `database/data/`

### 3. Stored Procedures

The repository includes the following stored procedure scripts:

- `GenerateTicket.sql`
- `PromoteWaitList.sql`
- `RegisterAttendee.sql`
- `ScanTicket.sql`
- `sp_AddExpense.sql`
- `sp_ApproveRejectRequest.sql`

Location: `database/procedures/`

### 4. Triggers

The repository includes trigger scripts for database operations and validation:

- `Prevent_Session_Double_Booking.sql`
- `RegistrationCancelTrigger.sql`
- `trg_Shift_PreventOverlap.sql`

Location: `database/triggers/`

### 5. Database Views

The repository includes the following view-related files:

- `hallScheduleView`
- `LiveHallHeadCount.sql`
- `vw_BudgetStatus.sql`
- `vw_EventReport.sql`
- `vw_HallSchedule.sql`
- `vw_PendingApprovals.sql`
- `vw_StaffCoverage.sql`

Location: `database/views/`

### 6. Database Security

Contains SQL scripts for defining database roles and permissions.

Location: `database/security/`

### 7. Queries and Testing

The repository contains SQL queries and testing scripts to support database operations and validation.

- `queries/` – SQL query scripts.
- `tests/` – Database testing scripts for views, roles, permissions, and triggers.

## Technology Stack

- **Database Management System:** Microsoft SQL Server
- **Database Development Tool:** SQL Server Management Studio (SSMS)
- **Query Language:** SQL / T-SQL
- **Version Control:** Git
- **Collaboration Platform:** GitHub

## Repository Structure

```text
EventEase-DB/
│
├── database/
│   ├── schema/
│   ├── data/
│   ├── procedures/
│   ├── triggers/
│   ├── views/
│   └── security/
│
├── Database_Design/
│   └── ER_Diagram.pdf
│
├── Database_backup/
│   └── EventEaseDB_Backup.bak
│
├── Final_Report/
│   └── Final_Project_Report.pdf
│
├── docs/
│   ├── CONTRIBUTION.md
│   ├── Event-Hall-Session.md
│   ├── part2_people_and_staff.md
│   ├── part3_registration_ticket_checkin.md
│   └── part4_approval_budget.md
│
├── queries/
│
├── tests/
│
├── screenshots/
│
├── .gitignore
└── README.md
```

## Database Backup

A SQL Server database backup is included in the repository.

**Backup file:** `EventEaseDB_Backup.bak`

**Location:** `Database_backup/`

The backup can be used to restore the EventEaseDB database in a compatible Microsoft SQL Server environment.

## Documentation and Testing

The repository includes:

- Entity Relationship Diagram (ERD).
- Final Project Report.
- Database design documentation.
- SQL query scripts.
- Database testing scripts.
- Screenshots of query execution and testing results.
- Team contribution documentation.

## Team Collaboration

This project is collaboratively developed using Git and GitHub.

Team members contribute through individual feature branches. Changes are shared through commits and Pull Requests, allowing the team to review and integrate updates into the main branch.

Individual responsibilities and contributions are documented in `docs/CONTRIBUTION.md`.

## Academic Project

**Course:** Database Systems  
**Project:** EventEase-DB  
**Database Platform:** Microsoft SQL Server

Developed as an academic project to demonstrate relational database design, SQL implementation, data integrity, database programming, and database management concepts.
