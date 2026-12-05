
-- ============================================================
-- Procedure: sp_AddExpense
-- Part      : 4 (Approval and Budget)
-- Purpose   : Add a new expense against an event budget.
-- Run       : AFTER 11_Budget.sql and 12_Expense.sql
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_AddExpense
    @BudgetID INT,
    @Category VARCHAR(20),
    @Description NVARCHAR(200),
    @Amount DECIMAL(12,2),
    @RecordedBy INT,
    @ExpenseDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @NewExpenseID INT;

    -- Validate BudgetID
    IF @BudgetID IS NULL
        THROW 50001, 'BudgetID is required.', 1;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.Budget
        WHERE BudgetID = @BudgetID
    )
        THROW 50002, 'Budget does not exist.', 1;

    -- Validate category
    IF @Category IS NULL
       OR @Category NOT IN ('Venue', 'Food', 'Decoration', 'Other')
        THROW 50003, 'Invalid expense category.', 1;

    -- Validate description
    IF @Description IS NULL
       OR LEN(LTRIM(RTRIM(@Description))) = 0
        THROW 50004, 'Expense description is required.', 1;

    -- Validate amount
    IF @Amount IS NULL OR @Amount <= 0
        THROW 50005, 'Expense amount must be greater than zero.', 1;

    -- Validate staff member
    IF @RecordedBy IS NULL
       OR NOT EXISTS
       (
           SELECT 1
           FROM dbo.Staff
           WHERE StaffID = @RecordedBy
       )
        THROW 50006, 'RecordedBy must be a valid StaffID.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Insert the new expense
        INSERT INTO dbo.Expense
        (
            BudgetID,
            Category,
            Description,
            Amount,
            ExpenseDate,
            RecordedBy
        )
        VALUES
        (
            @BudgetID,
            @Category,
            @Description,
            @Amount,
            COALESCE(@ExpenseDate, CAST(GETDATE() AS DATE)),
            @RecordedBy
        );

        SET @NewExpenseID = CONVERT(INT, SCOPE_IDENTITY());

        COMMIT TRANSACTION;

        -- Display the newly added expense
        SELECT
            e.ExpenseID,
            b.EventID,
            ev.EventName,
            e.BudgetID,
            e.Category,
            e.Description,
            e.Amount,
            e.ExpenseDate,
            e.RecordedBy,
            s.FullName AS RecordedByName
        FROM dbo.Expense AS e
        INNER JOIN dbo.Budget AS b
            ON e.BudgetID = b.BudgetID
        INNER JOIN dbo.Event AS ev
            ON b.EventID = ev.EventID
        INNER JOIN dbo.Staff AS s
            ON e.RecordedBy = s.StaffID
        WHERE e.ExpenseID = @NewExpenseID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
