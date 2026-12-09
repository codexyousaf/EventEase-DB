
-- ============================================================
-- View   : vw_EventReport
-- Part   : 4 (Approval and Budget)
-- Purpose: Display event information, registration statistics,
--          waitlist size and check-in/check-out statistics.
-- Run    : AFTER 03_Event.sql, 07_Registration.sql,
--          08_Ticket.sql and 09_CheckIn.sql
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER VIEW dbo.vw_EventReport
AS

WITH RegistrationSummary AS
(
    SELECT
        EventID,

        COUNT(*) AS TotalRegistrationRecords,

        SUM(CASE
            WHEN Status = 'Confirmed' THEN 1
            ELSE 0
        END) AS ConfirmedRegistrations,

        SUM(CASE
            WHEN Status = 'Waitlisted' THEN 1
            ELSE 0
        END) AS WaitlistedRegistrations,

        SUM(CASE
            WHEN Status = 'Cancelled' THEN 1
            ELSE 0
        END) AS CancelledRegistrations

    FROM dbo.Registration
    GROUP BY EventID
),

CheckInSummary AS
(
    SELECT
        r.EventID,

        SUM(CASE
            WHEN ci.ScanType = 'Entry' THEN 1
            ELSE 0
        END) AS EntryScanCount,

        SUM(CASE
            WHEN ci.ScanType = 'Exit' THEN 1
            ELSE 0
        END) AS ExitScanCount,

        COUNT(DISTINCT CASE
            WHEN ci.ScanType = 'Entry'
            THEN r.RegistrationID
        END) AS UniqueAttendeesCheckedIn

    FROM dbo.Registration AS r

    INNER JOIN dbo.Ticket AS t
        ON r.RegistrationID = t.RegistrationID

    INNER JOIN dbo.CheckIn AS ci
        ON t.TicketID = ci.TicketID

    GROUP BY r.EventID
)

SELECT
    e.EventID,
    e.EventName,
    e.StartDate,
    e.EndDate,
    e.Status AS EventStatus,
    e.TotalCapacity,

    COALESCE(rs.TotalRegistrationRecords, 0)
        AS TotalRegistrationRecords,

    COALESCE(rs.ConfirmedRegistrations, 0)
        AS ConfirmedRegistrations,

    COALESCE(rs.WaitlistedRegistrations, 0)
        AS WaitlistedRegistrations,

    COALESCE(rs.CancelledRegistrations, 0)
        AS CancelledRegistrations,

    COALESCE(cs.EntryScanCount, 0)
        AS EntryScanCount,

    COALESCE(cs.ExitScanCount, 0)
        AS ExitScanCount,

    COALESCE(cs.UniqueAttendeesCheckedIn, 0)
        AS UniqueAttendeesCheckedIn

FROM dbo.Event AS e

LEFT JOIN RegistrationSummary AS rs
    ON e.EventID = rs.EventID

LEFT JOIN CheckInSummary AS cs
    ON e.EventID = cs.EventID;
GO
