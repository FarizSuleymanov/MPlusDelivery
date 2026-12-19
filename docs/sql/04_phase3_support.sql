/*
  04_phase3_support.sql  (DRAFT - NOT EXECUTED, waits for user OK)
  Database: MPlusDelivery1. Idempotent. Does not change existing procedures/data.
  Pre-checks by SELECT: no duplicate SharingHeaders.shh_code; no duplicate (ups_user_guid, ups_name).
  Contents: unique indexes, AuditLog, IdempotencyKeys, ERP abstraction procedure for warehouses.
*/
SET XACT_ABORT ON;
BEGIN TRAN;

-- 1) Unique sharing code (also protects the "new code" race)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='UX_SharingHeaders_code' AND object_id=OBJECT_ID('dbo.SharingHeaders'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_SharingHeaders_code ON dbo.SharingHeaders(shh_code);

-- 2) One permission row per (user, name)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='UX_UserPermissions_user_name' AND object_id=OBJECT_ID('dbo.UserPermissions'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_UserPermissions_user_name ON dbo.UserPermissions(ups_user_guid, ups_name);

-- 3) Audit log for dbor write operations
IF OBJECT_ID('dbo.AuditLog','U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditLog(
        aud_id        bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_AuditLog PRIMARY KEY,
        aud_date      datetime2(0)  NOT NULL CONSTRAINT DF_AuditLog_date DEFAULT SYSUTCDATETIME(),
        aud_user_guid uniqueidentifier NULL,
        aud_action    varchar(50)   NOT NULL,   -- e.g. user.create, user.delete, setting.update
        aud_entity    varchar(50)   NOT NULL,
        aud_entity_id varchar(64)   NULL,
        aud_details   nvarchar(max) NULL,       -- JSON; never contains passwords or FTP password values
        aud_ip        varchar(45)   NULL
    );
    CREATE NONCLUSTERED INDEX IX_AuditLog_date ON dbo.AuditLog(aud_date DESC);
    CREATE NONCLUSTERED INDEX IX_AuditLog_entity ON dbo.AuditLog(aud_entity, aud_entity_id);
END

-- 4) Idempotency keys (stock transfer and other non-repeatable writes)
IF OBJECT_ID('dbo.IdempotencyKeys','U') IS NULL
    CREATE TABLE dbo.IdempotencyKeys(
        idk_key       varchar(64)  NOT NULL,
        idk_endpoint  varchar(100) NOT NULL,
        idk_user_guid uniqueidentifier NULL,
        idk_created   datetime2(0) NOT NULL CONSTRAINT DF_Idk_created DEFAULT SYSUTCDATETIME(),
        idk_response  nvarchar(max) NULL,
        CONSTRAINT PK_IdempotencyKeys PRIMARY KEY (idk_key, idk_endpoint)
    );

COMMIT;
GO

-- 5) ERP abstraction: warehouse list. Body is ERP specific (current ERP: Mikro).
--    For another ERP (e.g. Logo) replace ONLY the SELECT inside this procedure; the API contract stays
--    (columns: wh_no int, wh_name nvarchar(100)).
CREATE OR ALTER PROCEDURE dbo.sp_ErpGetWarehouses
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @db sysname = (SELECT TOP 1 set_value FROM dbo.Settings WHERE set_name = 'MikroDBName');
    IF @db IS NULL OR DB_ID(@db) IS NULL
    BEGIN
        RAISERROR('ERP database is not configured.', 16, 1);
        RETURN;
    END
    DECLARE @sql nvarchar(max) =
        N'SELECT CAST(dep_no AS int) AS wh_no, CAST(dep_adi AS nvarchar(100)) AS wh_name FROM '
        + QUOTENAME(@db) + N'.dbo.DEPOLAR ORDER BY dep_no';
    EXEC sys.sp_executesql @sql;
END
GO
