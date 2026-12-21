-- Driver GPS points captured when a point (document) status changes. Idempotent.
IF OBJECT_ID('dbo.DriverLocations','U') IS NULL
    CREATE TABLE dbo.DriverLocations(
        loc_id          bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_DriverLocations PRIMARY KEY,
        loc_user_guid   uniqueidentifier NOT NULL,
        loc_header_guid uniqueidentifier NULL,
        loc_client_code nvarchar(25)     NULL,
        loc_status      int              NOT NULL,
        loc_latitude    float            NOT NULL,
        loc_longitude   float            NOT NULL,
        loc_date        datetime2(0)     NOT NULL CONSTRAINT DF_DriverLocations_date DEFAULT SYSDATETIME()
    );
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DriverLocations_user_date' AND object_id = OBJECT_ID('dbo.DriverLocations'))
    CREATE INDEX IX_DriverLocations_user_date ON dbo.DriverLocations(loc_user_guid, loc_date);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DriverLocations_date' AND object_id = OBJECT_ID('dbo.DriverLocations'))
    CREATE INDEX IX_DriverLocations_date ON dbo.DriverLocations(loc_date) INCLUDE (loc_user_guid);
GO
