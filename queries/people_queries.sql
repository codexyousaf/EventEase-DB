-- ============================================================
-- Queries: Staff, Shift, Attendee
-- Part   : 2 (People and Staff)
-- Run each query on its own (select it, press F5)
-- ============================================================
USE EventEaseDB;
GO

-- ===== BASIC ================================================
-- 1. All staff members, Admins first
SELECT StaffID, FullName, Phone, Email, Role
FROM dbo.Staff
ORDER BY Role, FullName;

-- 2. Latest registered attendees
SELECT TOP 5 AttendeeID, FullName, Email, CreatedAt
FROM dbo.Attendee
ORDER BY CreatedAt DESC;

-- 3. Shifts of one staff member (StaffID = 2) on one day
SELECT ShiftID, HallID, StartTime, EndTime, Status
FROM dbo.Shift
WHERE StaffID = 2 AND ShiftDate = '2026-12-05'
ORDER BY StartTime;

-- ===== JOINS ================================================
-- 4. Full shift roster: staff name + hall name
SELECT sh.ShiftDate, h.HallName, s.FullName AS StaffName,
       sh.StartTime, sh.EndTime, sh.Status
FROM dbo.Shift AS sh
INNER JOIN dbo.Staff AS s ON s.StaffID = sh.StaffID
INNER JOIN dbo.Hall  AS h ON h.HallID  = sh.HallID
ORDER BY sh.ShiftDate, h.HallName, sh.StartTime;

-- 5. Staff who have no shift at all
SELECT s.StaffID, s.FullName
FROM dbo.Staff AS s
LEFT JOIN dbo.Shift AS sh ON sh.StaffID = s.StaffID
WHERE s.Role = 'Staff' AND sh.ShiftID IS NULL;

-- ===== AGGREGATE ============================================
-- 6. Number of shifts per staff member
SELECT s.FullName, COUNT(sh.ShiftID) AS TotalShifts
FROM dbo.Staff AS s
LEFT JOIN dbo.Shift AS sh ON sh.StaffID = s.StaffID
WHERE s.Role = 'Staff'
GROUP BY s.FullName
ORDER BY TotalShifts DESC;

-- 7. Total working hours per staff member (declined shifts excluded)
SELECT s.FullName,
       SUM(DATEDIFF(MINUTE, sh.StartTime, sh.EndTime)) / 60.0 AS TotalHours
FROM dbo.Staff AS s
INNER JOIN dbo.Shift AS sh ON sh.StaffID = s.StaffID
WHERE sh.Status <> 'Declined'
GROUP BY s.FullName
ORDER BY TotalHours DESC;

-- 8. Halls that have declined shifts, with how many
SELECT h.HallName, COUNT(*) AS DeclinedShifts
FROM dbo.Shift AS sh
INNER JOIN dbo.Hall AS h ON h.HallID = sh.HallID
WHERE sh.Status = 'Declined'
GROUP BY h.HallName
HAVING COUNT(*) >= 1;

-- ===== ADVANCED =============================================
-- 9. Replacement finder: staff who are free on 2026-12-05 from 09:00 to 13:00
--    (available during that time and with no non-declined overlapping shift)
SELECT s.StaffID, s.FullName
FROM dbo.Staff AS s
WHERE s.Role = 'Staff'
  AND s.AvailableFrom <= '09:00' AND s.AvailableTo >= '13:00'
  AND NOT EXISTS
  (
      SELECT 1 FROM dbo.Shift AS sh
      WHERE sh.StaffID = s.StaffID
        AND sh.ShiftDate = '2026-12-05'
        AND sh.Status <> 'Declined'
        AND sh.StartTime < '13:00' AND sh.EndTime > '09:00'
  );

-- 10. Which halls are understaffed? (uses the view)
SELECT HallName, ShiftDate, MinStaff, AssignedStaff, CoverageStatus
FROM dbo.vw_StaffCoverage
WHERE CoverageStatus = 'Understaffed'
ORDER BY ShiftDate, HallName;
GO
