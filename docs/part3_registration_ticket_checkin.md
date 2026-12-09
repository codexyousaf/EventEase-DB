# Part 3: Registration, Ticket and CheckIn Management

## 1. Introduction

Part 3 of the EventEase-DB project focuses on managing attendee registrations, tickets, and entry and exit records.

The main purpose is to make the registration process easier, manage event capacity, generate tickets, and keep track of how many people are inside each event hall.

## 2. Database Tables

This part includes three main tables:

### A. Registration Table

The Registration table stores the details of attendees who register for an event.

It includes the attendee ID, event ID, number of extra guests, registration date, and registration status.

There are three registration statuses:
- **Confirmed:** The registration is successful.
- **Waitlisted:** The event is full, so the attendee is placed on a waiting list.
- **Cancelled:** The registration has been cancelled.

It also prevents the same attendee from registering for the same event more than once.

### B. Ticket Table

The Ticket table stores the tickets generated for confirmed registrations.

Each ticket has a unique QR code, issue date, and status. The ticket status can be Valid or Cancelled.

Each registration can have only one ticket.

### C. CheckIn Table

The CheckIn table records when an attendee enters or exits an event hall.

It stores the ticket ID, hall ID, staff member who scanned the ticket, scan type (Entry or Exit), and scan time.

This helps keep track of attendee movement inside the event.

## 3. Stored Procedures

Four stored procedures are included to automate different tasks.

- **Register Attendee:** Registers an attendee if seats are available. If the event is full, the attendee is added to the waiting list.
- **Generate Ticket:** Creates a unique QR-code ticket for a confirmed registration and prevents duplicate tickets.
- **Scan Ticket:** Checks the ticket when an attendee enters or exits a hall. It also checks ticket validity and hall capacity.
- **Promote Waitlist:** When seats become available, this procedure promotes waitlisted attendees in order and generates their tickets.

## 4. Live Hall Headcount View

A view named `vw_LiveHallHeadcount` is included to show the current number of attendees inside each hall.

It displays:
- Hall name and total capacity.
- Current number of attendees.
- Remaining seats.
- Capacity percentage.
- Hall status, such as Available, At Capacity, or Over Capacity.

It uses the latest scan record of each ticket to calculate the current headcount.

## 5. Registration Cancellation Trigger

A trigger named `trg_Registration_CancelTicket` automatically updates a ticket when its registration is cancelled.

When a registration status changes to Cancelled, the related ticket status also changes to Cancelled.

This keeps the registration and ticket information consistent.

## 6. How Everything Works Together

The process works in the following order:

1. An attendee registers for an event.
2. If seats are available, the registration is confirmed. Otherwise, the attendee is added to the waiting list.
3. A ticket with a unique QR code is generated for confirmed registrations.
4. At the event, staff scan the ticket when the attendee enters or exits a hall.
5. The CheckIn table saves the scan details.
6. The Live Hall Headcount view shows how many attendees are currently inside each hall.
7. If a registration is cancelled, its ticket is automatically cancelled. Available seats can then be given to people on the waiting list through the promotion procedure.

## 7. GitHub Contribution

The SQL files for this part are organized in the appropriate folders of the EventEase-DB GitHub repository.

They include the three table scripts, sample data, four stored procedures, one view, and one trigger. The changes are submitted through a feature branch and pull request for team review.

## 8. Conclusion

Part 3 helps manage the complete attendee registration and entry process. It makes it easier to handle registrations, waiting lists, tickets, and hall capacity.

It also helps prevent duplicate registrations, invalid ticket use, and incorrect hall occupancy records, making the overall event management system more organized and efficient.
