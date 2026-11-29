-- ============================================================
-- Sample data: Registration, Ticket and CheckIn
-- Part       : 3 (Registration and Entry)
-- Event      : COMSATS Annual University Gala
-- Run        : after Staff, Attendee, Event, Hall and Shift
--              sample data and registration-related tables
-- Note       : All foreign key IDs are retrieved dynamically.
--              Runs only when all three tables are empty.
-- ============================================================

USE EventEaseDB;
GO

SET XACT_ABORT ON;

DECLARE @EventID INT;
DECLARE @HallID INT;
DECLARE @StaffID INT;
DECLARE @TotalCapacity INT;
DECLARE @HallCapacity INT;

BEGIN TRY
    BEGIN TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM dbo.Registration)
       AND NOT EXISTS (SELECT 1 FROM dbo.Ticket)
       AND NOT EXISTS (SELECT 1 FROM dbo.CheckIn)
    BEGIN

        -- Find the existing active event
        IF (
            SELECT COUNT(*)
            FROM dbo.Event
            WHERE EventName = 'COMSATS Annual University Gala'
            AND Status = 'Active'
            AND StartDate = '2026-12-05'
            AND EndDate = '2026-12-05'
        ) <> 1
            THROW 50101, 'Expected one matching active event.', 1;

        SELECT @EventID = EventID,
               @TotalCapacity = TotalCapacity
        FROM dbo.Event
        WHERE EventName = 'COMSATS Annual University Gala'
        AND Status = 'Active'
        AND StartDate = '2026-12-05'
        AND EndDate = '2026-12-05';

        -- Find Main Auditorium for this event
        IF (
            SELECT COUNT(*)
            FROM dbo.Hall
            WHERE EventID = @EventID
            AND HallName = 'Main Auditorium'
        ) <> 1
            THROW 50102, 'Expected one matching hall.', 1;

        SELECT @HallID = HallID,
               @HallCapacity = Capacity
        FROM dbo.Hall
        WHERE EventID = @EventID
        AND HallName = 'Main Auditorium';

        -- Find Bilal Ahmed using his email
        SELECT @StaffID = StaffID
        FROM dbo.Staff
        WHERE Email = 'bilal@eventease.pk'
        AND Role = 'Staff';

        IF @StaffID IS NULL
            THROW 50103, 'Required staff member not found.', 1;

        -- Verify the staff member's accepted shift
        IF NOT EXISTS (
            SELECT 1
            FROM dbo.Shift
            WHERE StaffID = @StaffID
            AND HallID = @HallID
            AND ShiftDate = '2026-12-05'
            AND StartTime <= '09:00'
            AND EndTime >= '10:30'
            AND Status = 'Accepted'
        )
            THROW 50104, 'Required staff shift not found.', 1;

        -- Verify hall opening and closing times
        IF NOT EXISTS (
            SELECT 1
            FROM dbo.Hall
            WHERE HallID = @HallID
            AND OpenTime <= '09:00'
            AND CloseTime >= '10:30'
        )
            THROW 50105, 'Scan times are outside hall hours.', 1;

        -- Retrieve the 60 sample attendees using their emails
        DECLARE @SampleAttendees TABLE
        (
            AttendeeID INT PRIMARY KEY
        );

        INSERT INTO @SampleAttendees (AttendeeID)
        SELECT A.AttendeeID
        FROM dbo.Attendee A
        CROSS JOIN
        (
            VALUES
                ('Zainab'), ('Hamza'), ('Maryam'),
                ('Ali'), ('Noor'), ('Saad'), ('Iqra'),
                ('Danish'), ('Laiba'), ('Faizan')
        ) AS F(FirstName)
        CROSS JOIN
        (
            VALUES
                ('Tariq'), ('Iqbal'), ('Hassan'),
                ('Shah'), ('Butt'), ('Javed')
        ) AS L(LastName)
        WHERE A.Email =
            LOWER(F.FirstName) + '.' +
            LOWER(L.LastName) + '@mail.com';

        -- Verify that all sample attendees exist
        IF (SELECT COUNT(*) FROM @SampleAttendees) <> 60
            THROW 50106, 'Expected 60 sample attendees.', 1;

        -- Check event capacity
        IF (SELECT COUNT(*) FROM @SampleAttendees)
            > @TotalCapacity
            THROW 50107, 'Event capacity exceeded.', 1;

        -- Check hall capacity for sample entry scans
        IF @HallCapacity < 10
            THROW 50108, 'Insufficient hall capacity.', 1;

        -- Insert confirmed registrations
        INSERT INTO dbo.Registration
        (
            AttendeeID,
            EventID,
            GuestCount,
            RegisteredAt,
            Status,
            WaitlistPosition
        )
        SELECT
            AttendeeID,
            @EventID,
            0,
            '2026-12-01T09:00:00',
            'Confirmed',
            NULL
        FROM @SampleAttendees;

        -- Generate tickets for confirmed registrations
        INSERT INTO dbo.Ticket
        (
            RegistrationID,
            QRCode,
            IssuedAt,
            Status
        )
        SELECT
            RegistrationID,
            CONVERT(NVARCHAR(100), NEWID()),
            '2026-12-01T09:00:00',
            'Valid'
        FROM dbo.Registration
        WHERE EventID = @EventID
        AND Status = 'Confirmed';

        -- Record entry scans for 10 attendees
        INSERT INTO dbo.CheckIn
        (
            TicketID,
            HallID,
            ScannedBy,
            ScanType,
            ScanTime
        )
        SELECT TOP 10
            T.TicketID,
            @HallID,
            @StaffID,
            'Entry',
            '2026-12-05T09:00:00'
        FROM dbo.Ticket T
        INNER JOIN dbo.Registration R
            ON T.RegistrationID = R.RegistrationID
        WHERE R.EventID = @EventID
        AND T.Status = 'Valid'
        ORDER BY T.TicketID;

        -- Record exit scans for 3 of those attendees
        INSERT INTO dbo.CheckIn
        (
            TicketID,
            HallID,
            ScannedBy,
            ScanType,
            ScanTime
        )
        SELECT TOP 3
            TicketID,
            HallID,
            @StaffID,
            'Exit',
            '2026-12-05T10:30:00'
        FROM dbo.CheckIn
        WHERE HallID = @HallID
        AND ScanType = 'Entry'
        ORDER BY TicketID;

        PRINT 'Sample data inserted successfully.';

    END
    ELSE
    BEGIN
        PRINT 'Existing data found. Sample insertion skipped.';
    END;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- ---------- Verification ----------

SELECT * FROM dbo.Registration;

SELECT * FROM dbo.Ticket;

SELECT * FROM dbo.CheckIn;
GO