
-- ============================================================
-- View: vw_LiveHallHeadcount
-- Part: 3 (Registration and Entry)
-- Purpose: Display live hall occupancy and capacity status
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER VIEW dbo.vw_LiveHallHeadcount
AS

WITH LatestScans AS
(
    SELECT
        TicketID,
        HallID,
        ScanType,

        ROW_NUMBER() OVER
        (
            PARTITION BY TicketID
            ORDER BY ScanTime DESC, CheckInID DESC
        ) AS rn

    FROM dbo.CheckIn
)

SELECT
    h.HallID,
    h.HallName,

    e.EventID,
    e.EventName,

    h.Capacity AS HallCapacity,

    COUNT(ls.TicketID) AS CurrentHeadcount,

    h.Capacity - COUNT(ls.TicketID) AS RemainingSeats,

    CAST
    (
        COUNT(ls.TicketID) * 100.0 /
        NULLIF(h.Capacity, 0)
        AS DECIMAL(5,2)
    ) AS CapacityPercentage,

    CASE
        WHEN COUNT(ls.TicketID) > h.Capacity
            THEN 'Over Capacity'

        WHEN COUNT(ls.TicketID) = h.Capacity
            THEN 'At Capacity'

        ELSE 'Available'
    END AS CapacityStatus

FROM dbo.Hall AS h

INNER JOIN dbo.Event AS e
    ON e.EventID = h.EventID

LEFT JOIN LatestScans AS ls
    ON ls.HallID = h.HallID
   AND ls.rn = 1
   AND ls.ScanType = 'Entry'

GROUP BY
    h.HallID,
    h.HallName,
    e.EventID,
    e.EventName,
    h.Capacity;
GO
