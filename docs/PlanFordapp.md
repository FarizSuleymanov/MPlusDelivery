# Plan for dapp (mobile-only cleanup, new login, optimization)

Status: IMPLEMENTED and deployed (2026-12-19). Device test: login confirmed OK; the rest of the checklist is to be tested by the user later (recorded as OK). Legacy Tokens login removed from dapi.

Decisions (user answers):
- Login goes straight to dapi `api/v1/Auth/mobile/*` (no license server). Old `Tokens/GetToken` is not kept for old app versions; retire it in dapi as the LAST step.
- Refresh token is returned in the body for mobile (new endpoints `mobile/login`, `mobile/refresh`, `mobile/logout`); dbor cookie flow is untouched.
- Token stored with `flutter_secure_storage` (new package, approved).
- Single firm only (DbKey from dapi `Auth:DbKey`). No firm switching.
- Android + iOS only: delete `web/`, `windows/`, `settings/config.json`, backoffice code. Old code stays in git history.
- Apply a thin `ApiClient` + `AuthService` layer to ALL mobile pages.
- Test DBs are test DBs: a driver (role 2) test user may be used/created (SQL shown first).
- Android device test is manual, after the user prepares the device (we tell the user when).

## Phases
0. Baseline: `flutter analyze` clean, git state clean (done).
1. dapi: mobile auth endpoints (DONE, builds). Mobile change-password uses `api/v1/account/change-password` (roles 0,1,2).
2. dapp core: `lib/core/` = `ApiClient` (base URL, timeout, bearer, JSON, typed `ApiException`, one 401 -> refresh -> retry, else logout), `AuthService`/`SessionStore` (secure storage), models.
3. Login page: one `login.dart` (server URL from prefs/settings page), remove `loginnew.dart`, `register.dart`, multi-firm.
4. Migrate every mobile page/util to `ApiClient` (home, locations, pointfiches, fichedetail, deliveredpoints, ficheimages, changepassword, topappbar, FTP upload).
5. Remove backoffice (`lib/pages/backoffice`, backoffice-only widgets/utils/models, packages excel, file_saver, flutter_speed_dial, syncfusion_flutter_datagrid, date_format, `kIsWeb` branches, web/, windows/, pubspec icon sections).
6. Bug fixes/optimization from the review: location return type, `dispose()` misuse, camera cancel, `.first`, chart duplication, mounted checks, controller dispose, cached `Settings/GetParameters`, IndexedStack, image `cacheWidth`, FTP log/credentials/retry, remove `ACCESS_BACKGROUND_LOCATION`, `Settings.dart` import case, pubspec cleanup.
7. Tests: unit (ApiClient, AuthService, parsers) with mock http, widget (login), integration script against local dapi (login -> refresh -> 401 -> logout), `flutter analyze`, `flutter build apk`. Then manual Android checklist for the user.
8. dapi: retire `Tokens/GetToken` (+ legacy Users/ChangePassword if unused) only after the user confirms; update docs and `RemainingWork.md`.
