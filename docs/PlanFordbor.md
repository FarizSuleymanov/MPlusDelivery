# Plan for dbor (React BackOffice)

Status: DONE (2026-12-19). dbor phases 1-3 are implemented, deployed on IIS (served by dapi from wwwroot) and accepted by the user.
Remaining work is tracked in [RemainingWork.md](RemainingWork.md). The text below is the historical plan.

## 1. Goals and decisions
- Replace the Flutter web backoffice with a React app (dbor). dapp keeps mobile only.
- UI: TailAdmin (React + Tailwind). Stack: Vite, React, TypeScript, React Router, TanStack Query, i18next, TanStack Table (or equivalent).
- Phase 1 scope = existing screens only. Roles: Admin (0), Logistics (1). Driver (2) stays mobile-only.
- Single company (no multi-firm login). Languages: az, en, ru from day one.
- Hosting: same IIS as dapi. Same origin or tightly restricted CORS.
- Mobile app will migrate to the new login soon.
- No live map for now. Backoffice writes to DB through dapi only.

## 2. Screens (parity with Flutter backoffice)
| Screen | Flutter source | Roles | Main API |
|---|---|---|---|
| Login | pages/login | all | Auth/login (new) |
| Sharing list ("Bolgu") | backoffice/sharing/sharings.dart | 0,1 | Sharings/GetSharingHeaders |
| Sharing edit | sharing/sharingedit.dart | 0,1 | GetUnsharedFiches, GetNewCode, InsertUpdateSharing, DeleteSharingHeader, CheckAndUpdateStatusDeliveredSharedLine |
| Car stock + transfer | carstock.dart | 0,1 | CarStock/GetCarStocks, GetCarWareHouses, SaveTransfer |
| Report | report.dart | 0,1 | Sharings/GetSharingLines, Fiche/GetFicheImage, Excel export |
| Users | users/users.dart, useredit.dart | 0 (list/status also 1) | Users/* |
| Permissions | permissions/* | 0 | Permissions/GetPermissions, SetPermissions |
| Settings | backsettings.dart | 0 | Settings/GetParameters, SetParameters |
| Change password | changepassword.dart | all | Users/ChangePassword |

Added UX in React (no new business features): server-side paging/sorting/search, URL routing, role-based menu, i18n, Excel export.

## 3. Status dictionary (from Flutter `Utils.getStatusText`)
SharingLines.shl_status: 0 Pending (Gozlemede), 1 On the way (Yolda), 2 At address (Unvanda), 3 Delivered (Catdirilib), 4 Deleted (Silinib), 5 Transferred (Oturulub). shl_fiche_type and shl_completion_type meanings: to confirm from Flutter report code before use.

## 4. dapi changes (done after this plan is approved)
Legacy endpoints stay unchanged for mobile until mobile moves to new login.
1. Secure auth (new): `Auth/login`, `Auth/refresh`, `Auth/logout`. HTTPS plain credentials, server-side PBKDF2 (salted), access token 15-30 min, refresh token 7 days, rotating, revocable, stored hashed; refresh token in httpOnly+Secure+SameSite cookie for dbor. Lockout after repeated failures + rate limit. Rehash-on-login: verify legacy SHA-1 once, then store PBKDF2; later remove legacy SHA-1 after mobile migration. Remove multi-DB login loop for the new flow (single firm).
2. Platform hardening: CORS restricted to dbor origin, add UseAuthentication, ProblemDetails + global exception middleware (no ex.Message leaks), Swagger off in production, JWT key and DB credentials moved out of source control (env/user-secrets), logging (Serilog), health check.
3. API shape for dbor: new versioned routes (`api/v1/...`), REST-style GET for reads, common paging contract (page, pageSize, sort, search, filters -> {items,total}). Wrap existing services; do not rewrite SQL logic unless needed.
4. New endpoints: users CRUD with role checks; paged sharing list and report; report Excel export (server or client side, decide in phase 3); settings read must mask FTP password.
5. Optional later: dashboard KPIs (deliveries by status/day/driver), audit log.

## 5. Database changes (each script shown to the user and executed only after explicit OK)
1. Users: add nullable usr_pass_hash, usr_pass_salt, usr_pass_algo, usr_pass_updated, usr_lastlogin, usr_failedcount, usr_lockoutend. Unique index on usr_name (after checking duplicates).
2. New table RefreshTokens (id, usr_guid, token_hash, expires, revoked, created, created_ip, replaced_by).
3. SharingLines: add PK on shl_guid; indexes on (shl_header_guid), (shl_car_guid), (shl_client_code, shl_status).
4. Update sp_UserInsertUpdate / sp_changeUserPassword / CheckUser so new hash is written (keep SHA-1 column while mobile uses legacy login).
5. Fix proc parameter types (nvarchar(50)->100, varchar->nvarchar for client code/region).
6. Orphan lines: 13,936 SharingLines point to 5 car GUIDs that are no longer in Users (hard-deleted drivers; sp_UserDelete deletes without checks; lines dated 2024-2025). Decision needed: prevent hard-delete of users with lines (use soft delete/deactivate), and show orphan rows in reports as "Deleted driver" (keep the GUID).
7. Settings: FTP password stored in plain text; plan to protect it (mask in API, later encrypt).

## 6. Phases
0. Prep: confirm open points below; create dbor project skeleton with TailAdmin, i18n (az/en/ru), routing, API client.
1. Auth: DB DDL for users/refresh tokens (after OK), dapi Auth endpoints, dbor login/refresh/logout, role-based layout.
2. Read-only screens: Report, Sharing list, Car stock (with paging/filters, Excel export).
3. Write screens: Sharing edit, Stock transfer, Users, Permissions, Settings, Change password.
4. Hardening: CORS, logging, error format, DB indexes, secrets, IIS deployment (same site as dapi), smoke tests.
5. Mobile migration to new login (dapp) and remove legacy SHA-1/obfuscation endpoints when mobile is released.
6. Full parallel testing of dbor against Flutter web, then remove the web part from dapp (final step, only after full test and user approval).

## 6a. Phase 2 decisions (agreed 2026-12-19)
- Sharing list: `GET api/v1/sharings?date=` (date picker, sort, search by code/description). Edit/delete in phase 3.
- Report: single table (no car list pane) with driver filter, status/type/completion filters, search, sort, server paging, summary (count, total net, total weight, per-status counts), Excel export of ALL filtered rows with a driver column (server-side). Max range 31 days. Calls existing `sp_getSharingReport` unchanged; dapi de-duplicates the pseudo "all claims" driver rows (sharing line guid) and paging/sorting/filtering happens in C#.
- Rows whose driver no longer exists in Users are shown as "Deleted driver" (translated).
- Fiche images: gallery (preview) with download option; uses existing image storage via new v1 endpoints.
- Car stock: read side only (driver + warehouse selects, search, sort, totals). Transfer/save in phase 3.
- DB: `IX_SharingHeaders_date_code` created (docs/sql/03_sharingheaders_index.sql).
- Stored procedure rewrite (sp_getSharingReport duplication/DISTINCT/collation, sp_getCarStock full scan, GetCarWareHouses hardcoded DB name) is DEFERRED: measure first, fix later after user review. Legacy procs stay untouched because mobile uses them.
- Fiche type: 0 = return request, 1 = sales/delivery (Flutter shows Q/N). Completion: 0 or NULL = complete, 1 = partial.

## 6b. Phase 3 decisions (agreed 2026-12-19)
- New `api/v1` WRITE endpoints with server-side validation; legacy write endpoints untouched (their fixes, e.g. GetUnsharedFiches injection and FTP password exposure to drivers, are deferred with the procedure optimization).
- Actor always from JWT, never from the request body. ProblemDetails 400/404/409. Audit log for user create/update/delete/status/role/password reset and settings changes (table AuditLog).
- Users: delete only when unreferenced (no sharing lines, no permissions); otherwise deactivate. Cannot delete/deactivate/demote the last active admin, nor self. Password policy: min 8 chars, at least one letter and one digit. Admin-set password writes both the new PBKDF2 hash and legacy SHA-1 `usr_pass` (mobile still uses legacy login) until mobile moves to the new login.
- Sharing edit: keep drag-and-drop (select status-0 fiches, drag to car/unassigned bucket). Lines with status >= 1 are locked (visible, not movable/removable); only status 3 has "restore to initial state" (allowed only when no ERP invoice, via existing logic). Edit = merge by line guid (never reset status/completion). Delete only if all lines are status 0 or 5, else 409. No adding drivers to an existing sharing (drivers are assigned at creation). New code generated inside the insert transaction; unique index on shh_code.
- Stock transfer: idempotency key, application lock around document numbering, validation (warehouses differ, item exists in car stock, amount > 0 and <= stock). Target warehouse chosen from an ERP-abstraction list: stored procedure `sp_ErpGetWarehouses` (current ERP Mikro; another ERP such as Logo = replace only that SELECT). Document series/number returned in the response.
- Settings: key whitelist, FTP password never returned (only "is set"), MikroDBName validated against sys.databases, audit.
- DB scripts: docs/sql/04_phase3_support.sql (unique indexes, AuditLog, IdempotencyKeys, sp_ErpGetWarehouses) - shown to user, executed only after OK. docs/sql/05_test_admin.sql (test Admin dbor_admin, executed with advance OK).
- dbor screen order: Change password, Users, Permissions, Settings, Stock transfer, Sharing edit.

## 7. Open points
- Meaning of shl_fiche_type and shl_completion_type.
- Excel export: server-side vs client-side.
- Soft-delete rules for users who have sharing lines.
- IIS details: same site/virtual directory for dbor, and the final hostname.
