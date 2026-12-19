/*
  01_auth_and_indexes.sql  (DRAFT - NOT EXECUTED, waits for user OK)
  Database: MPlusDelivery1
  Purpose: secure login support for dbor + indexes for list/report screens.
  Idempotent: safe to run more than once. Does not change existing procedures.
  Pre-checks done by SELECT: no duplicate Users.usr_name; SharingLines.shl_guid is unique and NOT NULL (44344 rows).
*/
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
