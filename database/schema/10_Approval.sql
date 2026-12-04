-- ============================================================
-- Table  : Approval
-- Part   : 4 (Approval and Budget)
-- Run    : after 01_Staff.sql and 03_Event.sql
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.Approval', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Approval
    (
        ApprovalID INT IDENTITY(1,1) NOT NULL,
        EventID INT NOT NULL,
        RequestType VARCHAR(20) NOT NULL,
        Details NVARCHAR(MAX) NOT NULL,
        RequestedBy INT NOT NULL,
        RequestedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Status VARCHAR(10) NOT NULL DEFAULT 'Pending',
        DecidedBy INT NULL,
        DecidedAt DATETIME2 NULL,

        CONSTRAINT PK_Approval
            PRIMARY KEY (ApprovalID),

        CONSTRAINT FK_Approval_Event
            FOREIGN KEY (EventID)
            REFERENCES dbo.Event(EventID),

        CONSTRAINT FK_Approval_RequestedBy
            FOREIGN KEY (RequestedBy)
            REFERENCES dbo.Staff(StaffID),

        CONSTRAINT FK_Approval_DecidedBy
            FOREIGN KEY (DecidedBy)
            REFERENCES dbo.Staff(StaffID),

        CONSTRAINT CK_Approval_RequestType
            CHECK (RequestType IN
                ('Mass Message', 'Schedule Change', 'Cancellation')),

        CONSTRAINT CK_Approval_Status
            CHECK (Status IN ('Pending', 'Approved', 'Rejected')),

        CONSTRAINT CK_Approval_Decision
            CHECK (
                (Status = 'Pending'
                 AND DecidedBy IS NULL
                 AND DecidedAt IS NULL)
                OR
                (Status IN ('Approved', 'Rejected')
                 AND DecidedBy IS NOT NULL
                 AND DecidedAt IS NOT NULL)
            )
    );
END
GO