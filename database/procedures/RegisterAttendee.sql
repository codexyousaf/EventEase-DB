
-- ============================================================
-- Procedure: sp_RegisterAttendee
-- Part      : 3 (Registration and Entry)
-- Purpose   : Register an attendee or place them on waitlist
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RegisterAttendee
    @AttendeeID INT,
    @EventID INT,
    @GuestCount INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Capacity INT;
    DECLARE @UsedSeats INT;
    DECLARE @RequiredSeats INT;
    DECLARE @WaitlistPosition INT;
    DECLARE @RegistrationID INT;
    DECLARE @Status VARCHAR(15);

    IF @GuestCount < 0
        THROW 50010, 'Guest count cannot be negative.', 1;

    SET @RequiredSeats = 1 + @GuestCount;

    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @Capacity = TotalCapacity
        FROM dbo.Event WITH (UPDLOCK, HOLDLOCK)
        WHERE EventID = @EventID;

        IF @Capacity IS NULL
            THROW 50011, 'Event does not exist.', 1;
        IF EXISTS
        (
            SELECT 1
            FROM dbo.Registration
            WHERE AttendeeID = @AttendeeID
              AND EventID = @EventID
        )
            THROW 50012, 'This attendee is already registered for this event.', 1;
        SELECT @UsedSeats =
            COALESCE(SUM(1 + GuestCount), 0)
        FROM dbo.Registration
        WHERE EventID = @EventID
          AND Status = 'Confirmed';

        IF @UsedSeats + @RequiredSeats <= @Capacity
        BEGIN
            SET @Status = 'Confirmed';
            SET @WaitlistPosition = NULL;
        END
        ELSE
        BEGIN
            SET @Status = 'Waitlisted';

            SELECT @WaitlistPosition =
                COALESCE(MAX(WaitlistPosition), 0) + 1
            FROM dbo.Registration
            WHERE EventID = @EventID
              AND Status = 'Waitlisted';
        END

        INSERT INTO dbo.Registration
        (
            AttendeeID,
            EventID,
            GuestCount,
            Status,
            WaitlistPosition
        )
        VALUES
        (
            @AttendeeID,
            @EventID,
            @GuestCount,
            @Status,
            @WaitlistPosition
        );

        SET @RegistrationID = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT
            RegistrationID,
            AttendeeID,
            EventID,
            GuestCount,
            Status,
            WaitlistPosition,
            RegisteredAt
        FROM dbo.Registration
        WHERE RegistrationID = @RegistrationID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
