
-- ============================================================
-- Trigger: trg_Registration_CancelTicket
-- Part   : 3 (Registration and Entry)
-- Purpose: Automatically cancel tickets when registration
--          is cancelled
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER TRIGGER dbo.trg_Registration_CancelTicket
ON dbo.Registration
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE t
    SET t.Status = 'Cancelled'

    FROM dbo.Ticket AS t

    INNER JOIN inserted AS i
        ON i.RegistrationID = t.RegistrationID

    INNER JOIN deleted AS d
        ON d.RegistrationID = i.RegistrationID

    WHERE i.Status = 'Cancelled'
      AND d.Status <> 'Cancelled'
      AND t.Status <> 'Cancelled';

END
GO
