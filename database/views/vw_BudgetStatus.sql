
-- ============================================================
-- View   : vw_BudgetStatus
-- Part   : 4 (Approval and Budget)
-- Purpose: Display budget utilization and warn when spending
--          reaches the configured warning percentage.
-- Run    : AFTER 03_Event.sql, 11_Budget.sql and 12_Expense.sql
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER VIEW dbo.vw_BudgetStatus
AS
SELECT
    b.BudgetID,
    b.EventID,
    e.EventName,
    b.TotalAmount AS TotalBudget,
    b.WarningPercent,

    COALESCE(SUM(ex.Amount), 0) AS TotalSpent,

    b.TotalAmount - COALESCE(SUM(ex.Amount), 0)
        AS RemainingBudget,

    CAST(
        CAST(COALESCE(SUM(ex.Amount), 0) AS DECIMAL(18,2))
        * 100.0 / b.TotalAmount
        AS DECIMAL(9,2)
    ) AS PercentSpent,

    CASE
        WHEN COALESCE(SUM(ex.Amount), 0)
             >= b.TotalAmount * (b.WarningPercent / 100.0)
        THEN 'Warning'
        ELSE 'Within Budget'
    END AS BudgetStatus

FROM dbo.Budget AS b

INNER JOIN dbo.Event AS e
    ON b.EventID = e.EventID

LEFT JOIN dbo.Expense AS ex
    ON b.BudgetID = ex.BudgetID

GROUP BY
    b.BudgetID,
    b.EventID,
    e.EventName,
    b.TotalAmount,
    b.WarningPercent;
GO
