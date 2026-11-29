-- ============================================================
-- Table : Ticket
-- Part  : 3 (Registration and Entry)
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.Ticket', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Ticket
    (
        TicketID INT IDENTITY(1,1) NOT NULL,
        RegistrationID INT NOT NULL,
        QRCode NVARCHAR(100) NOT NULL,
        IssuedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Status VARCHAR(10) NOT NULL DEFAULT 'Valid',

        CONSTRAINT PK_Ticket
            PRIMARY KEY (TicketID),

        CONSTRAINT FK_Ticket_Registration
            FOREIGN KEY (RegistrationID)
            REFERENCES dbo.Registration(RegistrationID),

        CONSTRAINT UQ_Ticket_Registration
            UNIQUE (RegistrationID),

        CONSTRAINT UQ_Ticket_QRCode
            UNIQUE (QRCode),

        CONSTRAINT CK_Ticket_Status
            CHECK (Status IN ('Valid', 'Cancelled'))
    );
END
GO