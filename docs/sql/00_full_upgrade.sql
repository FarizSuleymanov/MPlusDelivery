/*
  00_full_upgrade.sql  -  MPlusDelivery database upgrade for the new BackOffice (dbor) + dapi v1 API
  ============================================================================================
  Target:    MS SQL Server, database MPlusDelivery1 (run it while connected to that database).
  Use case:  a server that still runs the OLD version -> after this script it matches the NEW version.
  Safe:      idempotent (every step checks what already exists); can be re-run any number of times.
             Does not delete or rewrite existing data. Existing legacy procedures keep working
             (only sp_getSharingReport gets a query hint, see section 5).
  Run:       SSMS (Execute) or: sqlcmd -S <server> -d MPlusDelivery1 -E -b -i 00_full_upgrade.sql
  Order:     run this script BEFORE deploying the new dapi / dbor.
  NOT included on purpose: test accounts (02_test_user.sql, 05_test_admin.sql are local test helpers).

  Sections
   1. Auth support: Users hash/lockout columns, unique usr_name, RefreshTokens, SharingLines PK + indexes,
      UserPermissions index, trigger trg_Users_LegacyPassChanged           (was 01_auth_and_indexes.sql)
   2. IX_SharingHeaders_date_code                                         (was 03_sharingheaders_index.sql)
   3. Phase 3 support: unique sharing code, unique (user, permission), AuditLog, IdempotencyKeys,
      sp_ErpGetWarehouses (ERP abstraction)                               (was 04_phase3_support.sql)
   4. (reserved)
   5. sp_getSharingReport: OPTION (HASH JOIN) (30 s -> ~2 s for 30 days)  (was 06_report_sp_hash_join.sql)

  Pre-conditions that the script relies on (verified on the reference DB; check on a new server):
   - no duplicate Users.usr_name, SharingHeaders.shh_code, or (UserPermissions.ups_user_guid, ups_name);
   - SharingLines.shl_guid unique and NOT NULL;
   - Settings has MikroDBName (used by sp_ErpGetWarehouses and the report).
  A failed unique-index step rolls back its own transaction and stops with an error message.
*/
SET NOCOUNT ON;
GO

PRINT '== 1. Auth support ==';
GO
SET XACT_ABORT ON;
BEGIN TRAN;

-- 1) Users: new nullable columns for server-side password hashing and lockout
IF COL_LENGTH('dbo.Users','usr_pass_hash')    IS NULL ALTER TABLE dbo.Users ADD usr_pass_hash    varbinary(64) NULL;
IF COL_LENGTH('dbo.Users','usr_pass_salt')    IS NULL ALTER TABLE dbo.Users ADD usr_pass_salt    varbinary(32) NULL;
IF COL_LENGTH('dbo.Users','usr_pass_algo')    IS NULL ALTER TABLE dbo.Users ADD usr_pass_algo    varchar(30)   NULL; -- e.g. 'PBKDF2-SHA256-100000'
IF COL_LENGTH('dbo.Users','usr_pass_updated') IS NULL ALTER TABLE dbo.Users ADD usr_pass_updated datetime2(0)  NULL;
IF COL_LENGTH('dbo.Users','usr_lastlogin')    IS NULL ALTER TABLE dbo.Users ADD usr_lastlogin    datetime2(0)  NULL;
IF COL_LENGTH('dbo.Users','usr_failedcount')  IS NULL ALTER TABLE dbo.Users ADD usr_failedcount  int NOT NULL CONSTRAINT DF_Users_failedcount DEFAULT 0;
IF COL_LENGTH('dbo.Users','usr_lockoutend')   IS NULL ALTER TABLE dbo.Users ADD usr_lockoutend   datetime2(0)  NULL;

-- 2) Unique user name (no duplicates exist today)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='UX_Users_usr_name' AND object_id=OBJECT_ID('dbo.Users'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_Users_usr_name ON dbo.Users(usr_name);

-- 3) Refresh tokens (only a hash of the token is stored)
IF OBJECT_ID('dbo.RefreshTokens','U') IS NULL
BEGIN
    CREATE TABLE dbo.RefreshTokens(
        rtk_guid        uniqueidentifier NOT NULL CONSTRAINT PK_RefreshTokens PRIMARY KEY DEFAULT NEWID(),
        rtk_user_guid   uniqueidentifier NOT NULL,
        rtk_token_hash  varbinary(32)    NOT NULL,
        rtk_created     datetime2(0)     NOT NULL DEFAULT SYSUTCDATETIME(),
        rtk_expires     datetime2(0)     NOT NULL,
        rtk_revoked     datetime2(0)     NULL,
        rtk_replaced_by uniqueidentifier NULL,
        rtk_created_ip  varchar(45)      NULL
    );
    CREATE UNIQUE NONCLUSTERED INDEX UX_RefreshTokens_hash ON dbo.RefreshTokens(rtk_token_hash);
    CREATE NONCLUSTERED INDEX IX_RefreshTokens_user ON dbo.RefreshTokens(rtk_user_guid);
END

-- 4) SharingLines: primary key + indexes (table is a heap today)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.SharingLines') AND is_primary_key=1)
    ALTER TABLE dbo.SharingLines ADD CONSTRAINT PK_SharingLines PRIMARY KEY NONCLUSTERED (shl_guid);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_SharingLines_header' AND object_id=OBJECT_ID('dbo.SharingLines'))
    CREATE NONCLUSTERED INDEX IX_SharingLines_header ON dbo.SharingLines(shl_header_guid);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_SharingLines_car' AND object_id=OBJECT_ID('dbo.SharingLines'))
    CREATE NONCLUSTERED INDEX IX_SharingLines_car ON dbo.SharingLines(shl_car_guid);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_SharingLines_client_status' AND object_id=OBJECT_ID('dbo.SharingLines'))
    CREATE NONCLUSTERED INDEX IX_SharingLines_client_status ON dbo.SharingLines(shl_client_code, shl_status);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_UserPermissions_user' AND object_id=OBJECT_ID('dbo.UserPermissions'))
    CREATE NONCLUSTERED INDEX IX_UserPermissions_user ON dbo.UserPermissions(ups_user_guid);

COMMIT;
GO

-- 5) Keep legacy and new hashes consistent: when the legacy usr_pass changes
--    (old procs / mobile login flow), drop the new hash so the next login re-hashes it.
--    API updates of the new hash columns do not touch usr_pass, so they do not fire this.
CREATE OR ALTER TRIGGER dbo.trg_Users_LegacyPassChanged ON dbo.Users
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(usr_pass)
        UPDATE u SET usr_pass_hash=NULL, usr_pass_salt=NULL, usr_pass_algo=NULL, usr_pass_updated=NULL
        FROM dbo.Users u
        JOIN inserted i ON i.usr_guid=u.usr_guid
        JOIN deleted  d ON d.usr_guid=u.usr_guid
        WHERE ISNULL(i.usr_pass,'') <> ISNULL(d.usr_pass,'');
END
GO

PRINT '== 2. SharingHeaders index ==';
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_SharingHeaders_date_code' AND object_id=OBJECT_ID('dbo.SharingHeaders'))
    CREATE NONCLUSTERED INDEX IX_SharingHeaders_date_code ON dbo.SharingHeaders(shh_date) INCLUDE (shh_code, shh_description);
GO

PRINT '== 3. Phase 3 support ==';
GO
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

PRINT '== 5. sp_getSharingReport hint ==';
GO
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_getSharingReport'));
IF @d IS NULL
    PRINT 'sp_getSharingReport not found - skipped (this server has no legacy report procedure).';
ELSE IF CHARINDEX(N'OPTION (HASH JOIN)', @d) > 0
    PRINT 'sp_getSharingReport already patched - skipped.';
ELSE IF CHARINDEX(N'EXECUTE sp_executesql @query;', @d) = 0
    PRINT 'sp_getSharingReport has an unexpected body - NOT patched (review manually).';
ELSE
BEGIN
    SET @d = STUFF(@d, CHARINDEX(N'CREATE PROCEDURE', @d), LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    SET @d = REPLACE(@d, N'EXECUTE sp_executesql @query;', N'SET @query = @query + N'' OPTION (HASH JOIN)'';' + CHAR(13) + CHAR(10) + N'    EXECUTE sp_executesql @query;');
    EXEC (@d);
    PRINT 'sp_getSharingReport patched (OPTION (HASH JOIN)).';
END
GO
PRINT '== 6. DriverLocations ==';
GO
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
PRINT '== 7. UserWorkplaces + driver capacity ==';
GO
IF OBJECT_ID('dbo.UserWorkplaces','U') IS NULL
    CREATE TABLE dbo.UserWorkplaces(
        uwp_user_guid uniqueidentifier NOT NULL,
        uwp_workplace int              NOT NULL, -- Logo L_CAPIDIV.NR; -1 = all workplaces
        CONSTRAINT PK_UserWorkplaces PRIMARY KEY (uwp_user_guid, uwp_workplace)
    );
GO
IF COL_LENGTH('dbo.Users','usr_capacity_kg') IS NULL ALTER TABLE dbo.Users ADD usr_capacity_kg decimal(10,2) NULL; -- vehicle mass capacity, kg
IF COL_LENGTH('dbo.Users','usr_max_orders')  IS NULL ALTER TABLE dbo.Users ADD usr_max_orders  int           NULL; -- max deliveries (qaime count) per run
GO
PRINT '== 8. Settings: longer values (LObject API URL and key) ==';
GO
IF COL_LENGTH('dbo.Settings','set_value') < 400 -- bytes: 400 = nvarchar(200)
    ALTER TABLE dbo.Settings ALTER COLUMN set_value nvarchar(200) NOT NULL;
GO
PRINT 'Upgrade finished.';
GO
