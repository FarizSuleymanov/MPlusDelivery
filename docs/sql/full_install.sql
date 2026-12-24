/*
  full_install.sql - new, empty installation of the MPlusDelivery application database.
  Creates the database, tables, indexes, functions, procedures, the trigger, default settings and the first
  administrator (login "admin"; change the password after the first sign-in).
  Run in SSMS, or: sqlcmd -S <server> -I -b -f 65001 -i full_install.sql
  For an existing installation use 00_full_upgrade.sql instead: this script stops if dbo.Users already exists.
  Another database name: replace MPlusDelivery1 below and in the dapi connection string.
  Not included: the procedures that live inside a Mikro database (DeliveryMikroSP.sql).
*/
SET NOCOUNT ON;
GO
IF DB_ID(N'MPlusDelivery1') IS NULL
    CREATE DATABASE [MPlusDelivery1] COLLATE SQL_Latin1_General_CP1_CI_AS;
GO
USE [MPlusDelivery1];
GO
IF OBJECT_ID(N'dbo.Users', N'U') IS NOT NULL
BEGIN
    RAISERROR(N'dbo.Users already exists: nothing was changed. Use 00_full_upgrade.sql.', 16, 1);
    SET NOEXEC ON;
END
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
PRINT '== Tables ==';
GO
CREATE TABLE dbo.Users(
    usr_guid             uniqueidentifier NOT NULL CONSTRAINT DF_Users_guid DEFAULT NEWID() CONSTRAINT PK_Users PRIMARY KEY,
    usr_createuser       uniqueidentifier NULL,
    usr_createdate       datetime         NOT NULL,
    usr_updateuser       uniqueidentifier NULL,
    usr_updatedate       datetime         NOT NULL,
    usr_status           bit              NOT NULL,
    usr_name             nvarchar(50)     NOT NULL,
    usr_fullname         nvarchar(50)     NOT NULL,
    usr_pass             varchar(70)      NULL,
    usr_roll             tinyint          NOT NULL, -- 0 administrator, 1 logistics, 2 driver, 3 reports
    usr_carnumber        varchar(50)      NULL,
    usr_warehouse        int              NULL,
    usr_regioncode       nvarchar(50)     NULL,
    usr_return_warehouse int              NULL,
    usr_pass_hash        varbinary(64)    NULL,
    usr_pass_salt        varbinary(32)    NULL,
    usr_pass_algo        varchar(30)      NULL,
    usr_pass_updated     datetime2(0)     NULL,
    usr_lastlogin        datetime2(0)     NULL,
    usr_failedcount      int              NOT NULL CONSTRAINT DF_Users_failedcount DEFAULT 0,
    usr_lockoutend       datetime2(0)     NULL,
    usr_capacity_kg      decimal(10,2)    NULL,
    usr_max_orders       int              NULL
);
CREATE UNIQUE INDEX UX_Users_usr_name ON dbo.Users(usr_name);
GO
CREATE TABLE dbo.UserPermissions(
    ups_guid       uniqueidentifier NOT NULL CONSTRAINT DF_UserPermissions_guid DEFAULT NEWID() CONSTRAINT PK_UserPermissions PRIMARY KEY,
    ups_createdate datetime         NOT NULL CONSTRAINT DF_UserPermissions_ups_createdate DEFAULT GETDATE(),
    ups_createuser uniqueidentifier NULL,
    ups_status     bit              NOT NULL,
    ups_user_guid  uniqueidentifier NOT NULL,
    ups_name       varchar(50)      NOT NULL,
    ups_value      varchar(50)      NOT NULL
);
CREATE INDEX IX_UserPermissions_user ON dbo.UserPermissions(ups_user_guid);
CREATE UNIQUE INDEX UX_UserPermissions_user_name ON dbo.UserPermissions(ups_user_guid, ups_name);
GO
CREATE TABLE dbo.UserWorkplaces(
    uwp_user_guid uniqueidentifier NOT NULL,
    uwp_workplace int              NOT NULL, -- Logo L_CAPIDIV.NR; -1 = all workplaces
    CONSTRAINT PK_UserWorkplaces PRIMARY KEY (uwp_user_guid, uwp_workplace)
);
GO
CREATE TABLE dbo.UserTargetWarehouses(
    utw_user_guid uniqueidentifier NOT NULL,
    utw_warehouse int              NOT NULL, -- ERP warehouse a driver's car stock may be transferred to
    CONSTRAINT PK_UserTargetWarehouses PRIMARY KEY (utw_user_guid, utw_warehouse)
);
GO
CREATE TABLE dbo.Settings(
    set_guid  uniqueidentifier NOT NULL CONSTRAINT DF_Settings_set_guid DEFAULT NEWID() CONSTRAINT PK_Settings PRIMARY KEY,
    set_name  varchar(50)      NOT NULL,
    set_value nvarchar(200)    NOT NULL
);
GO
CREATE TABLE dbo.SharingHeaders(
    shh_guid        uniqueidentifier NOT NULL CONSTRAINT DF_LoadHeaders_shh_guid DEFAULT NEWID() CONSTRAINT PK_LoadHeaders PRIMARY KEY,
    shh_createuser  uniqueidentifier NOT NULL,
    shh_createdate  datetime         NOT NULL,
    shh_updateuser  uniqueidentifier NOT NULL,
    shh_updatedate  datetime         NOT NULL,
    shh_code        varchar(50)      NOT NULL,
    shh_description nvarchar(50)     NOT NULL,
    shh_date        date             NOT NULL
);
CREATE INDEX IX_SharingHeaders_date_code ON dbo.SharingHeaders(shh_date) INCLUDE (shh_code, shh_description);
CREATE UNIQUE INDEX UX_SharingHeaders_code ON dbo.SharingHeaders(shh_code);
GO
CREATE TABLE dbo.SharingLines(
    shl_guid               uniqueidentifier NOT NULL CONSTRAINT DF_LoadLines_shl_guid DEFAULT NEWID()
                                            CONSTRAINT PK_SharingLines PRIMARY KEY NONCLUSTERED,
    shl_createuser         uniqueidentifier NOT NULL,
    shl_createdate         datetime         NOT NULL,
    shl_updateuser         uniqueidentifier NOT NULL,
    shl_updatedate         datetime         NOT NULL,
    shl_header_guid        uniqueidentifier NOT NULL,
    shl_car_guid           uniqueidentifier NOT NULL,
    shl_client_code        nvarchar(25)     NOT NULL,
    shl_client_description nvarchar(50)     NOT NULL,
    shl_client_latitude    float            NOT NULL,
    shl_client_longitude   float            NOT NULL,
    shl_fiche_series       nvarchar(20)     NOT NULL, -- Logo keeps the whole qaime number here
    shl_fiche_number       int              NOT NULL,
    shl_fiche_total        float            NOT NULL,
    shl_fiche_weight       float            NOT NULL,
    shl_status             int              NULL,
    shl_distance           int              NULL,
    shl_completion_type    int              NULL,
    shl_fiche_type         int              NULL
);
CREATE INDEX IX_SharingLines_car ON dbo.SharingLines(shl_car_guid);
CREATE INDEX IX_SharingLines_client_status ON dbo.SharingLines(shl_client_code, shl_status);
CREATE INDEX IX_SharingLines_header ON dbo.SharingLines(shl_header_guid);
GO
CREATE TABLE dbo.RefreshTokens(
    rtk_guid        uniqueidentifier NOT NULL CONSTRAINT DF_RefreshTokens_guid DEFAULT NEWID() CONSTRAINT PK_RefreshTokens PRIMARY KEY,
    rtk_user_guid   uniqueidentifier NOT NULL,
    rtk_token_hash  varbinary(32)    NOT NULL,
    rtk_created     datetime2(0)     NOT NULL CONSTRAINT DF_RefreshTokens_created DEFAULT SYSUTCDATETIME(),
    rtk_expires     datetime2(0)     NOT NULL,
    rtk_revoked     datetime2(0)     NULL,
    rtk_replaced_by uniqueidentifier NULL,
    rtk_created_ip  varchar(45)      NULL
);
CREATE INDEX IX_RefreshTokens_user ON dbo.RefreshTokens(rtk_user_guid);
CREATE UNIQUE INDEX UX_RefreshTokens_hash ON dbo.RefreshTokens(rtk_token_hash);
GO
CREATE TABLE dbo.AuditLog(
    aud_id        bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_AuditLog PRIMARY KEY,
    aud_date      datetime2(0)     NOT NULL CONSTRAINT DF_AuditLog_date DEFAULT SYSUTCDATETIME(),
    aud_user_guid uniqueidentifier NULL,
    aud_action    varchar(50)      NOT NULL,
    aud_entity    varchar(50)      NOT NULL,
    aud_entity_id varchar(64)      NULL,
    aud_details   nvarchar(max)    NULL,
    aud_ip        varchar(45)      NULL
);
CREATE INDEX IX_AuditLog_date ON dbo.AuditLog(aud_date DESC);
CREATE INDEX IX_AuditLog_entity ON dbo.AuditLog(aud_entity, aud_entity_id);
GO
CREATE TABLE dbo.IdempotencyKeys(
    idk_key       varchar(64)      NOT NULL,
    idk_endpoint  varchar(100)     NOT NULL,
    idk_user_guid uniqueidentifier NULL,
    idk_created   datetime2(0)     NOT NULL CONSTRAINT DF_Idk_created DEFAULT SYSUTCDATETIME(),
    idk_response  nvarchar(max)    NULL,
    CONSTRAINT PK_IdempotencyKeys PRIMARY KEY (idk_key, idk_endpoint)
);
GO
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
CREATE INDEX IX_DriverLocations_user_date ON dbo.DriverLocations(loc_user_guid, loc_date);
CREATE INDEX IX_DriverLocations_date ON dbo.DriverLocations(loc_date) INCLUDE (loc_user_guid);
GO
PRINT '== Functions, procedures, trigger ==';
GO
CREATE FUNCTION [dbo].[fn_CheckPermissionForRouteOrder]
(@UserGuid UNIQUEIDENTIFIER)
RETURNS BIT
AS
BEGIN
    DECLARE @result AS INT = 0;
    SELECT @result = CASE WHEN GETDATE() BETWEEN x.RouteOrderFirstDate AND x.RouteOrderLastDate THEN 1 ELSE 0 END
    FROM   (SELECT CAST (rof.ups_value AS DATETIME) AS RouteOrderFirstDate,
                   CAST (rol.ups_value AS DATETIME) AS RouteOrderLastDate
            FROM   UserPermissions AS rof
                   LEFT OUTER JOIN
                   UserPermissions AS rol
                   ON rof.ups_user_guid = rol.ups_user_guid
                      AND rol.ups_name = 'RouteOrderLastDate'
            WHERE  rof.ups_user_guid = @UserGuid
                   AND rof.ups_name = 'RouteOrderFirstDate') AS x;
    RETURN @result;
END
GO

CREATE FUNCTION [dbo].[fn_SharingGetNewCode]
( )
RETURNS NVARCHAR (20)
AS
BEGIN
    DECLARE @lastFirstPart AS NVARCHAR (20);
    DECLARE @rslt AS NVARCHAR (20);
    SET @lastFirstPart = (SELECT   TOP 1 CASE WHEN PATINDEX('%[a-zA-Z._-]%', shh_code) > 0 THEN LEFT(shh_code, len(shh_code) - PATINDEX('%[a-zA-Z._-]%', REVERSE(shh_code)) + 1) ELSE '' END
                          FROM     dbo.SharingHeaders
                          ORDER BY shh_createdate DESC);
    IF @lastFirstPart IS NULL
        BEGIN
            SET @rslt = '0000001';
        END
    ELSE
        BEGIN
            SELECT   TOP 1 --RIGTH('000000000000000000000'+cast(x.secondpartnumber+1 as varchar) ,x.secondpartlenght) f
                           @rslt = (x.firspart + RIGHT('000000000000000000000' + CAST (x.secondpartnumber + 1 AS VARCHAR), CASE WHEN len(x.secondpartnumber + 1) > x.secondpartlenght THEN x.secondpartlenght + 1 ELSE x.secondpartlenght END))
            FROM     (SELECT CASE WHEN PATINDEX('%[a-zA-Z._-]%', shh_code) > 0 THEN LEFT(shh_code, len(shh_code) - PATINDEX('%[a-zA-Z._-]%', REVERSE(shh_code)) + 1) ELSE '' END AS firspart,
                             CAST (CASE WHEN PATINDEX('%[a-zA-Z._-]%', shh_code) > 0 THEN RIGHT(shh_code, PATINDEX('%[a-zA-Z._-]%', REVERSE(shh_code)) - 1) ELSE shh_code END AS INT) AS secondpartnumber,
                             LEN(CASE WHEN PATINDEX('%[a-zA-Z._-]%', shh_code) > 0 THEN RIGHT(shh_code, PATINDEX('%[a-zA-Z._-]%', REVERSE(shh_code)) - 1) ELSE shh_code END) AS secondpartlenght
                      FROM   dbo.SharingHeaders) AS x
            WHERE    x.firspart = @lastFirstPart
            ORDER BY x.secondpartnumber DESC;
        END
    RETURN @rslt;
END
GO

CREATE FUNCTION [dbo].[fn_getActivePoints]
(@CarGuid UNIQUEIDENTIFIER)
RETURNS TABLE 
AS
RETURN 
    (SELECT   DISTINCT s.SharingHeaderGuid,
                       s.ClientCode,
                       s.ClientName,
                       s.ClientLatitude,
                       s.ClientLongitude,
                       s.Distance,
                       s.[Status],
                       MAX(CASE WHEN shlp.shl_guid IS NULL THEN 0 ELSE 1 END) AS HasPassedFiche
     FROM     (SELECT DISTINCT shl.[shl_header_guid] AS SharingHeaderGuid,
                               shl.[shl_client_code] AS ClientCode,
                               shl.[shl_client_description] AS ClientName,
                               shl.[shl_client_latitude] AS ClientLatitude,
                               shl.[shl_client_longitude] AS ClientLongitude,
                               shl.[shl_distance] AS Distance,
                               shl.[shl_status] AS [Status],
                               shl.[shl_fiche_series],
                               shl.shl_fiche_number
               FROM   [dbo].[SharingLines] AS shl
                      INNER JOIN
                      [dbo].[SharingHeaders] AS shh
                      ON shh.shh_guid = shl.shl_header_guid
               WHERE  shl.shl_car_guid = @CarGuid
                      AND shl.shl_status IN (0, 1, 2)
                      AND CAST (shh.shh_date AS DATE) = CAST (GETDATE() AS DATE)) AS s
              LEFT OUTER JOIN
              [dbo].[SharingLines] AS shlp
              ON shlp.shl_client_code = s.ClientCode
                 AND shlp.shl_fiche_series = s.shl_fiche_series
                 AND shlp.shl_fiche_number = s.shl_fiche_number
                 AND shlp.shl_status = 5
     GROUP BY s.SharingHeaderGuid, s.ClientCode, s.ClientName, s.ClientLatitude, s.ClientLongitude, s.Distance, s.[Status])
GO

CREATE FUNCTION [dbo].[fn_getOrderReport]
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

CREATE FUNCTION [dbo].[fn_getPassivePoints]
(@CarGuid UNIQUEIDENTIFIER)
RETURNS TABLE 
AS
RETURN 
    (SELECT DISTINCT [shl_header_guid] AS SharingHeaderGuid,
                     [shl_client_code] AS ClientCode,
                     [shl_client_description] AS ClientName,
                     0 AS ClientLatitude,
                     0 AS ClientLongitude,
                     [shl_distance] AS Distance,
                     2 AS [Status]
     FROM   [dbo].[SharingLines] AS shl
            INNER JOIN
            [dbo].[SharingHeaders] AS shh
            ON shh.shh_guid = shl.shl_header_guid
     WHERE  shl_car_guid = @CarGuid
            AND shl_status = 3
            AND CAST (shh.shh_date AS DATE) = CAST (GETDATE() AS DATE))
GO

CREATE FUNCTION [dbo].[fn_MikroGetParameters]
(@DriverGuid UNIQUEIDENTIFIER)
RETURNS TABLE 
AS
RETURN 
    (SELECT (SELECT TOP 1 set_value
             FROM   Settings
             WHERE  set_name = 'MikroDBName') AS [MikroDBName],
            (SELECT TOP 1 set_value
             FROM   Settings
             WHERE  set_name = 'MikroSeries') AS [MikroSeries],
            (SELECT TOP 1 set_value
             FROM   Settings
             WHERE  set_name = 'MainClientInInvoice') AS [MainClientInInvoice],
            (SELECT TOP 1 usr_warehouse
             FROM   Users
             WHERE  usr_guid = @DriverGuid) AS [DriverWarehouse],
            (SELECT TOP 1 usr_return_warehouse
             FROM   Users
             WHERE  usr_guid = @DriverGuid) AS [DriverReturnWarehouse])
GO

CREATE PROCEDURE [dbo].[sp_CheckAndUpdateStatusDeliveredSharedLine]
@SharingLineGuid UNIQUEIDENTIFIER
AS
BEGIN
    DECLARE @FicheSeries AS NVARCHAR (6), @FicheNumber AS INT, @MikroDBName AS VARCHAR (15), @MikroQuery AS NVARCHAR (MAX);
    SELECT TOP 1 @MikroDBName = [set_value]
    FROM   [Settings]
    WHERE  set_name = 'MikroDBName';
    SELECT @FicheSeries = shl_fiche_series,
           @FicheNumber = shl_fiche_number
    FROM   SharingLines
    WHERE  shl_guid = @SharingLineGuid;
    SET @MikroQuery = N' 
if exists (select top 1 cha_RECno
from ' + @MikroDBName + '.dbo.CARI_HESAP_HAREKETLERI cha
inner join ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sth on sth.sth_fat_recid_recno=cha_RECno
and sth_evraktip in (1,4)
and sth.sth_evrakno_seri=N''' + @FicheSeries + '''
and sth_evrakno_sira= ' + CAST (@FicheNumber AS VARCHAR) + '
where cha_tip=0 
and cha_evrak_tip=63)
set @resultForFicheIsExistsInMikro=1
else 
set @resultForFicheIsExistsInMikro=0';
    DECLARE @resultForFicheIsExistsInMikro AS INT;
    EXECUTE sp_executesql @MikroQuery, N'@resultForFicheIsExistsInMikro int output', @resultForFicheIsExistsInMikro OUTPUT;
    IF @resultForFicheIsExistsInMikro = 0
        BEGIN
            UPDATE SharingLines
            SET    shl_status = 0
            WHERE  shl_guid = @SharingLineGuid;
            RETURN 1;
        END
    ELSE
        RETURN 0;
END
GO

-- 5) ERP abstraction: warehouse list. Body is ERP specific (current ERP: Mikro).
--    For another ERP (e.g. Logo) replace ONLY the SELECT inside this procedure; the API contract stays
--    (columns: wh_no int, wh_name nvarchar(100)).
CREATE   PROCEDURE dbo.sp_ErpGetWarehouses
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

CREATE PROCEDURE [dbo].[sp_getCarStock]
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

CREATE PROCEDURE [dbo].[sp_getPointFiches]
@CarGuid UNIQUEIDENTIFIER, @ClientCode NVARCHAR (25)
AS
BEGIN
    DECLARE @MikroDBName AS VARCHAR (20) = (SELECT TOP 1 set_value
                                            FROM   Settings
                                            WHERE  set_name = 'MikroDBName');
    DECLARE @Query AS NVARCHAR (MAX);
    SET @Query = N'  WITH FicheLines AS (
 SELECT 
  0 FicheType
 ,itlp_evrak_seri FicheSeries
 ,itlp_evrak_sira FicheNumber
 ,itlp_satir_no [LineNo]
 ,itlp_stok_kodu ItemCode
 ,itlp_miktari-itlp_teslim_miktari Amount
 ,itlp_tutar LineTotal
 ,itlp_RECno OrderRecNo
 from ' + @MikroDBName + '.dbo.IADE_TALEPLERI
where itlp_miktari>itlp_teslim_miktari
UNION ALL
SELECT
  1 FicheType
 ,sth_evrakno_seri FicheSeries
 ,sth_evrakno_sira FicheNumber
 ,sth_satirno [LineNo]
 ,sth_stok_kod ItemCode
 ,sth_miktar Amount
 ,round(sth_tutar-sth_iskonto1-sth_iskonto2-sth_iskonto3-sth_iskonto4-sth_iskonto5-sth_iskonto6+sth_vergi,2) LineTotal
 ,0 OrderRecNo
 FROM  ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sth 
	WHERE sth_evraktip =1 and sth_normal_iade=0
 ) 

 SELECT distinct
       shl.shl_fiche_type [FicheType]
      ,shl.[shl_guid] [SharingLineGuid]
      ,shl.shl_fiche_series [Series]
	  ,shl.shl_fiche_number [Number]
	  ,shl.shl_fiche_total [Total]	
	  ,case
           when shlp.shl_guid is null then
               0
           else
               1
       end HasPassedFiche
	  ,fl.[LineNo] 
	  ,fl.ItemCode
	  ,sto_isim ItemName
	  ,fl.Amount
	  ,fl.Amount DeliveredAmount
	  ,sto_birim1_ad Unit
	  ,fl.LineTotal
	  ,fl.OrderRecNo
	  FROM [dbo].[SharingLines] shl
  inner join [dbo].[SharingHeaders] shh on shh.shh_guid=shl.shl_header_guid
  inner join   FicheLines fl 
	 on  shl.shl_fiche_series COLLATE Turkish_CI_AS = fl.FicheSeries COLLATE Turkish_CI_AS
	 and shl.shl_fiche_number = fl.FicheNumber  and shl.shl_fiche_type=fl.FicheType
  inner join ' + @MikroDBName + '.dbo.STOKLAR sto on sto.sto_kod =fl.ItemCode
  left join [dbo].[SharingLines] shlp
            on shlp.shl_fiche_series = shl.shl_fiche_series
			and shlp.shl_fiche_number = shl.shl_fiche_number
            and shlp.shl_status = 5
  where shl.shl_car_guid=''' + CAST (@CarGuid AS VARCHAR (36)) + ''' 
     and  shl.shl_status in (0,1,2)
     and cast(shh.shh_date as date) =cast(GETDATE() as date) 
     and shl.shl_client_code=''' + @ClientCode + '''
  Order by [Series],[Number],[LineNo]';
    EXECUTE sp_executesql @Query;
END
GO

CREATE PROCEDURE [dbo].[sp_getSharingReport]
@date1 VARCHAR (8), @date2 VARCHAR (8), @code VARCHAR (25)
AS
BEGIN
    DECLARE @fltrDates AS NVARCHAR (100) = ' and shh.shh_date between ''' + @date1 + ''' and ''' + @date2 + '''', @fltrCode AS NVARCHAR (100) = ' and shh.shh_code=''' + @code + '''', @filter AS NVARCHAR (100), @query AS NVARCHAR (MAX);
    DECLARE @MikroDBName AS VARCHAR (20) = (SELECT TOP 1 set_value
                                            FROM   Settings
                                            WHERE  set_name = 'MikroDBName');
    IF @code <> ''
        SET @filter = @fltrCode;
    ELSE
        SET @filter = @fltrDates;
    SET @query = N' select distinct
     ''00000000-0000-0000-0000-000000000000'' CarGuid
	,N''Bütün qaimələr'' CarDriver
	,''00-ZZ-000'' CarNumber
	,shl.shl_guid SharingLineGuid
	,shl.shl_client_code ClientCode
	,shl.shl_client_description ClientDescription
	,shl.shl_client_latitude ClientLatitude
	,shl.shl_client_longitude ClientLongitude
	,shl.shl_fiche_series FicheSeries
	,shl.shl_fiche_number FicheNumber
	,shl.shl_fiche_total FicheTotal
	,shl.shl_fiche_weight FicheWeight
	,shl.shl_distance Distance
	,shl.shl_status [Status]
	,case when isnull(shl.shl_completion_type,0)=0 then ''Tamam'' else ''Natamam'' end [ComplationType]
	,shh.shh_code SharingCode
	,convert(varchar,shh.shh_date,104) SharingDate
	,isnull(convert(varchar,sip.sip_tarih,104),'''') MikroOrderDate
	,isnull(convert(varchar,sth.sth_tarih,104),'''') MikroFicheDate
	,isnull(convert(varchar,cha.cha_tarihi,104),'''') MikroInvoiceDate
	,shl.[shl_fiche_type] FicheType
    from SharingLines shl 
	inner join SharingHeaders shh 
	on shh.shh_guid=shl.shl_header_guid
	left join ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sth 
	on sth_evraktip =1 and sth_normal_iade=0 
	and sth.sth_evrakno_seri  Collate Azeri_Latin_100_CS_AI =shl.shl_fiche_series 
	and sth.sth_evrakno_sira=shl.shl_fiche_number
	left join ' + @MikroDBName + '.dbo.SIPARISLER sip 
	on sth.sth_sip_recid_recno=sip.sip_RECno
	left join ' + @MikroDBName + '.dbo.CARI_HESAP_HAREKETLERI cha
	on cha.cha_RECno=sth.sth_fat_recid_recno
	where 1=1 ' + @filter + '

  union all

 select distinct
     car.usr_guid CarGuid
	,car.usr_fullname CarDriver
	,car.usr_carnumber CarNumber
	,shl.shl_guid SharingLineGuid
	,shl.shl_client_code ClientCode
	,shl.shl_client_description ClientDescription
	,shl.shl_client_latitude ClientLatitude
	,shl.shl_client_longitude ClientLongitude
	,shl.shl_fiche_series FicheSeries
	,shl.shl_fiche_number FicheNumber
	,shl.shl_fiche_total FicheTotal
	,shl.shl_fiche_weight FicheWeight
	,shl.shl_distance Distance
	,shl.shl_status [Status]
	,case when isnull(shl.shl_completion_type,0)=0 then ''Tamam'' else ''Natamam'' end [ComplationType]
	,shh.shh_code SharingCode
	,convert(varchar,shh.shh_date,104) SharingDate
	,isnull(convert(varchar,case when shl_fiche_type=0 then itlp.itlp_tarihi else  sip.sip_tarih end ,104),'''') MikroOrderDate
	,isnull(convert(varchar,case when shl_fiche_type=0 then sthi.sth_tarih else  sth.sth_tarih end ,104),'''') MikroFicheDate
	,isnull(convert(varchar,case when shl_fiche_type=0 then  chai.cha_tarihi else cha.cha_tarihi end ,104),'''') MikroInvoiceDate
		,shl.[shl_fiche_type] FicheType
  from Users car
  left join SharingLines shl 
    on shl.shl_car_guid=car.usr_guid
  inner join SharingHeaders shh 
	on shh.shh_guid=shl.shl_header_guid
	' + @filter + '
	left join ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sth 
	on sth_evraktip =1 and sth_normal_iade=0 
	and sth.sth_evrakno_seri  Collate Azeri_Latin_100_CS_AI =shl.shl_fiche_series 
	and sth.sth_evrakno_sira=shl.shl_fiche_number
	left join ' + @MikroDBName + '.dbo.SIPARISLER sip 
	on sth.sth_sip_recid_recno=sip.sip_RECno
	left join ' + @MikroDBName + '.dbo.CARI_HESAP_HAREKETLERI cha
	on cha.cha_RECno=sth.sth_fat_recid_recno	

	left join ' + @MikroDBName + '.dbo.IADE_TALEPLERI itlp 
	on  itlp.itlp_evrak_seri  Collate Azeri_Latin_100_CS_AI =shl.shl_fiche_series 
	and itlp.itlp_evrak_sira=shl.shl_fiche_number
	left join  ' + @MikroDBName + '.dbo.STOK_HAREKETLERI_EK sthk
	on sthk.sth_iadeTlp_recid_recno=itlp.itlp_RECno
		left join  ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sthi
	on sthi.sth_RECno=sthk.sthek_related_RECno
	left join ' + @MikroDBName + '.dbo.CARI_HESAP_HAREKETLERI chai
	on chai.cha_RECno=sthi.sth_fat_recid_recno

  where car.usr_roll=2 
  and car.usr_status=1';
    SET @query = @query + N' OPTION (HASH JOIN)';
    EXECUTE sp_executesql @query;
END
GO

CREATE PROCEDURE [dbo].[sp_getUnsharedFiches]
@DateFirst VARCHAR (8), @DateLast VARCHAR (8)
AS
BEGIN
    DECLARE @MikroDBName AS VARCHAR (20) = (SELECT TOP 1 set_value
                                            FROM   Settings
                                            WHERE  set_name = 'MikroDBName');
    DECLARE @Query AS NVARCHAR (MAX);
    SET @Query = N'With FicheLines AS (

select 
0 [Type]
,itlp_stok_kodu ItemCode
,itlp_musteri_kodu ClientCode
,itlp_evrak_seri FicheSeries
,itlp_evrak_sira FicheNumber
,itlp_tutar LineTotal
from ' + @MikroDBName + '.dbo.IADE_TALEPLERI
where itlp_miktari>itlp_teslim_miktari
and itlp_tarihi between ''' + @DateFirst + ''' and ''' + @DateLast + '''
UNION ALL
select
1 [Type]
,sth_stok_kod ItemCode 
,sth_cari_kodu ClientCode
,sth_evrakno_seri FicheSeries
,sth_evrakno_sira FicheNumber
,sth_tutar-sth_iskonto1-sth_iskonto2-sth_iskonto3-sth_iskonto4-sth_iskonto5-sth_iskonto6+sth_vergi LineTotal
from ' + @MikroDBName + '.dbo.STOK_HAREKETLERI sth
where sth_evraktip =1 and sth_normal_iade=0  and sth_fat_recid_recno=0
and sth_tarih between ''' + @DateFirst + ''' and ''' + @DateLast + '''
)

select
fl.Type AS FicheType
,fl.ClientCode ClientCode
,cari_unvan1 ClientDescription
,isnull(adr_gps_boylam,0) ClientLatitude
,isnull(adr_gps_enlem,0) ClientLongitude
,fl.FicheSeries FicheSeries
,fl.FicheNumber FicheNumber
,round(sum(fl.LineTotal),2) FicheTotal
,round(sum(sto_birim1_agirlik),2) FicheWeight
,0 [Distance]
,0 [Status]
,'''' ComplationType
,'''' SharingCode
,'''' SharingDate
,'''' MikroOrderDate
,'''' MikroFicheDate
,'''' MikroInvoiceDate
,isnull(usr.usr_guid,''00000000-0000-0000-0000-000000000000'') CarGuid
from FicheLines fl
left join ' + @MikroDBName + '.dbo.STOKLAR sto on sto.sto_kod=fl.ItemCode
left join ' + @MikroDBName + '.dbo.CARI_HESAPLAR cari on cari.cari_kod=fl.ClientCode
left join ' + @MikroDBName + '.dbo.CARI_HESAP_ADRESLERI adr on adr.adr_cari_kod=cari.cari_kod
left join Users usr on usr.usr_regioncode COLLATE Turkish_CI_AS = cari.cari_vergidairekodu COLLATE Turkish_CI_AS and cari_vergidairekodu<>'''' and usr.usr_roll=2
left join SharingLines shl on shl.shl_fiche_series COLLATE Turkish_CI_AS =fl.FicheSeries COLLATE Turkish_CI_AS  and shl.shl_fiche_number=fl.FicheNumber and shl.shl_fiche_type=fl.Type and shl.shl_status<>5
left join SharingHeaders shh on shh.shh_guid=shl.shl_header_guid and shh.shh_date between ''' + @DateFirst + ''' and ''' + @DateLast + '''
where shl.shl_guid is null
group by
 fl.Type
,fl.FicheSeries
,fl.FicheNumber
,fl.ClientCode
,cari_unvan1 
,adr_gps_enlem
,adr_gps_boylam
,usr.usr_guid
order by 
 usr_guid
,fl.FicheSeries
,fl.FicheNumber';
    EXECUTE sp_executesql @Query;
END
GO

-- 1 when the qaime already has an invoice.
CREATE   PROCEDURE dbo.sp_LogoPrepareSql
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


CREATE   PROCEDURE dbo.sp_LogoCheckInvoice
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

-- Stock of one warehouse: SUM(ONHAND) of the Logo view LV_fff_pp_GNTOTST per item (only > 0), in the item's main unit.
-- UnitFactor = main units in one unit of the CarStockUnit line (ITMUNITA CONVFACT2/CONVFACT1), SelectedUnit = its name.
-- An item without that unit keeps the main unit (factor 1). Qty stays in the main unit.
-- The Logo database needs that view and the indexed views LV_fff_pp_STINVTOT_V1..V5 under it.
CREATE   PROCEDURE dbo.sp_LogoGetCarStock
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

CREATE   PROCEDURE dbo.sp_LogoGetFiche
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

CREATE   PROCEDURE dbo.sp_LogoGetFicheLines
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
CREATE   PROCEDURE dbo.sp_LogoGetItemUnits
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

-- Highest numeric suffix (8 digits) among documents with exactly this prefix. @Kind: I = invoice, T/R = stock fiche.
-- Loading sheet of a sharing (goods per car and warehouse).
CREATE   PROCEDURE dbo.sp_LogoGetLoadingSheet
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

CREATE   PROCEDURE dbo.sp_LogoGetNextDocumentNumber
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

-- Mobile: today's qaime lines of one client of a driver, same shape as sp_getPointFiches.
CREATE   PROCEDURE dbo.sp_LogoGetPointFiches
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

-- Same result shape as sp_getSharingReport. @Code filters by sharing code, otherwise by sharing date.
CREATE   PROCEDURE dbo.sp_LogoGetSharingReport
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

-- Qaimes (dispatch TRCODE 8 / return dispatch TRCODE 3) not invoiced and not yet in a sharing.
CREATE   PROCEDURE dbo.sp_LogoGetUnsharedFiches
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

CREATE   PROCEDURE dbo.sp_LogoGetWarehouseDivision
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

-- @Workplaces: comma separated division numbers, NULL = all.
CREATE   PROCEDURE dbo.sp_LogoGetWarehouses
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

CREATE   PROCEDURE dbo.sp_LogoGetWorkplaces
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Firm int, @Sql nvarchar(max) = N'
        SELECT [NR], [NAME] FROM {DB}[L_CAPIDIV] WHERE [FIRMNR] = @Firm ORDER BY [NR];';
    EXEC dbo.sp_LogoPrepareSql @Sql OUTPUT, @Firm OUTPUT;
    EXEC sys.sp_executesql @Sql, N'@Firm int', @Firm;
END
GO

CREATE PROCEDURE [dbo].[sp_updatePointStatus]
@SharingHeaderGuid UNIQUEIDENTIFIER, @ClientCode VARCHAR (25), @Status INT
AS
BEGIN
    UPDATE SharingLines
    SET    shl_status = @Status
    WHERE  shl_header_guid = @SharingHeaderGuid
           AND shl_client_code = @ClientCode
           AND shl_status IN (0, 1, 2);
    UPDATE SharingLines
    SET    shl_status = 0
    WHERE  shl_header_guid = @SharingHeaderGuid
           AND shl_client_code <> @ClientCode
           AND shl_status = 2;
END
GO

-- 5) Keep legacy and new hashes consistent: when the legacy usr_pass changes
--    (old procs / mobile login flow), drop the new hash so the next login re-hashes it.
--    API updates of the new hash columns do not touch usr_pass, so they do not fire this.
CREATE   TRIGGER dbo.trg_Users_LegacyPassChanged ON dbo.Users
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
PRINT '== Default settings ==';
GO
INSERT INTO dbo.Settings(set_name, set_value) VALUES
    ('AddImages', N'0'),
    ('AiAutoDistribute', N'0'),
    ('CarStockUnit', N'1'),
    ('ErpType', N'Mikro'),
    ('FTPPassword', N''),
    ('FTPPort', N'21'),
    ('FTPServer', N''),
    ('FTPUser', N''),
    ('GPSAccuracy', N'60'),
    ('GPSControl', N'0'),
    ('LogoApiKey', N''),
    ('LogoApiUrl', N''),
    ('LogoDBName', N''),
    ('LogoFirmNo', N''),
    ('LogoPeriodNo', N''),
    ('LogoSeries', N''),
    ('MainClientInInvoice', N'0'),
    ('MikroDBName', N''),
    ('MikroSeries', N'');
GO
PRINT '== Administrator ==';
GO
DECLARE @Admin uniqueidentifier = NEWID();
INSERT INTO dbo.Users(usr_guid, usr_createdate, usr_updatedate, usr_status, usr_name, usr_fullname, usr_roll,
                      usr_createuser, usr_updateuser, usr_carnumber, usr_regioncode, usr_warehouse, usr_return_warehouse,
                      usr_pass_hash, usr_pass_salt, usr_pass_algo, usr_pass_updated)
VALUES (@Admin, GETDATE(), GETDATE(), 1, N'admin', N'Administrator', 0,
        @Admin, @Admin, '', N'', 0, 0,
        0x948388DE14C7629E173EE8110FABB2CAFD66039FAA5836587D320B7DFC81A19D,
        0x5821E7422DA7EFD613D61D8BE85D311207794A9B43A2AABBEEE0834E9C6738CE,
        'PBKDF2-SHA256-100000', SYSUTCDATETIME());
GO
PRINT 'Installation finished.';
GO
SET NOEXEC OFF;
GO
