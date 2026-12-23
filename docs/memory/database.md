# Database (MS SQL) - findings from SELECT analysis

Server `.` (local), DB `MPlusDelivery1`, key `Unitrade1` in dapi appsettings. No FKs, no views, no triggers. Orders/stock/clients come from external Mikro ERP DB via fn_Mikro*/fn_Get* functions.

## Tables
- Users (16 rows): usr_guid PK, usr_name, usr_fullname, usr_pass varchar(70), usr_roll tinyint (0 Admin, 1 Logistics, 2 Driver, 3 Reports), usr_status bit, usr_carnumber, usr_warehouse, usr_return_warehouse, usr_regioncode, create/update user+date.
- UserPermissions (32): key/value (ups_name/ups_value); only RouteOrderFirstDate/RouteOrderLastDate.
- SharingHeaders (627): shh_guid PK, shh_code, shh_description, shh_date, audit columns.
- SharingLines (44k): no PK, no index. Columns: shl_header_guid, shl_car_guid, client code/desc/lat/long, fiche series/number/total/weight, shl_status, shl_distance, shl_completion_type, shl_fiche_type, audit columns.
- Settings (10): set_name/set_value (FTP password stored in plain text).

## Programmability
17 procs (sp_getSharingReport, sp_getUnsharedFiches, sp_SharingDelete, sp_SharingHeadersInsertUpdate, sp_SharingLinesInsert, sp_updatePointStatus, sp_UserDelete, sp_UserInsertUpdate, sp_UserStatus, sp_changeUserPassword, sp_CheckAndUpdateStatusDeliveredSharedLine, sp_getCarStock, sp_getPointFiches, ...), 4 legacy variants, fn_* functions. No login proc: login is an inline SELECT in dapi UserService.CheckUser.

## Passwords
usr_pass = unsalted SHA-1 hex (40 chars) computed on the Flutter client; DB/procs store and compare it verbatim (pass-the-hash possible). Login iterates all ConnectionStrings.

## Read-screen findings (phase 2)
- Mikro DB name is in Settings (MikroDBName, currently MikroDB_V15_09); procs build dynamic SQL with `<MikroDB>.dbo.X` (same server, cross-database).
- shl_fiche_type: 0 = return request fiche (IADE_TALEPLERI), 1 = sales/delivery fiche (Flutter shows 0 as "Q", else "N"). shl_completion_type: 0/NULL = Tamam (complete), 1 = Natamam (partial); written by LocationPointService.SaveFiche.
- Sharings/GetSharingHeaders: ~627 rows total, max 9 per date; no paging needed. GetSharingLines header mode (fn_getSharingLines) returns <=189 lines/header, no Mikro data. Report mode sp_getSharingReport: dynamic SQL, yyyyMMdd varchar(8), Part 1 duplicates every line as pseudo-driver "all claims" (00-ZZ-000), DISTINCT, collation mismatch, 6 Mikro joins; 30 days ~253 lines, 1 year ~25-30k (x2). Two legacy copies exist.
- CarStock: sp_getCarStock ignores @CarGuid, calls Mikro fn_DepodakiMiktar per STOKLAR row (full scan); GetCarWareHouses hardcodes [MPlusDelivery1].dbo.Users (multi-tenant bug).
- Flutter UI quirks to NOT copy: dead drag&drop in report, empty-list crashes in carstock, amount clamp not shown in the field.

## Problems
- 13,936 SharingLines (5 distinct car GUIDs, dated 2024-2025) have shl_car_guid not found in Users: hard-deleted drivers (sp_UserDelete does a plain DELETE).
- Status (Flutter Utils.getStatusText): 0 Pending, 1 On the way, 2 At address, 3 Delivered, 4 Deleted, 5 Transferred.
- SharingLines: no PK/indexes; Users.usr_name has no unique index.
- Param type mismatches in procs (nvarchar(50) vs column 100, varchar vs nvarchar for client code).
- shl_status values 0..5 undocumented (3 and 5 most common); confirm meanings from Flutter/utils.
- Extra nullable columns on Users and a new RefreshTokens table would not break existing procs.

## DriverLocations (map feature)
- `dbo.DriverLocations` (loc_user_guid, loc_header_guid, loc_client_code, loc_status, loc_latitude, loc_longitude, loc_date). Script: section 6 of `sql/00_full_upgrade.sql`. NOT yet executed on any DB - run it before using the map.
- Written by dapi `UpdatePointStatus` / `SaveFiche` (best effort, ignored if lat/lng missing or table absent). dapp sends `latitude`/`longitude` on status change (no background GPS).
- Read by `GET api/v1/driver-locations/latest?hours=24` and `.../track?driverGuid&date`; dbor page `/map` (leaflet + OpenStreetMap).

## Logo procedures and cleanup (2026-12-23)
- Logo reads are stored procedures `sp_Logo*` in MPlusDelivery1 (shared helper `sp_LogoPrepareSql` takes DB/firm/period from Settings). Mikro procs/functions unchanged. Script: section 9 of `sql/00_full_upgrade.sql`; run it BEFORE deploying the matching dapi.
- 15 unused routines and 4 unused user types were dropped on the local DB (backup `MPlusDelivery1_before_logo_sp_20261223.bak` in the SQL default backup folder). The procedure list in the Programmability section above is historical.
- New empty installation: `sql/full_install.sql` (schema, routines, default settings, first admin). Every later schema/procedure change must be added there as well as to `00_full_upgrade.sql`.
