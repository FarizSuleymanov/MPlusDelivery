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
IF OBJECT_ID('dbo.UserTargetWarehouses','U') IS NULL
    CREATE TABLE dbo.UserTargetWarehouses(
        utw_user_guid uniqueidentifier NOT NULL,
        utw_warehouse int              NOT NULL, -- ERP warehouse a driver's car stock may be transferred to
        CONSTRAINT PK_UserTargetWarehouses PRIMARY KEY (utw_user_guid, utw_warehouse)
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
PRINT '== 9. Logo procedures (sp_Logo*) and removal of unused objects ==';
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LogoPrepareSql
    @Sql  nvarchar(max) OUTPUT,
    @Firm int = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Db sysname, @Period int, @Root nvarchar(300), @FirmPrefix nvarchar(400);
    SELECT @Db     = MAX(CASE WHEN set_name = 'LogoDBName'   THEN set_value END),
           @Firm   = TRY_CAST(MAX(CASE WHEN set_name = 'LogoFirmNo'   THEN set_value END) AS int),
           @Period = TRY_CAST(MAX(CASE WHEN set_name = 'LogoPeriodNo' THEN set_value END) AS int)
    FROM dbo.Settings
    WHERE set_name IN ('LogoDBName', 'LogoFirmNo', 'LogoPeriodNo');

    IF @Db IS NULL OR DB_ID(@Db) IS NULL OR @Firm IS NULL OR @Period IS NULL
        THROW 50409, 'Logo settings are incomplete.', 1;

    SET @Root = QUOTENAME(@Db) + N'.[dbo].';
    SET @FirmPrefix = @Root + N'LG_' + FORMAT(@Firm, '000') + N'_';
    SET @Sql = REPLACE(@Sql, N'{DB}', @Root);
    SET @Sql = REPLACE(@Sql, N'{FIRM}', @FirmPrefix);
    SET @Sql = REPLACE(@Sql, N'{PER}', @FirmPrefix + FORMAT(@Period, '00') + N'_');
    SET @Sql = REPLACE(@Sql, N'{LV}', @Root + N'LV_' + FORMAT(@Firm, '000') + N'_' + FORMAT(@Period, '00') + N'_');
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetWorkplaces
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @Sql nvarchar(max) = N'
        SELECT [NR], [NAME] FROM {DB}[L_CAPIDIV] WHERE [FIRMNR] = @Firm ORDER BY [NR];';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int', @Firm;
END
GO
-- @Workplaces: comma separated division numbers, NULL = all.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetWarehouses
    @Workplaces varchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @Sql nvarchar(max) = N'
        SELECT [NR], [NAME] FROM {DB}[L_CAPIWHOUSE]
        WHERE [FIRMNR] = @Firm
          AND (@Workplaces IS NULL OR CHARINDEX('','' + CONVERT(varchar(12), [DIVISNR]) + '','', '','' + @Workplaces + '','') > 0)
        ORDER BY [NR];';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int, @Workplaces varchar(max)', @Firm, @Workplaces;
END
GO
-- Qaimes (dispatch TRCODE 8 / return dispatch TRCODE 3) not invoiced and not yet in a sharing.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetUnsharedFiches
    @DateFirst  date,
    @DateLast   date,
    @Workplaces varchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @DateEnd date = DATEADD(DAY, 1, @DateLast);
    DECLARE @Sql nvarchar(max) = N'
        SELECT CASE f.[TRCODE] WHEN 8 THEN 1 ELSE 0 END AS FicheType,
               cl.[CODE] AS ClientCode, cl.[DEFINITION_] AS ClientName, cl.[INCHARGE] AS Coords,
               f.[FICHENO] AS FicheNo, f.[NETTOTAL] AS Total, ISNULL(w.[Weight], 0) AS Weight, {CAR} AS CarGuid,
               ISNULL(mw.[Cnt], 0) AS MissingCnt, mw.[Names] AS MissingNames
        FROM {PER}STFICHE f
        INNER JOIN {FIRM}CLCARD cl ON cl.[LOGICALREF] = f.[CLIENTREF]
        INNER JOIN {DB}[L_CAPIWHOUSE] wh ON wh.[FIRMNR] = @Firm AND wh.[NR] = f.[SOURCEINDEX]
        -- Weight = quantity x weight of the unit selected on the line (no unit conversion); missing weight counts as 0.
        OUTER APPLY (SELECT SUM(l.[AMOUNT] * ISNULL(u.[WEIGHT], 0)) AS [Weight]
                     FROM {PER}STLINE l
                     LEFT JOIN {FIRM}ITMUNITA u ON u.[ITEMREF] = l.[STOCKREF] AND u.[UNITLINEREF] = l.[UOMREF]
                     WHERE l.[STFICHEREF] = f.[LOGICALREF] AND l.[LINETYPE] = 0) w
        OUTER APPLY (SELECT COUNT(*) AS [Cnt],
                            STUFF((SELECT TOP 5 ''|'' + it.[CODE] + '' '' + ISNULL(it.[NAME], '''')
                                   FROM (SELECT DISTINCT l2.[STOCKREF] FROM {PER}STLINE l2
                                         LEFT JOIN {FIRM}ITMUNITA m2 ON m2.[ITEMREF] = l2.[STOCKREF] AND m2.[UNITLINEREF] = l2.[UOMREF]
                                         WHERE l2.[STFICHEREF] = f.[LOGICALREF] AND l2.[LINETYPE] = 0 AND ISNULL(m2.[WEIGHT], 0) = 0) x
                                   INNER JOIN {FIRM}ITEMS it ON it.[LOGICALREF] = x.[STOCKREF]
                                   ORDER BY it.[CODE] FOR XML PATH(''''), TYPE).value(''.'', ''nvarchar(max)''), 1, 1, '''') AS [Names]
                     FROM (SELECT DISTINCT l3.[STOCKREF] FROM {PER}STLINE l3
                           LEFT JOIN {FIRM}ITMUNITA m3 ON m3.[ITEMREF] = l3.[STOCKREF] AND m3.[UNITLINEREF] = l3.[UOMREF]
                           WHERE l3.[STFICHEREF] = f.[LOGICALREF] AND l3.[LINETYPE] = 0 AND ISNULL(m3.[WEIGHT], 0) = 0) y) mw
        {CARJOIN}
        LEFT JOIN [dbo].[SharingLines] shl
               ON shl.[shl_fiche_series] COLLATE DATABASE_DEFAULT = f.[FICHENO] COLLATE DATABASE_DEFAULT
              AND shl.[shl_fiche_type] = CASE f.[TRCODE] WHEN 8 THEN 1 ELSE 0 END AND shl.[shl_status] <> 5
        WHERE f.[TRCODE] IN (3, 8) AND f.[BILLED] = 0 AND f.[INVOICEREF] = 0 AND f.[CANCELLED] = 0
          AND f.[DATE_] >= @DateFirst AND f.[DATE_] < @DateEnd AND shl.[shl_guid] IS NULL
          AND (@Workplaces IS NULL OR CHARINDEX('','' + CONVERT(varchar(12), wh.[DIVISNR]) + '','', '','' + @Workplaces + '','') > 0)
        ORDER BY CarGuid, f.[FICHENO];';

    -- Car suggestion: driver region code = client tax-office code, unless AI distribution is on (then empty).
    DECLARE @Empty nvarchar(100) = N'CAST(''00000000-0000-0000-0000-000000000000'' AS uniqueidentifier)';
    IF EXISTS (SELECT 1 FROM dbo.Settings WHERE set_name = 'AiAutoDistribute' AND set_value = '1')
    BEGIN
        SET @Sql = REPLACE(@Sql, N'{CAR}', @Empty);
        SET @Sql = REPLACE(@Sql, N'{CARJOIN}', N'');
    END
    ELSE
    BEGIN
        SET @Sql = REPLACE(@Sql, N'{CAR}', N'ISNULL(d.[usr_guid], ' + @Empty + N')');
        SET @Sql = REPLACE(@Sql, N'{CARJOIN}', N'
        OUTER APPLY (SELECT TOP 1 u.[usr_guid] FROM [dbo].[Users] u
                     WHERE u.[usr_roll] = 2 AND u.[usr_status] = 1 AND cl.[TAXOFFCODE] <> ''''
                       AND u.[usr_regioncode] COLLATE DATABASE_DEFAULT = cl.[TAXOFFCODE] COLLATE DATABASE_DEFAULT
                     ORDER BY u.[usr_guid]) d');
    END

    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int, @DateFirst date, @DateEnd date, @Workplaces varchar(max)',
         @Firm, @DateFirst, @DateEnd, @Workplaces;
END
GO
-- Same result shape as sp_getSharingReport. @Code filters by sharing code, otherwise by sharing date.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetSharingReport
    @DateFirst date,
    @DateLast  date,
    @Code      nvarchar(50) = NULL,
    @AllName   nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Filter nvarchar(200) = CASE
        WHEN ISNULL(@Code, N'') <> N'' THEN N'shh.[shh_code] = @Code'
        ELSE N'shh.[shh_date] >= @DateFirst AND shh.[shh_date] < DATEADD(DAY, 1, @DateLast)' END;

    DECLARE @Dates nvarchar(max) = N'
        OUTER APPLY (SELECT TOP 1 f.[LOGICALREF], f.[DATE_], f.[INVOICEREF] FROM {PER}STFICHE f
                     WHERE f.[FICHENO] COLLATE DATABASE_DEFAULT = shl.[shl_fiche_series] COLLATE DATABASE_DEFAULT
                       AND f.[TRCODE] = CASE shl.[shl_fiche_type] WHEN 0 THEN 3 ELSE 8 END AND f.[CANCELLED] = 0
                     ORDER BY f.[LOGICALREF] DESC) st
        OUTER APPLY (SELECT TOP 1 i.[DATE_] FROM {PER}INVOICE i WHERE i.[LOGICALREF] = st.[INVOICEREF] AND st.[INVOICEREF] > 0) inv
        OUTER APPLY (SELECT TOP 1 o.[DATE_] FROM {PER}STLINE l INNER JOIN {PER}ORFICHE o ON o.[LOGICALREF] = l.[ORDFICHEREF]
                     WHERE l.[STFICHEREF] = st.[LOGICALREF] AND l.[ORDFICHEREF] > 0) ord';

    DECLARE @Cols nvarchar(max) = N'
        shl.[shl_guid] AS SharingLineGuid, shl.[shl_client_code] AS ClientCode, shl.[shl_client_description] AS ClientDescription,
        shl.[shl_client_latitude] AS ClientLatitude, shl.[shl_client_longitude] AS ClientLongitude,
        shl.[shl_fiche_series] AS FicheSeries, shl.[shl_fiche_number] AS FicheNumber, shl.[shl_fiche_total] AS FicheTotal,
        shl.[shl_fiche_weight] AS FicheWeight, shl.[shl_distance] AS Distance, shl.[shl_status] AS [Status],
        CASE WHEN ISNULL(shl.[shl_completion_type], 0) = 0 THEN ''Tamam'' ELSE ''Natamam'' END AS ComplationType,
        shh.[shh_code] AS SharingCode, CONVERT(varchar, shh.[shh_date], 104) AS SharingDate,
        ISNULL(CONVERT(varchar, ord.[DATE_], 104), '''') AS MikroOrderDate,
        ISNULL(CONVERT(varchar, st.[DATE_], 104), '''') AS MikroFicheDate,
        ISNULL(CONVERT(varchar, inv.[DATE_], 104), '''') AS MikroInvoiceDate,
        shl.[shl_fiche_type] AS FicheType';

    DECLARE @Sql nvarchar(max) = N'
        SELECT DISTINCT CAST(''00000000-0000-0000-0000-000000000000'' AS uniqueidentifier) AS CarGuid, @AllName AS CarDriver,
               ''00-ZZ-000'' AS CarNumber,' + @Cols + N'
        FROM [dbo].[SharingLines] shl
        INNER JOIN [dbo].[SharingHeaders] shh ON shh.[shh_guid] = shl.[shl_header_guid]' + @Dates + N'
        WHERE ' + @Filter + N'
        UNION ALL
        SELECT DISTINCT car.[usr_guid], car.[usr_fullname], car.[usr_carnumber],' + @Cols + N'
        FROM [dbo].[Users] car
        INNER JOIN [dbo].[SharingLines] shl ON shl.[shl_car_guid] = car.[usr_guid]
        INNER JOIN [dbo].[SharingHeaders] shh ON shh.[shh_guid] = shl.[shl_header_guid]' + @Dates + N'
        WHERE car.[usr_roll] = 2 AND car.[usr_status] = 1 AND ' + @Filter + N'
;';

    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@DateFirst date, @DateLast date, @Code nvarchar(50), @AllName nvarchar(100)',
         @DateFirst, @DateLast, @Code, @AllName;
END
GO
-- Stock of one warehouse: SUM(ONHAND) of the Logo view LV_fff_pp_GNTOTST per item (only > 0), in the item's main unit.
-- UnitFactor = main units in one unit of the CarStockUnit line (ITMUNITA CONVFACT2/CONVFACT1), SelectedUnit = its name.
-- An item without that unit keeps the main unit (factor 1). Qty stays in the main unit.
-- The Logo database needs that view and the indexed views LV_fff_pp_STINVTOT_V1..V5 under it.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetCarStock
    @Warehouse int
AS
BEGIN
    SET NOCOUNT ON;
    -- Unit the car stock is shown in: line number 1..4 of the item's units (setting CarStockUnit).
    DECLARE @UnitNo int = ISNULL((SELECT TOP 1 TRY_CAST(set_value AS int) FROM dbo.Settings WHERE set_name = 'CarStockUnit'), 1);
    IF @UnitNo NOT BETWEEN 1 AND 4 SET @UnitNo = 1;
    DECLARE @Sql nvarchar(max) = N'
        SELECT i.[CODE], i.[NAME], q.[Qty], ISNULL(u.[NAME], '''') AS Unit,
               CAST(CASE WHEN a.[CONVFACT1] > 0 AND a.[CONVFACT2] > 0 THEN a.[CONVFACT2] / a.[CONVFACT1] ELSE 1 END AS float) AS UnitFactor,
               ISNULL(CASE WHEN a.[CONVFACT1] > 0 AND a.[CONVFACT2] > 0 THEN s.[NAME] ELSE u.[NAME] END, '''') AS SelectedUnit
        FROM (SELECT t.[STOCKREF], SUM(t.[ONHAND]) AS Qty FROM {LV}GNTOTST t WHERE t.[INVENNO] = @Warehouse
              GROUP BY t.[STOCKREF] HAVING SUM(t.[ONHAND]) > 0) q
        INNER JOIN {FIRM}ITEMS i ON i.[LOGICALREF] = q.[STOCKREF]
        LEFT JOIN {FIRM}UNITSETL u ON u.[UNITSETREF] = i.[UNITSETREF] AND u.[MAINUNIT] = 1
        LEFT JOIN {FIRM}UNITSETL s ON s.[UNITSETREF] = i.[UNITSETREF] AND s.[LINENR] = @UnitNo AND s.[MAINUNIT] = 0
        LEFT JOIN {FIRM}ITMUNITA a ON a.[ITEMREF] = i.[LOGICALREF] AND a.[UNITLINEREF] = s.[LOGICALREF]
        ORDER BY i.[NAME];';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Warehouse int, @UnitNo int', @Warehouse, @UnitNo;
END
GO
-- Mobile: today's qaime lines of one client of a driver, same shape as sp_getPointFiches.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetPointFiches
    @DriverGuid uniqueidentifier,
    @ClientCode nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT DISTINCT shl.[shl_fiche_type] AS FicheType, shl.[shl_guid] AS SharingLineGuid, shl.[shl_fiche_series] AS Series,
               shl.[shl_fiche_number] AS Number, shl.[shl_fiche_total] AS Total,
               CASE WHEN shlp.[shl_guid] IS NULL THEN 0 ELSE 1 END AS HasPassedFiche,
               l.[STFICHELNNO] AS [LineNo], i.[CODE] AS ItemCode, i.[NAME] AS ItemName, l.[AMOUNT] AS Amount,
               ISNULL(u.[NAME], '''') AS Unit, ROUND(l.[LINENET], 2) AS LineTotal,
               CASE WHEN shl.[shl_fiche_type] = 0 THEN l.[LOGICALREF] ELSE 0 END AS OrderRecNo
        FROM [dbo].[SharingLines] shl
        INNER JOIN [dbo].[SharingHeaders] shh ON shh.[shh_guid] = shl.[shl_header_guid]
        INNER JOIN {PER}STFICHE f ON f.[FICHENO] COLLATE DATABASE_DEFAULT = shl.[shl_fiche_series] COLLATE DATABASE_DEFAULT
                                 AND f.[TRCODE] = CASE shl.[shl_fiche_type] WHEN 0 THEN 3 ELSE 8 END AND f.[CANCELLED] = 0
        INNER JOIN {PER}STLINE l ON l.[STFICHEREF] = f.[LOGICALREF] AND l.[LINETYPE] IN (0, 1) AND l.[CANCELLED] = 0
        INNER JOIN {FIRM}ITEMS i ON i.[LOGICALREF] = l.[STOCKREF]
        LEFT JOIN {FIRM}UNITSETL u ON u.[LOGICALREF] = l.[UOMREF]
        LEFT JOIN [dbo].[SharingLines] shlp ON shlp.[shl_fiche_series] = shl.[shl_fiche_series]
                                           AND shlp.[shl_fiche_number] = shl.[shl_fiche_number] AND shlp.[shl_status] = 5
        WHERE shl.[shl_car_guid] = @DriverGuid AND shl.[shl_status] IN (0, 1, 2)
          AND CAST(shh.[shh_date] AS date) = CAST(GETDATE() AS date) AND shl.[shl_client_code] = @ClientCode
        ORDER BY Series, Number, [LineNo];';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@DriverGuid uniqueidentifier, @ClientCode nvarchar(50)', @DriverGuid, @ClientCode;
END
GO
-- 1 when the qaime already has an invoice.
CREATE OR ALTER PROCEDURE dbo.sp_LogoCheckInvoice
    @FicheNo nvarchar(50),
    @TrCode  int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT CASE WHEN EXISTS (SELECT 1 FROM {PER}STFICHE f
                WHERE f.[FICHENO] COLLATE DATABASE_DEFAULT = @FicheNo COLLATE DATABASE_DEFAULT AND f.[TRCODE] = @TrCode
                  AND f.[CANCELLED] = 0 AND (f.[INVOICEREF] > 0 OR f.[BILLED] = 1)) THEN 1 ELSE 0 END;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@FicheNo nvarchar(50), @TrCode int', @FicheNo, @TrCode;
END
GO
-- Highest numeric suffix (8 digits) among documents with exactly this prefix. @Kind: I = invoice, T/R = stock fiche.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetNextDocumentNumber
    @Kind   char(1),
    @Prefix nvarchar(10)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT ISNULL(MAX(TRY_CAST(SUBSTRING([FICHENO], LEN(@Prefix) + 1, 17) AS int)), 0)
        FROM {TABLE}
        WHERE LEFT([FICHENO], LEN(@Prefix)) = @Prefix COLLATE Latin1_General_CS_AS
          AND LEN([FICHENO]) = LEN(@Prefix) + 8
          AND SUBSTRING([FICHENO], LEN(@Prefix) + 1, 17) NOT LIKE ''%[^0-9]%'';';
    SET @Sql = REPLACE(@Sql, N'{TABLE}', CASE WHEN @Kind = 'I' THEN N'{PER}INVOICE' ELSE N'{PER}STFICHE' END);
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Prefix nvarchar(10)', @Prefix;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetFiche
    @FicheNo nvarchar(50),
    @TrCode  int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT [LOGICALREF], [CANCELLED] FROM {PER}STFICHE
        WHERE [FICHENO] COLLATE DATABASE_DEFAULT = @FicheNo COLLATE DATABASE_DEFAULT AND [TRCODE] = @TrCode;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@FicheNo nvarchar(50), @TrCode int', @FicheNo, @TrCode;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetFicheLines
    @FicheRef int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT [STFICHELNNO], [LOGICALREF] FROM {PER}STLINE
        WHERE [STFICHEREF] = @FicheRef AND [LINETYPE] IN (0, 1) AND [CANCELLED] = 0;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@FicheRef int', @FicheRef;
END
GO
-- Main unit code of an item.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetItemUnits
    @ItemCode nvarchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Sql nvarchar(max) = N'
        SELECT TOP 1 u.[CODE] FROM {FIRM}ITEMS i
        INNER JOIN {FIRM}UNITSETL u ON u.[UNITSETREF] = i.[UNITSETREF] AND u.[MAINUNIT] = 1
        WHERE i.[CODE] = @ItemCode;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@ItemCode nvarchar(50)', @ItemCode;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetWarehouseDivision
    @Warehouse int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @Sql nvarchar(max) = N'
        SELECT [DIVISNR] FROM {DB}[L_CAPIWHOUSE] WHERE [FIRMNR] = @Firm AND [NR] = @Warehouse;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int, @Warehouse int', @Firm, @Warehouse;
END
GO
PRINT 'Logo procedures created.';
GO
-- B. Cleanup: an object is skipped when something outside this list still references it.
SET NOCOUNT ON;
DECLARE @Drop TABLE (Name sysname NOT NULL PRIMARY KEY);
INSERT INTO @Drop (Name) VALUES
    (N'sp_UserInsertUpdate'), (N'sp_UserDelete'), (N'sp_UserStatus'), (N'sp_changeUserPassword'),
    (N'sp_SharingHeadersInsertUpdate'), (N'sp_SharingLinesInsert'), (N'sp_SharingDelete'),
    (N'fn_getSharingLines'), (N'fn_getUserPermissions'),
    (N'fn_GetRegistrationDataForUser'), (N'fn_GetRegistrationDataForSharing'),
    (N'sp_getSharingReport_old'), (N'sp_getSharingReportOld'), (N'sp_getSharingReportisleyen15082025'),
    (N'sp_getUnsharedFichesOld');

DECLARE @name sysname, @id int, @type char(2), @sql nvarchar(400), @blockers nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT d.Name, o.object_id, o.type
    FROM @Drop d
    JOIN sys.objects o ON o.schema_id = SCHEMA_ID(N'dbo') AND o.name = d.Name;
OPEN c;
FETCH NEXT FROM c INTO @name, @id, @type;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @blockers = NULL;
    SELECT @blockers = STRING_AGG(CONVERT(nvarchar(max), OBJECT_NAME(e.referencing_id)), N', ')
    FROM sys.sql_expression_dependencies e
    WHERE e.referenced_id = @id
      AND OBJECT_NAME(e.referencing_id) NOT IN (SELECT Name FROM @Drop);

    IF @blockers IS NOT NULL
        PRINT N'SKIPPED  dbo.' + @name + N' - still referenced by: ' + @blockers;
    ELSE
    BEGIN
        SET @sql = CASE
            WHEN @type = 'P' THEN N'DROP PROCEDURE [dbo].' + QUOTENAME(@name)
            WHEN @type IN ('FN', 'IF', 'TF') THEN N'DROP FUNCTION [dbo].' + QUOTENAME(@name) END;
        EXEC sys.sp_executesql @sql;
        PRINT N'DROPPED  dbo.' + @name;
    END
    FETCH NEXT FROM c INTO @name, @id, @type;
END
CLOSE c;
DEALLOCATE c;
GO
-- Unused user types (DROP TYPE fails by itself if a column or parameter still uses one).
DROP TYPE IF EXISTS dbo.nvarchar_barkodstr;
DROP TYPE IF EXISTS dbo.nvarchar_belgeno;
DROP TYPE IF EXISTS dbo.nvarchar_evrakseri;
DROP TYPE IF EXISTS dbo.nvarchar_maxhesapisimno;
GO
PRINT 'Cleanup finished.';
GO
PRINT '== 10. SharingLines: room for Logo qaime numbers ==';
GO
IF EXISTS (SELECT 1 FROM sys.columns
           WHERE object_id = OBJECT_ID(N'dbo.SharingLines') AND name = N'shl_fiche_series'
             AND max_length > 0 AND max_length < 40) -- bytes: 40 = nvarchar(20)
    ALTER TABLE dbo.SharingLines ALTER COLUMN shl_fiche_series nvarchar(20) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL;
GO
PRINT '== 11. Logo loading sheet ==';
GO
-- Loading sheet of a sharing: goods per car and warehouse, summed by item and unit (sales qaimes only; promo lines included).
-- A qaime that is not found in Logo comes back as a row with MissingFiche filled.
CREATE OR ALTER PROCEDURE dbo.sp_LogoGetLoadingSheet
    @SharingGuid uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @Sql nvarchar(max) = N'
        SELECT shl.[shl_car_guid] AS CarGuid, f.[SOURCEINDEX] AS WarehouseNo, w.[NAME] AS WarehouseName,
               x.[CODE] AS ItemCode, x.[NAME] AS ItemName, x.[Unit], SUM(x.[AMOUNT]) AS Amount,
               CASE WHEN f.[LOGICALREF] IS NULL THEN shl.[shl_fiche_series] END AS MissingFiche
        FROM [dbo].[SharingLines] shl
        LEFT JOIN {PER}STFICHE f ON f.[FICHENO] COLLATE DATABASE_DEFAULT = shl.[shl_fiche_series] COLLATE DATABASE_DEFAULT
                                AND f.[TRCODE] = 8 AND f.[CANCELLED] = 0
        LEFT JOIN {DB}[L_CAPIWHOUSE] w ON w.[FIRMNR] = @Firm AND w.[NR] = f.[SOURCEINDEX]
        OUTER APPLY (SELECT i.[CODE], i.[NAME], ISNULL(u.[CODE], '''') AS [Unit], l.[AMOUNT]
                     FROM {PER}STLINE l
                     INNER JOIN {FIRM}ITEMS i ON i.[LOGICALREF] = l.[STOCKREF]
                     LEFT JOIN {FIRM}UNITSETL u ON u.[LOGICALREF] = l.[UOMREF]
                     WHERE l.[STFICHEREF] = f.[LOGICALREF] AND l.[LINETYPE] IN (0, 1) AND l.[CANCELLED] = 0) x
        WHERE shl.[shl_header_guid] = @SharingGuid AND shl.[shl_fiche_type] = 1 AND ISNULL(shl.[shl_status], 0) NOT IN (4, 5)
        GROUP BY shl.[shl_car_guid], f.[SOURCEINDEX], w.[NAME], x.[CODE], x.[NAME], x.[Unit],
                 CASE WHEN f.[LOGICALREF] IS NULL THEN shl.[shl_fiche_series] END
        ORDER BY CarGuid, WarehouseNo, ItemCode;';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int, @SharingGuid uniqueidentifier', @Firm, @SharingGuid;
END
GO
PRINT '== 12. fn_getOrderReport: each client counted once ==';
GO
CREATE OR ALTER FUNCTION [dbo].[fn_getOrderReport]
(@CarGuid UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
    -- Each client is counted once. An unfinished line wins over a finished one:
    -- on the way, at the address, waiting, moved, done, deleted.
    (SELECT CASE c.r WHEN 1 THEN N'Yolda' WHEN 2 THEN N'Ünvanda' WHEN 3 THEN N'Gözləyən'
                     WHEN 4 THEN N'Ötürülüb' WHEN 5 THEN N'Bitmiş' ELSE N'Silinmiş' END AS [name],
            COUNT(*) AS [order]
     FROM   (SELECT shl.[shl_client_code],
                    MIN(CASE shl.[shl_status] WHEN 1 THEN 1 WHEN 2 THEN 2 WHEN 0 THEN 3
                                              WHEN 5 THEN 4 WHEN 3 THEN 5 ELSE 6 END) AS r
             FROM   [dbo].[SharingLines] AS shl
                    INNER JOIN [dbo].[SharingHeaders] AS shh
                    ON shh.shh_guid = shl.shl_header_guid
             WHERE  shl.shl_car_guid = @CarGuid
                    AND CAST (shh.shh_date AS DATE) = CAST (GETDATE() AS DATE)
             GROUP BY shl.[shl_client_code]) AS c
     GROUP BY c.r)
GO
PRINT '== Car stock unit ==';
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_getCarStock]
@CarGuid UNIQUEIDENTIFIER, @Warehouse INT
AS
BEGIN
    --declare @Warehouse int =(select top 1 usr_warehouse from Users where usr_guid=@CarGuid)
    DECLARE @MikroDBName AS VARCHAR (20) = (SELECT TOP 1 set_value
                                            FROM   Settings
                                            WHERE  set_name = 'MikroDBName');
    -- Unit the car stock is shown in: line number 1..4 of the item's units (setting CarStockUnit).
    DECLARE @UnitNo int = ISNULL((SELECT TOP 1 TRY_CAST(set_value AS int) FROM dbo.Settings WHERE set_name = 'CarStockUnit'), 1);
    IF @UnitNo NOT BETWEEN 1 AND 4 SET @UnitNo = 1;
    DECLARE @N AS NVARCHAR (1) = CAST (@UnitNo AS NVARCHAR (1));
    -- Unit 1 is the main unit. For 2..4 Mikro keeps a coefficient: negative = main units in one such unit,
    -- positive = such units in one main unit. An item without that unit keeps the main unit (factor 1).
    DECLARE @Name AS NVARCHAR (40) = CASE WHEN @UnitNo = 1 THEN N'sto_birim1_ad' ELSE N'sto_birim' + @N + N'_ad' END;
    DECLARE @K AS NVARCHAR (40) = CASE WHEN @UnitNo = 1 THEN N'0' ELSE N'sto_birim' + @N + N'_katsayi' END;
    DECLARE @Query AS NVARCHAR (MAX) = N'select 
 m.sto_kod ItemCode
,m.sto_isim ItemName
,m.qaliq  Amount
,m.qaliq Stock
,m.sto_birim1_ad Unit
,cast(case when m.unit_name<>'''' and m.k<0 then -m.k when m.unit_name<>'''' and m.k>0 then 1.0/m.k else 1 end as float) UnitFactor
,case when m.unit_name<>'''' and m.k<>0 then m.unit_name else m.sto_birim1_ad end SelectedUnit
from (select 
 sto_kod 
,sto_isim
,' + @MikroDBName + '.dbo.fn_DepodakiMiktar(sto_kod,' + CAST (@Warehouse AS VARCHAR) + ',null) qaliq
,sto_birim1_ad 
,isnull(' + @Name + ','''') unit_name
,cast(' + @K + ' as float) k
from ' + @MikroDBName + '.dbo.STOKLAR stk ) m
where m.qaliq>0
order by m.sto_isim';
    EXECUTE sp_executesql @Query;
END
GO
PRINT 'Upgrade finished.';
GO
