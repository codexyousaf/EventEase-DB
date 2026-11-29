
-- Queries of Event, Hall, Session
-- Part 1: (Event Ease  Management)

USE EventEaseDB;
GO


--  Display all events, newest events first
SELECT
    EventID, EventName, EventType,
    StartDate, EndDate, TotalCapacity, Status
FROM dbo.Event
ORDER BY StartDate DESC;


--  Display all halls with their event names
SELECT
    h.HallID,
    h.HallName,
    e.EventName,
    h.Capacity,
    h.MinStaff,
    h.OpenTime,
    h.CloseTime
FROM dbo.Hall AS h
INNER JOIN dbo.Event AS e
    ON e.EventID = h.EventID
ORDER BY e.EventName, h.HallName;


--  Display all sessions with their event and hall
SELECT
    s.SessionID,
    s.Title,
    s.FunctionName,
    e.EventName,
    h.HallName,
    s.StartTime,
    s.EndTime,
    s.Status
FROM dbo.Session AS s
INNER JOIN dbo.Event AS e
    ON e.EventID = s.EventID
INNER JOIN dbo.Hall AS h
    ON h.HallID = s.HallID
ORDER BY s.StartTime;



-- Complete event schedule with hall and session details
SELECT
    e.EventName,
    e.EventType,
    h.HallName,
    s.Title AS SessionTitle,
    s.FunctionName,
    s.StartTime,
    s.EndTime,
    s.Status
FROM dbo.Event AS e
INNER JOIN dbo.Hall AS h
    ON h.EventID = e.EventID
INNER JOIN dbo.Session AS s
    ON s.HallID = h.HallID
   AND s.EventID = e.EventID
ORDER BY e.EventName, s.StartTime;


--  Events that do not have any halls
SELECT
    e.EventID,
    e.EventName
FROM dbo.Event AS e
LEFT JOIN dbo.Hall AS h
    ON h.EventID = e.EventID
WHERE h.HallID IS NULL;


-- . Number of halls assigned to each event
SELECT
    e.EventName,
    COUNT(h.HallID) AS TotalHalls
FROM dbo.Event AS e
LEFT JOIN dbo.Hall AS h
    ON h.EventID = e.EventID
GROUP BY e.EventID, e.EventName
ORDER BY TotalHalls DESC;


--  Number of sessions scheduled in each hall
SELECT
    h.HallName,
    COUNT(s.SessionID) AS TotalSessions
FROM dbo.Hall AS h
LEFT JOIN dbo.Session AS s
    ON s.HallID = h.HallID
GROUP BY h.HallID, h.HallName
ORDER BY TotalSessions DESC;


-- Total duration of sessions in each event (minutes)
SELECT
    e.EventName,
    SUM(DATEDIFF(MINUTE, s.StartTime, s.EndTime))
        AS TotalSessionMinutes
FROM dbo.Event AS e
INNER JOIN dbo.Session AS s
    ON s.EventID = e.EventID
WHERE s.Status <> 'Cancelled'
GROUP BY e.EventID, e.EventName
ORDER BY TotalSessionMinutes DESC;

--. Compare event capacity with total assigned hall capacity
SELECT
    e.EventName,
    e.TotalCapacity AS EventCapacity,
    COALESCE(SUM(h.Capacity), 0) AS TotalHallCapacity,
    e.TotalCapacity - COALESCE(SUM(h.Capacity), 0)
        AS CapacityDifference
FROM dbo.Event AS e
LEFT JOIN dbo.Hall AS h
    ON h.EventID = e.EventID
GROUP BY e.EventID, e.EventName, e.TotalCapacity
ORDER BY e.EventName;

GO
