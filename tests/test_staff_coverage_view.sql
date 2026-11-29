-- ============================================================
-- Test   : vw_StaffCoverage
-- Part   : 2 (People and Staff)
-- Needs  : vw_StaffCoverage created and Shift sample data loaded
-- Run the whole file (F5) and read the Messages tab.
-- ============================================================
USE EventEaseDB;
GO

-- TEST V1: the view returns rows
IF EXISTS (SELECT 1 FROM dbo.vw_StaffCoverage)
    PRINT 'TEST V1 PASS - vw_StaffCoverage returns rows';
ELSE
    PRINT 'TEST V1 FAIL - vw_StaffCoverage is empty';
GO

-- TEST V2: CoverageStatus is always consistent with MinStaff
-- (Understaffed only when AssignedStaff < MinStaff, otherwise OK)
IF NOT EXISTS
(
    SELECT 1
    FROM dbo.vw_StaffCoverage
    WHERE (AssignedStaff <  MinStaff AND CoverageStatus <> 'Understaffed')
       OR (AssignedStaff >= MinStaff AND CoverageStatus <> 'OK')
)
    PRINT 'TEST V2 PASS - every row has the correct CoverageStatus';
ELSE
    PRINT 'TEST V2 FAIL - some rows have a wrong CoverageStatus';
GO

-- TEST V3: declined shifts are not counted
-- Compare the view with a manual count that ignores declined shifts.
IF NOT EXISTS
(
    SELECT 1
    FROM dbo.vw_StaffCoverage AS v
    WHERE v.ShiftDate IS NOT NULL
      AND v.AssignedStaff <>
          (SELECT COUNT(DISTINCT sh.StaffID)
           FROM dbo.Shift AS sh
           WHERE sh.HallID = v.HallID
             AND sh.ShiftDate = v.ShiftDate
             AND sh.Status <> 'Declined')
)
    PRINT 'TEST V3 PASS - declined shifts are not counted';
ELSE
    PRINT 'TEST V3 FAIL - view count differs from manual count';
GO

-- Screenshot this: coverage per hall and date
SELECT HallName, ShiftDate, MinStaff, AssignedStaff, CoverageStatus
FROM dbo.vw_StaffCoverage
ORDER BY ShiftDate, HallName;
GO
