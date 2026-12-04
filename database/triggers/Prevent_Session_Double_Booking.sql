USE EventEaseDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_Session_PreventDoubleBooking
ON dbo.Session
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.Session AS s
              ON  s.HallID     = i.HallID
              AND s.SessionID <> i.SessionID
              AND s.EventID    = i.EventID
        WHERE i.Status <> 'Cancelled'
          AND s.Status <> 'Cancelled'
          AND s.StartTime < i.EndTime
          AND s.EndTime   > i.StartTime
    )
    BEGIN
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW 50002, 'Double booking detected: this hall already has a session scheduled at that time.', 1;
    END
END
GO
