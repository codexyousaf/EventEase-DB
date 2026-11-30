-- ============================================================
-- Table  : Expense
-- Part   : 4 (Approval and Budget)
-- Run    : after 01_Staff.sql and 11_Budget.sql
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.Expense', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Expense
    (
        ExpenseID INT IDENTITY(1,1) NOT NULL,
        BudgetID INT NOT NULL,
        Category VARCHAR(20) NOT NULL,
        Description NVARCHAR(200) NOT NULL,
        Amount DECIMAL(12,2) NOT NULL,
        ExpenseDate DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
        RecordedBy INT NOT NULL,

        CONSTRAINT PK_Expense
            PRIMARY KEY (ExpenseID),

        CONSTRAINT FK_Expense_Budget
            FOREIGN KEY (BudgetID)
            REFERENCES dbo.Budget(BudgetID),

        CONSTRAINT FK_Expense_Staff
            FOREIGN KEY (RecordedBy)
            REFERENCES dbo.Staff(StaffID),

        CONSTRAINT CK_Expense_Category
            CHECK (Category IN ('Venue', 'Food', 'Decoration', 'Other')),

        CONSTRAINT CK_Expense_Amount
            CHECK (Amount > 0)
    );
END
GO