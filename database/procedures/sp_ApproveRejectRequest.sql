
-- ============================================================
-- Procedure: sp_ApproveRejectRequest
-- Part      : 4 (Approval and Budget)
-- Purpose   : Approve or reject an approval request.
--             Approved schedule changes and cancellations are
--             applied to the relevant session.
-- Run       : AFTER 05_Session.sql and 10_Approval.sql
-- ============================================================

USE EventEaseDB;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ApproveRejectRequest
    @ApprovalID INT,
    @AdminID INT,
    @Decision VARCHAR(10),
    @SessionID INT = NULL,
    @NewStartTime DATETIME2 = NULL,
    @NewEndTime DATETIME2 = NULL,
    @NewHallID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @EventID INT;
    DECLARE @RequestType VARCHAR(20);
    DECLARE @CurrentApprovalStatus VARCHAR(10);

    DECLARE @SessionEventID INT;
    DECLARE @SessionStatus VARCHAR(15);
    DECLARE @CurrentHallID INT;
    DECLARE @TargetHallID INT;

    DECLARE @HallEventID INT;
    DECLARE @HallOpenTime TIME;
    DECLARE @HallCloseTime TIME;

    DECLARE @EventStartDate DATE;
    DECLARE @EventEndDate DATE;

    -- Validate decision
    IF @Decision IS NULL OR @Decision NOT IN ('Approved', 'Rejected')
        THROW 50001, 'Decision must be Approved or Rejected.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Get and lock the approval request
        SELECT
            @EventID = EventID,
            @RequestType = RequestType,
            @CurrentApprovalStatus = Status
        FROM dbo.Approval WITH (UPDLOCK, HOLDLOCK)
        WHERE ApprovalID = @ApprovalID;

        IF @EventID IS NULL
            THROW 50002, 'Approval request does not exist.', 1;

        IF @CurrentApprovalStatus <> 'Pending'
            THROW 50003, 'Only pending requests can be decided.', 1;

        -- Verify that the person making the decision is an Admin
        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Staff
            WHERE StaffID = @AdminID
              AND Role = 'Admin'
        )
            THROW 50004, 'Only an Admin can approve or reject requests.', 1;

        -- Rejected requests do not modify any session
        IF @Decision = 'Rejected'
        BEGIN
            IF @SessionID IS NOT NULL
               OR @NewStartTime IS NOT NULL
               OR @NewEndTime IS NOT NULL
               OR @NewHallID IS NOT NULL
                THROW 50005, 'Session details must not be supplied when rejecting a request.', 1;

            UPDATE dbo.Approval
            SET
                Status = 'Rejected',
                DecidedBy = @AdminID,
                DecidedAt = SYSDATETIME()
            WHERE ApprovalID = @ApprovalID;
        END

        ELSE
        BEGIN
            -- ================================================
            -- APPROVED CANCELLATION
            -- ================================================
            IF @RequestType = 'Cancellation'
            BEGIN
                IF @SessionID IS NULL
                    THROW 50006, 'SessionID is required for a cancellation.', 1;

                IF @NewStartTime IS NOT NULL
                   OR @NewEndTime IS NOT NULL
                   OR @NewHallID IS NOT NULL
                    THROW 50007, 'New schedule details are not required for cancellation.', 1;

                SELECT
                    @SessionEventID = EventID,
                    @SessionStatus = Status
                FROM dbo.Session WITH (UPDLOCK, HOLDLOCK)
                WHERE SessionID = @SessionID;

                IF @SessionEventID IS NULL
                    THROW 50008, 'Session does not exist.', 1;

                IF @SessionEventID <> @EventID
                    THROW 50009, 'Session does not belong to this event.', 1;

                IF @SessionStatus = 'Cancelled'
                    THROW 50010, 'Session is already cancelled.', 1;

                UPDATE dbo.Session
                SET Status = 'Cancelled'
                WHERE SessionID = @SessionID;
            END

            -- ================================================
            -- APPROVED SCHEDULE CHANGE
            -- ================================================
            ELSE IF @RequestType = 'Schedule Change'
            BEGIN
                IF @SessionID IS NULL
                   OR @NewStartTime IS NULL
                   OR @NewEndTime IS NULL
                    THROW 50011, 'SessionID, NewStartTime and NewEndTime are required.', 1;

                IF @NewEndTime <= @NewStartTime
                    THROW 50012, 'End time must be later than start time.', 1;

                SELECT
                    @SessionEventID = EventID,
                    @SessionStatus = Status,
                    @CurrentHallID = HallID
                FROM dbo.Session WITH (UPDLOCK, HOLDLOCK)
                WHERE SessionID = @SessionID;

                IF @SessionEventID IS NULL
                    THROW 50013, 'Session does not exist.', 1;

                IF @SessionEventID <> @EventID
                    THROW 50014, 'Session does not belong to this event.', 1;

                IF @SessionStatus = 'Cancelled'
                    THROW 50015, 'A cancelled session cannot be rescheduled.', 1;

                -- Keep the existing hall unless a new one is supplied
                SET @TargetHallID = COALESCE(@NewHallID, @CurrentHallID);

                -- Verify that the selected hall belongs to the event
                SELECT
                    @HallEventID = EventID,
                    @HallOpenTime = OpenTime,
                    @HallCloseTime = CloseTime
                FROM dbo.Hall WITH (UPDLOCK, HOLDLOCK)
                WHERE HallID = @TargetHallID;

                IF @HallEventID IS NULL
                    THROW 50016, 'Selected hall does not exist.', 1;

                IF @HallEventID <> @EventID
                    THROW 50017, 'Selected hall does not belong to this event.', 1;

                -- Check event dates
                SELECT
                    @EventStartDate = StartDate,
                    @EventEndDate = EndDate
                FROM dbo.Event
                WHERE EventID = @EventID;

                IF CAST(@NewStartTime AS DATE) <> CAST(@NewEndTime AS DATE)
                    THROW 50018, 'A session must start and end on the same date.', 1;

                IF CAST(@NewStartTime AS DATE) < @EventStartDate
                   OR CAST(@NewEndTime AS DATE) > @EventEndDate
                    THROW 50019, 'Session must be within the event dates.', 1;

                -- Check hall operating hours
                IF CAST(@NewStartTime AS TIME) < @HallOpenTime
                   OR CAST(@NewEndTime AS TIME) > @HallCloseTime
                    THROW 50020, 'New session time is outside hall operating hours.', 1;

                -- Prevent overlapping sessions in the selected hall
                IF EXISTS
                (
                    SELECT 1
                    FROM dbo.Session AS s WITH (UPDLOCK, HOLDLOCK)
                    WHERE s.HallID = @TargetHallID
                      AND s.SessionID <> @SessionID
                      AND s.Status <> 'Cancelled'
                      AND s.StartTime < @NewEndTime
                      AND s.EndTime > @NewStartTime
                )
                    THROW 50021, 'Another session already occupies this hall during the selected time.', 1;

                -- Apply the approved schedule change
                UPDATE dbo.Session
                SET
                    HallID = @TargetHallID,
                    StartTime = @NewStartTime,
                    EndTime = @NewEndTime,
                    Status = 'Changed'
                WHERE SessionID = @SessionID;
            END

            -- ================================================
            -- APPROVED MASS MESSAGE
            -- ================================================
            ELSE IF @RequestType = 'Mass Message'
            BEGIN
                IF @SessionID IS NOT NULL
                   OR @NewStartTime IS NOT NULL
                   OR @NewEndTime IS NOT NULL
                   OR @NewHallID IS NOT NULL
                    THROW 50022, 'Session details are not required for mass messages.', 1;

                -- Records approval only.
                -- Actual message delivery requires a messaging service.
            END

            ELSE
                THROW 50023, 'Unsupported request type.', 1;

            -- Record the Admin decision
            UPDATE dbo.Approval
            SET
                Status = 'Approved',
                DecidedBy = @AdminID,
                DecidedAt = SYSDATETIME()
            WHERE ApprovalID = @ApprovalID;
        END

        COMMIT TRANSACTION;

        -- Return the approval and associated session information
        SELECT
            a.ApprovalID,
            a.EventID,
            a.RequestType,
            a.Details,
            a.Status AS ApprovalStatus,
            a.DecidedBy,
            a.DecidedAt,
            s.SessionID,
            s.Title AS SessionTitle,
            s.HallID,
            s.StartTime,
            s.EndTime,
            s.Status AS SessionStatus
        FROM dbo.Approval AS a
        LEFT JOIN dbo.Session AS s
            ON s.SessionID = @SessionID
        WHERE a.ApprovalID = @ApprovalID;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END
GO
