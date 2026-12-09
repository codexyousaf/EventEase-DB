
-- ============================================================
-- Procedure: sp_ScanTicket
-- Part      : 3 (Registration and Entry)
-- Purpose   : Record attendee entry and exit
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ScanTicket
    @QRCode NVARCHAR(100),
    @HallID INT,
    @ScannedBy INT,
    @ScanType VARCHAR(5)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TicketID INT;
    DECLARE @EventID INT;
    DECLARE @RegistrationStatus VARCHAR(15);
    DECLARE @TicketStatus VARCHAR(10);
    DECLARE @HallEventID INT;
    DECLARE @HallCapacity INT;
    DECLARE @LastScanType VARCHAR(5);
    DECLARE @LastHallID INT;
    DECLARE @CurrentHeadcount INT;

    IF @ScanType NOT IN ('Entry', 'Exit')
        THROW 50030, 'Invalid scan type. Use Entry or Exit.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @TicketID = t.TicketID,
            @TicketStatus = t.Status,
            @RegistrationStatus = r.Status,
            @EventID = r.EventID
        FROM dbo.Ticket AS t WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.Registration AS r
            ON r.RegistrationID = t.RegistrationID
        WHERE t.QRCode = @QRCode;

        IF @TicketID IS NULL
            THROW 50031, 'Invalid QR code.', 1;

        IF @TicketStatus <> 'Valid'
            THROW 50032, 'Ticket is cancelled or invalid.', 1;

        IF @RegistrationStatus <> 'Confirmed'
            THROW 50033, 'Registration is not confirmed.', 1;

        SELECT
            @HallEventID = EventID,
            @HallCapacity = Capacity
        FROM dbo.Hall WITH (UPDLOCK, HOLDLOCK)
        WHERE HallID = @HallID;

        IF @HallEventID IS NULL
            THROW 50034, 'Hall does not exist.', 1;

        IF @HallEventID <> @EventID
            THROW 50035, 'This ticket does not belong to the selected hall event.', 1;

        SELECT TOP (1)
            @LastScanType = ScanType,
            @LastHallID = HallID
        FROM dbo.CheckIn
        WHERE TicketID = @TicketID
        ORDER BY ScanTime DESC, CheckInID DESC;

        IF @ScanType = 'Entry'
        BEGIN

            IF @LastScanType = 'Entry'
                THROW 50036, 'Attendee is already inside a hall.', 1;

            ;WITH LatestScans AS
            (
                SELECT
                    TicketID,
                    HallID,
                    ScanType,
                    ROW_NUMBER() OVER
                    (
                        PARTITION BY TicketID
                        ORDER BY ScanTime DESC, CheckInID DESC
                    ) AS rn
                FROM dbo.CheckIn
            )
            SELECT @CurrentHeadcount = COUNT(*)
            FROM LatestScans
            WHERE rn = 1
              AND HallID = @HallID
              AND ScanType = 'Entry';

            IF @CurrentHeadcount >= @HallCapacity
                THROW 50037, 'Hall capacity has been reached.', 1;
        END
        ELSE
        BEGIN
            IF @LastScanType IS NULL
                THROW 50038, 'Attendee has not entered any hall.', 1;

            IF @LastScanType <> 'Entry'
                THROW 50039, 'Attendee is already outside the hall.', 1;

            IF @LastHallID <> @HallID
                THROW 50040, 'Attendee must exit the hall they entered.', 1;
        END

        INSERT INTO dbo.CheckIn
        (
            TicketID,
            HallID,
            ScannedBy,
            ScanType
        )
        VALUES
        (
            @TicketID,
            @HallID,
            @ScannedBy,
            @ScanType
        );

        COMMIT TRANSACTION;

        SELECT
            CheckInID,
            TicketID,
            HallID,
            ScannedBy,
            ScanType,
            ScanTime
        FROM dbo.CheckIn
        WHERE CheckInID = SCOPE_IDENTITY();

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
