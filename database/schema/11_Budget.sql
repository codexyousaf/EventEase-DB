-- ============================================================
-- Table  : Budget
-- Part   : 4 (Approval and Budget)
-- Run    : after 03_Event.sql
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.Budget', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Budget
    (
        BudgetID INT IDENTITY(1,1) NOT NULL,
        EventID INT NOT NULL,
        TotalAmount DECIMAL(12,2) NOT NULL,
        WarningPercent INT NOT NULL DEFAULT 90,

        CONSTRAINT PK_Budget
            PRIMARY KEY (BudgetID),

        CONSTRAINT FK_Budget_Event
            FOREIGN KEY (EventID)
            REFERENCES dbo.Event(EventID),

        CONSTRAINT UQ_Budget_Event
            UNIQUE (EventID),

        CONSTRAINT CK_Budget_TotalAmount
            CHECK (TotalAmount > 0)
    );
END
GO