# Write endpoints: findings (phase 3 analysis, 2026-12-19)

All legacy writes run inside DatabaseService.QueryInTransaction (atomic). Errors return ex.Message (leaks). No server validation beyond binding.

## Sharing
- InsertUpdateSharing: ALWAYS deletes all lines of the header and re-inserts them with new shl_guid; status = client-supplied; shl_completion_type becomes NULL. Editing destroys delivery state. Duplicate code returns 1. No checks for date, car being an active driver, fiche already in another sharing, missing header on update. UserGuid is taken from body (spoofable).
- DeleteSharingHeader: hard delete of header + lines, no status guard, always returns 0.
- GetNewCode: fn_SharingGetNewCode (max number + 1 on last prefix), not reserved, race possible, no unique index on shh_code.
- GetUnsharedFiches: dynamic SQL with dates concatenated (injection vector); excludes fiches in SharingLines with status<>5; server pre-assigns carGuid by region code.
- CheckAndUpdateStatusDeliveredSharedLine: sets status 0 only if no Mikro invoice exists; @MikroDBName is varchar(15).
- Flutter edit flow: fake bucket car (null guid) for unassigned fiches; drag selected status-0 fiches between cars; "fetch" wipes all assignments (bug); only code is validated.

## Car stock transfer
- SaveTransfer writes only to Mikro STOK_HAREKETLERI (sp_MPlusDeliveryInsertTransfer per line, tip=2 evraktip=2, series = Settings MikroSeries "MPP"), document number = MAX+1 without lock, not idempotent (double click = two documents), no validation (in==out, amounts, item codes).

## Users
- sp_UserInsertUpdate: unique name (also unique index), stores usr_pass verbatim (client SHA-1); empty password on edit = keep. Role/last-admin/self guards absent. DeleteUser = hard delete, no FKs (orphans in UserPermissions, SharingLines.shl_car_guid, RefreshTokens). ChangeUserStatus allowed for roles 0,1 (logistics can deactivate admin). ChangePassword takes UserGuid from body. Only 1 active admin exists.
- Flutter: edit blocked for passive users; roll 2 requires car number + both warehouses; region code optional.

## Permissions / Settings
- Permissions: only RouteOrderFirstDate/LastDate, value "yyyyMMdd HH:mm"; SetPermissions deletes all of user's rows then inserts; no validation.
- Settings: keys MikroSeries, MikroDBName, FTPPort, FTPUser, FTPassword (sic), FTPServer, AddImages, MainClientInInvoice, GPSAccuracy, GPSControl. GetParameters is roles 0,2 (drivers can read FTP password). SetParameters accepts any key. MikroDBName/MikroSeries interpolated into SQL.

## Driver target warehouses
- `UserTargetWarehouses(utw_user_guid, utw_warehouse)`: required for drivers (`targetWarehouses` in `/v1/users`). `GET /v1/car-stock/target-warehouses?carGuid=` lists them; the transfer POST rejects any other `warehouseIn`.
- Run `00_full_upgrade.sql` before deploying this dapi version; drivers without targets cannot transfer until edited.
