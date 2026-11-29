-- ============================================================
-- Test   : role_Admin, role_Staff, role_Attendee permissions
-- Part   : 2 (People and Staff)
-- Needs  : 01_roles_and_permissions.sql already run
-- Run the whole file (F5) and read the Messages tab.
-- ============================================================
USE EventEaseDB;
GO

-- ---------- role_Staff (demo_staff) ----------
-- 1. Staff CAN read names from the Staff table
BEGIN TRY
    EXECUTE AS USER = 'demo_staff';
    SELECT TOP 1 StaffID, FullName, Role FROM dbo.Staff;
    REVERT;
    PRINT 'S1 PASS - staff can read Staff(StaffID, FullName, Role)';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'S1 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO

-- 2. Staff can NOT read password hashes
BEGIN TRY
    EXECUTE AS USER = 'demo_staff';
    SELECT TOP 1 PasswordHash FROM dbo.Staff;
    REVERT;
    PRINT 'S2 FAIL - staff could read PasswordHash';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'S2 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- 3. Staff CAN accept / decline a shift (change Status only)
BEGIN TRY
    BEGIN TRAN;
    EXECUTE AS USER = 'demo_staff';
    UPDATE dbo.Shift SET Status = 'Accepted' WHERE ShiftID = 2;
    REVERT;
    ROLLBACK;
    PRINT 'S3 PASS - staff can update Shift.Status';
END TRY
BEGIN CATCH
    REVERT;
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'S3 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO

-- 4. Staff can NOT change shift times
BEGIN TRY
    BEGIN TRAN;
    EXECUTE AS USER = 'demo_staff';
    UPDATE dbo.Shift SET StartTime = '07:00' WHERE ShiftID = 2;
    REVERT;
    ROLLBACK;
    PRINT 'S4 FAIL - staff changed a shift time';
END TRY
BEGIN CATCH
    REVERT;
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'S4 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- 5. Staff can NOT read attendee data
BEGIN TRY
    EXECUTE AS USER = 'demo_staff';
    SELECT TOP 1 * FROM dbo.Attendee;
    REVERT;
    PRINT 'S5 FAIL - staff could read Attendee';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'S5 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- ---------- role_Attendee (demo_attendee) ----------
-- 6. Attendee can NOT read Staff
BEGIN TRY
    EXECUTE AS USER = 'demo_attendee';
    SELECT TOP 1 * FROM dbo.Staff;
    REVERT;
    PRINT 'A1 FAIL - attendee could read Staff';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'A1 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- 7. Attendee can NOT read Shift
BEGIN TRY
    EXECUTE AS USER = 'demo_attendee';
    SELECT TOP 1 * FROM dbo.Shift;
    REVERT;
    PRINT 'A2 FAIL - attendee could read Shift';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'A2 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- 8. Attendee can NOT delete attendees
BEGIN TRY
    BEGIN TRAN;
    EXECUTE AS USER = 'demo_attendee';
    DELETE FROM dbo.Attendee WHERE AttendeeID = 1;
    REVERT;
    ROLLBACK;
    PRINT 'A3 FAIL - attendee deleted a row';
END TRY
BEGIN CATCH
    REVERT;
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'A3 PASS - blocked: ' + ERROR_MESSAGE();
END CATCH
GO

-- ---------- role_Admin (demo_admin) ----------
-- 9. Admin CAN read everything in Staff, Attendee and Shift
BEGIN TRY
    EXECUTE AS USER = 'demo_admin';
    SELECT COUNT(*) AS StaffRows    FROM dbo.Staff;
    SELECT COUNT(*) AS AttendeeRows FROM dbo.Attendee;
    SELECT COUNT(*) AS ShiftRows    FROM dbo.Shift;
    REVERT;
    PRINT 'D1 PASS - admin can read Staff, Attendee and Shift';
END TRY
BEGIN CATCH
    REVERT;
    PRINT 'D1 FAIL - ' + ERROR_MESSAGE();
END CATCH
GO
