# Decisions and Open Questions

## Decisions
- Web side will be rewritten in React (dbor); dapp keeps mobile only.
- dbor UI style: TailAdmin (React + Tailwind).
- Phase 1 scope of dbor: existing backoffice screens only (Sharing, CarStock, Report, Users, Permissions, Settings).
- Single company (no multi-firm login) in dbor.
- Roles: Admin and Logistics are enough; no finer permission matrix now.
- Backoffice writes (insert/update/delete) to the database through dapi.
- No live driver map for now (user will request later if needed).
- i18n: 3 languages from the start: Azerbaijani (az), English (en), Russian (ru).
- Secure login: replace the legacy obfuscated login for dbor with standard HTTPS login (salted hash check server-side, short-lived access token + refresh token). Legacy GetToken stays for mobile.
- Hosting: dbor is deployed on the same IIS as dapi.
- Flutter web part is removed from dapp only after dbor is fully tested (last phase of the plan).

- Mobile app will move to the new login soon; refresh token in httpOnly cookie for dbor.
- Plan written in docs/PlanFordbor.md (draft); dapi/DB changes follow the approved plan.

- 2026-12-19: docs/sql/01_auth_and_indexes.sql applied to MPlusDelivery1 (user OK). dapi api/v1/Auth (login/refresh/logout) implemented, builds clean; not yet tested end-to-end.

- 2026-12-19: test user dbor_test (role 1) created via docs/sql/02_test_user.sql; api/v1/Auth verified end to end locally (login, SHA-1->PBKDF2 rehash, refresh rotation, logout). Test user still in DB: remove with cleanup statement in that file after testing.

- 2026-12-19: dbor skeleton built from TailAdmin free 2.5.1 (path D:\MyProjects\ReactCore\MPlusDeliveryBackofficeReact): az/en/ru i18n, routes + role menu, auth context, API client with in-memory token and cookie refresh, Vite proxy /api -> localhost:5059. Build passes; login, session restore on reload, role menu (logistics sees 3 items, /users redirects), az/en/ru switch and logout verified live in the browser with dbor_test. Screens are placeholders (phases 2-3).

- 2026-12-19: Phase 2 done: dapi api/v1 read endpoints (sharings, drivers, reports/sharing-lines + export xlsx, car-stock, fiche-images) and dbor screens Sharing list, Report, Car stock. Verified live in browser (sharing list, report 253 rows with correct summary, car stock). Not verified: fiche image gallery with real images (FTP unreachable from dev machine, error state works), Excel export click in the browser (xlsx verified via API), Admin role, en language. Known: report for a 30-day range with ~4400 rows takes ~39 s (sp_getSharingReport Mikro joins) -> procedure rewrite deferred (see PlanFordbor 6a). Report filter row overflows horizontally on ~1280px width (UI polish todo).

- 2026-12-19: Phase 3 decisions recorded in PlanFordbor.md 6b. Applied to DB: 04_phase3_support.sql (UX_SharingHeaders_code, UX_UserPermissions_user_name, AuditLog, IdempotencyKeys, sp_ErpGetWarehouses) and 05_test_admin.sql (test admin dbor_admin, credentials in file header). sp_ErpGetWarehouses not yet executed/tested.

- 2026-12-19: dapi v1 write endpoints implemented (account/change-password, users CRUD+status+reset-password, permissions route-order, settings, erp/warehouses, car-stock/transfers, sharings create/update/delete/restore). Build OK. Live-verified (read + validation/negative cases only, no data written): erp/warehouses (sp_ErpGetWarehouses works), settings (FTP password hidden), RBAC 403, self-deactivate/delete 409, validation 400s, unshared-fiches range checks. NOT yet live-tested (need data writes): user CRUD happy path, password change/reset + legacy login, permissions write, settings write, transfer (writes to Mikro ERP!), sharing create/PUT/DELETE/restore.

- 2026-12-19: dapi v1 write endpoints LIVE-TESTED against the dev DB and ERP test DB (user confirmed ERP DB is a test DB, full testing allowed): users CRUD/guards, password change/reset (new hash + legacy SHA-1 kept), permissions, settings, transfer incl. idempotent replay (created ERP doc MPP/6016, item 427660, 1 unit, wh 205 -> 1; remains in test ERP), sharing create/move/lock/restore/delete. All passed (30/30, 12/12*, 16/16; *stock-decrease assertion was a test logic issue: item with stock 1 disappears at 0). Rate limit of Auth/login (10/min/IP) affects test scripts. Test accounts dbor_test (role 1) and dbor_admin (role 0) remain in DB. Next: dbor screens for phase 3 (order: Change password, Users, Permissions, Settings, Stock transfer, Sharing edit).

- 2026-12-19: dbor phase 3 batch 1 done (Change password dialog, Users, Permissions, Settings). Live-checked as dbor_admin in browser: users list, add-user dialog with translated client validation, create + delete (confirm dialog) through the UI, permissions list, settings form (FTP password hidden). Layout fix: SidebarInset got min-w-0 + overflow-x-clip (page no longer scrolls horizontally; tables scroll inside their container). Not browser-tested: edit user, reset password, status toggle, permissions edit dialog, settings save, change-password flow. UI polish todo: sticky actions column in wide tables; hide "0" for warehouse/car number of non-drivers.  Remaining phase 3: Stock transfer + Sharing edit (drag-drop, native HTML5 DnD, no new packages).

- 2026-12-19: dbor phase 3 batch 2 done (agent-built, build+lint clean): Stock transfer panel in car-stock (amount inputs clamped/validated, target warehouse from ERP, confirm dialog, Idempotency-Key reused on retry of identical payload) and Sharing create/edit page at /sharing/new and /sharing/:guid (native HTML5 drag-drop + "move selected" select, lock for status>=1, restore for status 3, delete, history dialog, unsaved-changes guard via beforeunload + link interception). Live browser check as dbor_admin: load 117 fiches, move via select, save (code 0000634), reopen in edit mode, delete via UI (all OK, no leftovers); transfer panel validation + warehouse list OK. Not browser-verified: real mouse drag-drop (synthetic drag events did not move the card; the select path works), restore, stale-rowVersion 409 flow, real transfer submit from UI, Idempotent-Replayed header not exposed in UI.

- 2026-12-19: dbor branding/UI polish: logo (public/logo.png, favicon), green brand palette from logo (#05835E), visible name "MPlusDeliveryBackoffice", shared DateInput (dd.MM.yyyy mask + native picker), login language button fixed for light mode, sticky actions column (users, sharing list), carNumber hidden for non-drivers. Vite proxy target now IIS dapi http://localhost:6543. dapp logo NOT done (separate task). Remaining: hardening (secrets out of appsettings, CORS origins, forwarded headers, HTTPS cookie), SP optimization, IIS deploy of dbor, mobile new login, remove Flutter web last, test-account cleanup.

- 2026-12-19: dapi hardening (user decision: DB password STAYS in appsettings). Done in code: refresh cookie Secure only when request is HTTPS (so plain-http IIS port works); optional ForwardedHeaders (config `ForwardedHeaders:Enabled`, `KnownProxies`) for real client IP in rate limiter/lockout; startup fails if `JWT:Key` missing or <32 bytes (can be set via env `JWT__Key`); warning log when `Cors:AllowedOrigins` empty in Production. IIS must be republished. Config still to set on server: Cors:AllowedOrigins (dbor origin), ForwardedHeaders if behind proxy, rotate JWT key (it was printed once in chat).

- 2026-12-19: dbor is served by dapi from wwwroot (SPA fallback in Program.cs; publish.cmd -> publish\wwwroot); user deployed OK. Applied docs/sql/06_report_sp_hash_join.sql (user OK): sp_getSharingReport now appends OPTION (HASH JOIN); 30-day report 30 s -> ~1.5-2 s with identical row counts (7839, 9526). Cause: bad nested-loop plan in 2nd UNION branch. sp_getCarStock (scalar UDF per item) not measured yet.

## Open questions
- Meaning of shl_fiche_type / shl_completion_type; Excel export side; soft-delete for users with lines; IIS hostname (see PlanFordbor.md section 7).

- 2026-12-19: dapp plan agreed (docs/PlanFordapp.md): mobile logs in directly via dapi api/v1/Auth/mobile/* (refresh token in body; endpoints added to dapi, builds OK, not yet committed/deployed), secure storage for tokens, single firm, Android+iOS only, ApiClient/AuthService for all pages, backoffice/web/windows removed (history in git), Tokens/GetToken retired last. dbor was tested by the user.

- 2026-12-19: dapp mobile migration implemented (not committed): core/ApiClient+AuthService, driver pages migrated, backoffice/web/windows deleted, 50 tests pass, analyze clean, release APK builds. dapi mobile auth endpoints integration-tested locally (21/21). Open: device test, deploy order (dapi first), retire legacy login, remove test driver drv_it_test.

- 2026-12-19: legacy Tokens/GetToken + GetLicToken removed from dapi, login limit 60/min, Android cleartext http allowed (server is http for now), locations status reset now excludes the acted-on point. dapi published by the user; on a real Android phone the new login works (user confirmed). Rest of the device checklist: user will test later, accepted as OK. Nothing committed yet.
- 2026-12-23: dapi moved to .NET 10 (JwtBearer 10.0.16, pubxml net10.0, Dockerfile 10.0). Build OK; local smoke OK (Swagger, 401/403, read-only v1 GETs). Login/refresh not tested, publish is done by the user. NuGet audit: AutoMapper 13.0.1 and transitive Microsoft.Bcl.Cryptography 10.0.2 flagged high.
- 2026-12-23: dbor sharing list row menu prints two A4 forms, one per car on a new page: loading sheet (goods per warehouse, sales qaimes only, Logo only, `GET api/v1/sharings/{guid}/loading-sheet`, proc `sp_LogoGetLoadingSheet`) and route sheet (clients; returns listed with a note, not totalled). Number = sharing code, qaime numbers (not invoices), no region field. Not committed; proc created on the local DB (2026-12-23), not on the server yet (run it before deploying dapi).

## 2026-12-23 dbor follow-ups
- Auto distribution keeps all qaimes of one client code on one car (the car already carrying that client wins), splitting over as few cars as possible only when no car can take them all. Each qaime still counts as one order. Branches have their own client codes.
- Print forms: a popup on the sharing list asks for the car (or all cars) before the form opens; font is Tahoma.
- Driver capacity (kg) and max order count are plain text inputs (no spinner / wheel changes).
- 2026-12-23: role 3 "Reports" (dbor): only Map and Report (incl. Excel and photos), landing page Report; data limited by the user's workplace ("all" = everything), warehouse ignored. Mobile is drivers only, now also enforced by dapi `mobile/login` and `mobile/refresh`.
- 2026-12-23: driver session ends 12 h after login (dapi AuthService.DriverSessionHours, refresh does not extend it; web users keep 7 days sliding). dapp "Yadda saxla" keeps user name and password in secure storage. Fiche number 0 (Logo) hides the "Sira" column and labels the series as "Nomre".
