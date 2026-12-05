
-- ============================================================
-- View   : vw_PendingApprovals
-- Part   : 4 (Approval and Budget)
-- Purpose: Display all pending approval requests along with
--          their event and requester information.
-- Run    : AFTER 01_Staff.sql, 03_Event.sql
--          and 10_Approval.sql
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER VIEW dbo.vw_PendingApprovals
AS
SELECT
    a.ApprovalID,
    a.EventID,
    e.EventName,
    a.RequestType,
    a.Details,
    a.RequestedBy,
    s.FullName AS RequestedByName,
    a.RequestedAt,
    a.Status AS ApprovalStatus

FROM dbo.Approval AS a

INNER JOIN dbo.Event AS e
    ON a.EventID = e.EventID

INNER JOIN dbo.Staff AS s
    ON a.RequestedBy = s.StaffID

WHERE a.Status = 'Pending';
GO
