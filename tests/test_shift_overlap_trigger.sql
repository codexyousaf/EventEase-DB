-- ============================================================
-- Test   : trg_Shift_PreventOverlap and Shift constraints
-- Part   : 2 (People and Staff)
-- Needs  : Staff, Event, Hall tables and the Shift sample data
-- Each test runs inside a transaction that is rolled back,
-- so the sample data is never changed. Run the whole file (F5)
-- and read the Messages tab: every line should say PASS.
-- ============================================================
USE EventEaseDB;
GO

-- TEST 1: overlapping shift for the same staff member must be BLOCKED
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime)
    VALUES (2, 3, '2026-12-05', '11:00', '15:00');   -- overlaps 08:00-13:00
    ROLLBACK;
    PRINT 'TEST 1 FAIL - overlapping shift was allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 1 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 2: a shift with no overlap must be ALLOWED
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime)
    VALUES (2, 3, '2026-12-05', '18:30', '20:00');
    ROLLBACK;
    PRINT 'TEST 2 PASS - non-overlapping shift allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 2 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 3: back-to-back shifts (end time = next start time) must be ALLOWED
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime)
    VALUES (2, 3, '2026-12-05', '13:00', '14:00');   -- between 08-13 and 14-18
    ROLLBACK;
    PRINT 'TEST 3 PASS - back-to-back shift allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 3 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 4: a DECLINED shift does not block a new shift
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime)
    VALUES (4, 1, '2026-12-05', '10:00', '12:00');   -- staff 4 declined 09-13
    ROLLBACK;
    PRINT 'TEST 4 PASS - overlap with a declined shift allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 4 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 5: UPDATE that creates an overlap must be BLOCKED
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.Shift
    SET StartTime = '12:00', EndTime = '16:00'       -- now clashes with 14:00-18:00
    WHERE StaffID = 2 AND ShiftDate = '2026-12-05' AND StartTime = '08:00';
    ROLLBACK;
    PRINT 'TEST 5 FAIL - overlapping update was allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 5 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 6: end time before start time must be BLOCKED by the CHECK constraint
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime)
    VALUES (3, 1, '2026-12-20', '15:00', '10:00');
    ROLLBACK;
    PRINT 'TEST 6 FAIL - invalid time range was allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 6 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- TEST 7: invalid status must be BLOCKED by the CHECK constraint
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.Shift (StaffID, HallID, ShiftDate, StartTime, EndTime, Status)
    VALUES (3, 1, '2026-12-20', '10:00', '12:00', 'Maybe');
    ROLLBACK;
    PRINT 'TEST 7 FAIL - invalid status was allowed';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'TEST 7 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- Screenshot this: all shifts in the table after the tests (data must be unchanged)
SELECT COUNT(*) AS TotalShifts FROM dbo.Shift;   -- 14 with the sample data
GO
