-- ============================================================
-- Table : Registration
-- Part  : 3 (Registration and Entry)
-- ============================================================

USE EventEaseDB;
GO

IF OBJECT_ID(N'dbo.Registration', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Registration
    (
        RegistrationID INT IDENTITY(1,1) NOT NULL,
        AttendeeID INT NOT NULL,
        EventID INT NOT NULL,
        GuestCount INT NOT NULL DEFAULT 0,
        RegisteredAt DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Status VARCHAR(15) NOT NULL,
        WaitlistPosition INT NULL,

        CONSTRAINT PK_Registration
            PRIMARY KEY (RegistrationID),

        CONSTRAINT FK_Registration_Attendee
            FOREIGN KEY (AttendeeID)
            REFERENCES dbo.Attendee(AttendeeID),

        CONSTRAINT FK_Registration_Event
            FOREIGN KEY (EventID)
            REFERENCES dbo.Event(EventID),

        CONSTRAINT UQ_Registration_Attendee_Event
            UNIQUE (AttendeeID, EventID),

        CONSTRAINT CK_Registration_GuestCount
            CHECK (GuestCount >= 0),

        CONSTRAINT CK_Registration_Status
            CHECK (Status IN
                ('Confirmed', 'Waitlisted', 'Cancelled')),

        CONSTRAINT CK_Registration_Waitlist
            CHECK (
                (Status = 'Waitlisted'
                 AND WaitlistPosition IS NOT NULL
                 AND WaitlistPosition > 0)

                OR

                (Status IN ('Confirmed', 'Cancelled')
                 AND WaitlistPosition IS NULL)
            )
    );
END
GO