-- ============================================================
-- Security: roles and permissions
-- Part    : 2 (People and Staff)
-- Roles   : role_Admin, role_Staff, role_Attendee
-- Run     : LAST. It is safe to run again whenever a teammate adds
--           a new table, procedure or view - every grant checks that
--           the object exists first, so missing objects are skipped.
-- ============================================================
USE EventEaseDB;
GO

-- 1) Create the three roles ---------------------------------
IF DATABASE_PRINCIPAL_ID('role_Admin')    IS NULL CREATE ROLE role_Admin;
IF DATABASE_PRINCIPAL_ID('role_Staff')    IS NULL CREATE ROLE role_Staff;
IF DATABASE_PRINCIPAL_ID('role_Attendee') IS NULL CREATE ROLE role_Attendee;
GO

-- 2) role_Admin: full data access on everything in dbo ------
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::dbo TO role_Admin;
GO

-- 3) role_Staff: sees schedules and shifts, scans tickets ----
IF OBJECT_ID('dbo.Shift', 'U') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.Shift TO role_Staff;
    GRANT UPDATE (Status) ON dbo.Shift TO role_Staff;   -- accept / decline only
END
IF OBJECT_ID('dbo.Staff', 'U') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.Staff (StaffID, FullName, Role) TO role_Staff;
    DENY  SELECT ON dbo.Staff (PasswordHash)            TO role_Staff;
END
IF OBJECT_ID('dbo.Attendee', 'U') IS NOT NULL
    DENY SELECT, INSERT, UPDATE, DELETE ON dbo.Attendee TO role_Staff;

IF OBJECT_ID('dbo.vw_StaffCoverage', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_StaffCoverage TO role_Staff;

IF OBJECT_ID('dbo.Event',   'U') IS NOT NULL GRANT SELECT ON dbo.Event   TO role_Staff;
IF OBJECT_ID('dbo.Hall',    'U') IS NOT NULL GRANT SELECT ON dbo.Hall    TO role_Staff;
IF OBJECT_ID('dbo.Session', 'U') IS NOT NULL GRANT SELECT ON dbo.Session TO role_Staff;
IF OBJECT_ID('dbo.Ticket',  'U') IS NOT NULL GRANT SELECT ON dbo.Ticket  TO role_Staff;
IF OBJECT_ID('dbo.CheckIn', 'U') IS NOT NULL GRANT SELECT, INSERT ON dbo.CheckIn TO role_Staff;
GO

-- 4) role_Attendee: public event info only -------------------
--    Registration, ticket and attendee changes should go through
--    Part 3's stored procedures (add GRANT EXECUTE lines below once
--    those procedures exist; the procedures use ownership chaining,
--    so the attendee needs no direct table permission).
IF OBJECT_ID('dbo.Staff', 'U') IS NOT NULL
    DENY SELECT, INSERT, UPDATE, DELETE ON dbo.Staff TO role_Attendee;
IF OBJECT_ID('dbo.Shift', 'U') IS NOT NULL
    DENY SELECT, INSERT, UPDATE, DELETE ON dbo.Shift TO role_Attendee;

IF OBJECT_ID('dbo.Event',   'U') IS NOT NULL GRANT SELECT ON dbo.Event   TO role_Attendee;
IF OBJECT_ID('dbo.Session', 'U') IS NOT NULL GRANT SELECT ON dbo.Session TO role_Attendee;
IF OBJECT_ID('dbo.Hall',    'U') IS NOT NULL GRANT SELECT ON dbo.Hall    TO role_Attendee;

-- Example for later (change the name to Part 3's real procedure):
-- IF OBJECT_ID('dbo.sp_RegisterAttendee', 'P') IS NOT NULL
--     GRANT EXECUTE ON dbo.sp_RegisterAttendee TO role_Attendee;
GO

-- 5) Demo users (no login) so the roles can be tested --------
IF DATABASE_PRINCIPAL_ID('demo_admin')    IS NULL CREATE USER demo_admin    WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('demo_staff')    IS NULL CREATE USER demo_staff    WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('demo_attendee') IS NULL CREATE USER demo_attendee WITHOUT LOGIN;
GO

ALTER ROLE role_Admin    ADD MEMBER demo_admin;
ALTER ROLE role_Staff    ADD MEMBER demo_staff;
ALTER ROLE role_Attendee ADD MEMBER demo_attendee;
GO
