-- ============================================================
-- Table : CheckIn
-- Part  : 3 (Registration and Entry)
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.CheckIn', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CheckIn
    (
        CheckInID INT IDENTITY(1,1) NOT NULL,
        TicketID INT NOT NULL,
        HallID INT NOT NULL,
        ScannedBy INT NOT NULL,
        ScanType VARCHAR(5) NOT NULL,
        ScanTime DATETIME2 NOT NULL DEFAULT SYSDATETIME(),

        CONSTRAINT PK_CheckIn
            PRIMARY KEY (CheckInID),

        CONSTRAINT FK_CheckIn_Ticket
            FOREIGN KEY (TicketID)
            REFERENCES dbo.Ticket(TicketID),

        CONSTRAINT FK_CheckIn_Hall
            FOREIGN KEY (HallID)
            REFERENCES dbo.Hall(HallID),

        CONSTRAINT FK_CheckIn_Staff
            FOREIGN KEY (ScannedBy)
            REFERENCES dbo.Staff(StaffID),

        CONSTRAINT CK_CheckIn_ScanType
            CHECK (ScanType IN ('Entry', 'Exit'))
    );
END
GO