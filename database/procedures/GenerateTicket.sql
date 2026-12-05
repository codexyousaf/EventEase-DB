
-- ============================================================
-- Procedure: sp_GenerateTicket
-- Part      : 3 (Registration and Entry)
-- Purpose   : Generate a unique ticket for confirmed registration
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_GenerateTicket
    @RegistrationID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @RegistrationStatus VARCHAR(15);
    DECLARE @TicketID INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @RegistrationStatus = Status
        FROM dbo.Registration WITH (UPDLOCK, HOLDLOCK)
        WHERE RegistrationID = @RegistrationID;

        IF @RegistrationStatus IS NULL
            THROW 50020, 'Registration does not exist.', 1;

        IF @RegistrationStatus <> 'Confirmed'
            THROW 50021, 'Only confirmed registrations can receive tickets.', 1;

        SELECT @TicketID = TicketID
        FROM dbo.Ticket
        WHERE RegistrationID = @RegistrationID;

        IF @TicketID IS NULL
        BEGIN
            INSERT INTO dbo.Ticket
            (
                RegistrationID,
                QRCode,
                Status
            )
            VALUES
            (
                @RegistrationID,
                N'EE-' + CONVERT(NVARCHAR(36), NEWID()),
                'Valid'
            );

            SET @TicketID = SCOPE_IDENTITY();
        END

        COMMIT TRANSACTION;

        SELECT
            TicketID,
            RegistrationID,
            QRCode,
            IssuedAt,
            Status
        FROM dbo.Ticket
        WHERE TicketID = @TicketID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
