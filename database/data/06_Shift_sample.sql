-- ============================================================
-- Sample data: Shift (14 shifts on 5 December 2026)
-- Part       : 2 (People and Staff)
-- Event      : COMSATS Annual University Gala (one day, 2026-12-05)
-- Run        : after 06_Shift.sql, the trigger, the Staff sample data
--              and the Event/Hall sample data (needs HallID 1, 2, 3:
--              1 Main Auditorium, 2 Exhibition Hall, 3 Seminar Hall)
-- Note       : runs only if the Shift table is empty.
--              Exhibition Hall is deliberately understaffed (2 declined
--              shifts) and Komal (StaffID 15) has no shift, so the
--              coverage view and the "free staff" queries have
--              something to show.
-- ============================================================
USE EventEaseDB;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Shift)
BEGIN
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime, Status)
    VALUES
    -- Main Auditorium (HallID 1, needs 2 staff)
    (2,  1, '2026-12-05', '08:00', '13:00', 'Accepted'),
    (3,  1, '2026-12-05', '09:00', '13:00', 'Accepted'),
    (9,  1, '2026-12-05', '13:00', '18:00', 'Accepted'),
    (12, 1, '2026-12-05', '18:00', '20:00', 'Accepted'),
    (10, 1, '2026-12-05', '18:00', '20:00', 'Assigned'),
    -- Exhibition Hall (HallID 2, needs 2 staff, only 1 active)
    (4,  2, '2026-12-05', '09:00', '13:00', 'Declined'),
    (11, 2, '2026-12-05', '09:00', '12:00', 'Declined'),
    (5,  2, '2026-12-05', '10:00', '14:00', 'Accepted'),
    -- Seminar Hall (HallID 3, needs 1 staff)
    (2,  3, '2026-12-05', '14:00', '18:00', 'Assigned'),
    (6,  3, '2026-12-05', '09:00', '13:00', 'Accepted'),
    (14, 3, '2026-12-05', '09:00', '12:00', 'Assigned'),
    (13, 3, '2026-12-05', '13:00', '17:00', 'Assigned'),
    (7,  3, '2026-12-05', '14:00', '16:00', 'Accepted'),
    (8,  3, '2026-12-05', '17:00', '20:00', 'Assigned');
END
GO
