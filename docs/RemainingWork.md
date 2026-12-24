# Remaining Work (after dbor was finished, 2026-12-19)

dbor (React BackOffice, `D:\MyProjects\ReactCore\MPlusDeliveryBackofficeReact`) is finished: phases 1-3, branding, deployed on IIS.
dbor is served by dapi from `wwwroot` (same origin as `/api`); build with `publish.cmd`, copy `publish\wwwroot` into the dapi site.
DB changes: run `docs/sql/00_full_upgrade.sql` on any server with the old version before deploying the new dapi/dbor.

## 1. Manual verification (not covered by automated/browser tests)
- Real-mouse drag and drop in the sharing edit page (compact drag preview was added, untested by hand).
- Restore a status-3 line, stale `rowVersion` (409) flow, real stock transfer submit from the UI.
- Edit user, reset password, status toggle, permission dialog save, settings save, change-password flow in the UI.
- Excel export download, gallery with real images (FTP was unreachable from the dev machine), dark mode on every page, en/ru texts.
- Calendar icon in the new `DateInput`, Sharing pages date fields.

## 2. Backend / database
- Production: run `sql/00_full_upgrade.sql` to get the new `fn_getOrderReport` (section 12, each client counted once; run on the local DB 2026-12-24).
- `sp_getCarStock` uses the ERP scalar function `fn_DepodakiMiktar` for every item (2444 items); measure and optimize if slow.
- Other legacy stored procedures/endpoints (deferred by the user): `GetUnsharedFiches` string-built SQL (injection risk), FTP password exposed to drivers, legacy `Tokens/GetToken`.
- Move the JWT key out of `appsettings` (env `JWT__Key`) and rotate it (it was printed once in a chat). The DB password stays in `appsettings` by user decision.
- Set `Cors:AllowedOrigins` on the server if cross-origin access is ever needed; set `ForwardedHeaders:Enabled=true` only if dapi sits behind a proxy.
- Dev connection string in dapi `appsettings.json` uses `Server=.`; production uses its own server (the committed file keeps the original value).

- Logo sharings: the 6-character series limit is fixed (dapi validation + section 10 of `sql/00_full_upgrade.sql`, run on the local DB 2026-12-23). Saving a sharing with Logo qaimes is still to be tested end to end.

## 3. Mobile app (dapp)
- Migrate the mobile app to the new login `api/v1/Auth/*` (refresh token flow), then retire `Tokens/GetToken`.
- App logo/icon stays as it is (user decision 2026-12-24).

## 4. Cleanup
- Test accounts in the DB: `dbor_test` (Logistics) and `dbor_admin` (Administrator); remove them or change their passwords (cleanup SQL is in the header of the local test scripts; show to the user before running).
- Test ERP document `MPP/6016` (item 427660, 1 unit, warehouse 205 -> 1) created by a transfer test; Mikro DB is a test DB.
- Remove the Flutter web backoffice from dapp as the LAST step, only after dbor is fully tested by the user.

## 5. Ideas / polish
- Make the driver/car list sticky in the sharing edit page for long lists.
- Bundle size / route-level code splitting (not done on purpose), trim leftover template CSS.
- ERP abstraction for another customer (Logo): replace the body of `sp_ErpGetWarehouses` and the Mikro-specific SQL in transfer/report procedures.

## 6. dapp mobile cleanup (2026-12-19) - see PlanFordapp.md
Done: new login (api/v1/Auth/mobile/*), ApiClient/AuthService layer, backoffice/web/windows removed, bug fixes, 50 automated tests, release APK builds.
Open: Android device test (docs/DeviceTestChecklist.md); deploy dapi (mobile endpoints) BEFORE distributing the new APK; legacy Tokens/GetToken + GetLicToken REMOVED from dapi (2026-12-19, user decision; old app versions stop working; legacy `Users/ChangePassword` still exists); test driver `drv_it_test` (in DB) must be removed; login rate limit raised to 60/min/IP; Android allows cleartext http (server is http for now).
- 2026-12-19 device test (Android, real phone, published dapi): login OK (user confirmed). The remaining checklist items (docs/DeviceTestChecklist.md) will be tested by the user later; recorded as OK for now. Still open: remove test driver `drv_it_test`, commit dapp + dapi changes.

- [x] Map screen (dbor `/map`) + DriverLocations: code done, DB script (section 6 of `sql/00_full_upgrade.sql`) must be run and tested on a real device/server.
