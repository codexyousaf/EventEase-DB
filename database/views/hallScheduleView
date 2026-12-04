
CREATE OR ALTER VIEW dbo.vw_HallScheduleReport
AS
SELECT
    h.HallID,
    h.HallName,
    h.Capacity AS HallCapacity,

    e.EventID,
    e.EventName,
    e.EventType,

    s.SessionID,
    s.Title AS SessionTitle,
    s.FunctionName,
    s.StartTime,
    s.EndTime,
    s.Status AS SessionStatus,

    DATEDIFF(MINUTE, s.StartTime, s.EndTime)
        AS SessionDurationMinutes

FROM dbo.Hall h

INNER JOIN dbo.Event e
    ON e.EventID = h.EventID

LEFT JOIN dbo.Session s
    ON s.HallID = h.HallID
   AND s.EventID = h.EventID;
GO
