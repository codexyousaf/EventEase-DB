-- ============================================================
-- View   : vw_StaffCoverage
-- Part   : 2 (People and Staff)
-- Purpose: For every hall and date, how many staff are assigned
--          (declined shifts do not count) and whether the hall
--          has fewer staff than its MinStaff.
--          A hall with no shifts at all shows 0 staff / Understaffed.
-- Run    : AFTER 06_Shift.sql (needs Hall.HallName and Hall.MinStaff
--          from Part 1)
-- ============================================================
USE EventEaseDB;
GO

CREATE OR ALTER VIEW dbo.vw_StaffCoverage
AS
SELECT
    h.HallID,
    h.HallName,
    sh.ShiftDate,
    h.MinStaff,
    COUNT(DISTINCT sh.StaffID) AS AssignedStaff,
    CASE
        WHEN COUNT(DISTINCT sh.StaffID) < h.MinStaff THEN 'Understaffed'
        ELSE 'OK'
    END AS CoverageStatus
FROM dbo.Hall AS h
LEFT JOIN dbo.Shift AS sh
       ON  sh.HallID = h.HallID
       AND sh.Status <> 'Declined'
GROUP BY h.HallID, h.HallName, sh.ShiftDate, h.MinStaff;
GO

