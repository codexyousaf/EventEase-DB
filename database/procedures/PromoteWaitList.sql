
-- ============================================================
-- Procedure: sp_PromoteWaitlist
-- Part      : 3 (Registration and Entry)
-- Purpose   : Promote waitlisted attendees when seats are free
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_PromoteWaitlist
    @EventID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Capacity INT;
    DECLARE @UsedSeats INT;
    DECLARE @NextRegistrationID INT;
    DECLARE @RequiredSeats INT;
    DECLARE @AttendeeID INT;
    DECLARE @GuestCount INT;

    DECLARE @Promoted TABLE
    (
        RegistrationID INT,
        AttendeeID INT
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Capacity = TotalCapacity
        FROM dbo.Event WITH (UPDLOCK, HOLDLOCK)
        WHERE EventID = @EventID;

        IF @Capacity IS NULL
            THROW 50050, 'Event does not exist.', 1;

        SELECT @UsedSeats =
            COALESCE(SUM(1 + GuestCount), 0)
        FROM dbo.Registration
        WHERE EventID = @EventID
          AND Status = 'Confirmed';

        WHILE 1 = 1
        BEGIN
            SET @NextRegistrationID = NULL;

            SELECT TOP (1)
                @NextRegistrationID = RegistrationID,
                @AttendeeID = AttendeeID,
                @GuestCount = GuestCount
            FROM dbo.Registration
            WHERE EventID = @EventID
              AND Status = 'Waitlisted'
            ORDER BY
                WaitlistPosition,
                RegisteredAt,
                RegistrationID;

            IF @NextRegistrationID IS NULL
                BREAK;

            SET @RequiredSeats = 1 + @GuestCount;

            IF @UsedSeats + @RequiredSeats > @Capacity
                BREAK;
            UPDATE dbo.Registration
            SET
                Status = 'Confirmed',
                WaitlistPosition = NULL
            WHERE RegistrationID = @NextRegistrationID;

            -- Generate ticket automatically
            INSERT INTO dbo.Ticket
            (
                RegistrationID,
                QRCode,
                Status
            )
            VALUES
            (
                @NextRegistrationID,
                N'EE-' + CONVERT(NVARCHAR(36), NEWID()),
                'Valid'
            );

            INSERT INTO @Promoted
            VALUES
            (
                @NextRegistrationID,
                @AttendeeID
            );

            SET @UsedSeats = @UsedSeats + @RequiredSeats;
        END

        COMMIT TRANSACTION;

        SELECT
            p.RegistrationID,
            p.AttendeeID,
            t.TicketID,
            t.QRCode,
            r.Status,
            r.RegisteredAt
        FROM @Promoted AS p
        INNER JOIN dbo.Registration AS r
            ON r.RegistrationID = p.RegistrationID
        INNER JOIN dbo.Ticket AS t
            ON t.RegistrationID = p.RegistrationID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
