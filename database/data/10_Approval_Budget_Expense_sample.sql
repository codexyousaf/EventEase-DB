-- ============================================================
-- Sample data: Approval (6), Budget (1) and Expense (5)
-- Part       : 4 (Approval and Budget)
-- Run        : after 10_Approval.sql, 11_Budget.sql, 12_Expense.sql
--              and the existing Staff and Event sample data
-- Note       : inserts only when the relevant event has no rows
--              in the target table. Spending is 92% of the budget.
-- ============================================================
USE EventEaseDB;
GO

DECLARE @EventID INT, @AdminID INT, @BilalID INT,
        @SanaID INT, @HiraID INT, @BudgetID INT;

-- Find the existing event and staff members
SELECT @EventID = EventID FROM dbo.Event
WHERE EventName = 'COMSATS Annual University Gala'
  AND StartDate = '2026-12-05';

SELECT @AdminID = StaffID FROM dbo.Staff
WHERE Email = 'admin@eventease.pk' AND Role = 'Admin';

SELECT @BilalID = StaffID FROM dbo.Staff
WHERE Email = 'bilal@eventease.pk';

SELECT @SanaID = StaffID FROM dbo.Staff
WHERE Email = 'sana@eventease.pk';

SELECT @HiraID = StaffID FROM dbo.Staff
WHERE Email = 'hira@eventease.pk';

IF @EventID IS NULL OR @AdminID IS NULL OR @BilalID IS NULL
   OR @SanaID IS NULL OR @HiraID IS NULL
    THROW 50001, 'Run the Staff and Event sample data first.', 1;

IF (SELECT COUNT(*) FROM dbo.Event
    WHERE EventName = 'COMSATS Annual University Gala'
      AND StartDate = '2026-12-05') <> 1
    THROW 50002, 'Expected exactly one matching sample event.', 1;

SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;

    -- Approval: 3 pending, 2 approved, 1 rejected
    IF NOT EXISTS (SELECT 1 FROM dbo.Approval WHERE EventID = @EventID)
    BEGIN
        INSERT INTO dbo.Approval
            (EventID, RequestType, Details, RequestedBy,
             RequestedAt, Status, DecidedBy, DecidedAt)
        VALUES
            (@EventID, 'Mass Message',
             N'Send event reminders to registered attendees.', @BilalID,
             '2026-12-01T09:00:00', 'Pending', NULL, NULL),
            (@EventID, 'Schedule Change',
             N'Move the Opening Ceremony to 08:30-10:00.', @BilalID,
             '2026-12-01T10:00:00', 'Pending', NULL, NULL),
            (@EventID, 'Cancellation',
             N'Request cancellation of the Career Guidance Session.', @SanaID,
             '2026-12-02T09:00:00', 'Pending', NULL, NULL),
            (@EventID, 'Mass Message',
             N'Send venue information to registered attendees.', @HiraID,
             '2026-12-01T11:00:00', 'Approved', @AdminID, '2026-12-01T12:00:00'),
            (@EventID, 'Mass Message',
             N'Send the event timetable to registered attendees.', @SanaID,
             '2026-12-02T10:00:00', 'Approved', @AdminID, '2026-12-02T11:00:00'),
            (@EventID, 'Schedule Change',
             N'Move the Guest Speaker Session to 09:30-11:00.', @SanaID,
             '2026-12-02T12:00:00', 'Rejected', @AdminID, '2026-12-02T13:00:00');
    END

    -- Budget: Rs. 500,000 with the default 90% warning
    IF NOT EXISTS (SELECT 1 FROM dbo.Budget WHERE EventID = @EventID)
    BEGIN
        INSERT INTO dbo.Budget (EventID, TotalAmount)
        VALUES (@EventID, 500000.00);
    END

    SELECT @BudgetID = BudgetID FROM dbo.Budget
    WHERE EventID = @EventID;

    -- Expense: total Rs. 460,000
    IF NOT EXISTS (SELECT 1 FROM dbo.Expense WHERE BudgetID = @BudgetID)
    BEGIN
        INSERT INTO dbo.Expense
            (BudgetID, Category, Description, Amount, ExpenseDate, RecordedBy)
        VALUES
            (@BudgetID, 'Venue', N'Hall booking charges', 150000.00, '2026-12-01', @AdminID),
            (@BudgetID, 'Food', N'Food and refreshments', 180000.00, '2026-12-02', @AdminID),
            (@BudgetID, 'Decoration', N'Stage and hall decorations', 65000.00, '2026-12-03', @AdminID),
            (@BudgetID, 'Other', N'Sound and presentation equipment', 45000.00, '2026-12-03', @AdminID),
            (@BudgetID, 'Other', N'Printing and event supplies', 20000.00, '2026-12-04', @AdminID);
    END

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
