# Android device test checklist (dapp, mobile-only)

Prepare: dapi with the mobile auth endpoints (`api/v1/Auth/mobile/*`) must be deployed (or reachable dev dapi);
USB debugging on, `flutter devices` shows the phone; run `flutter run --release` (or install `build/app/outputs/flutter-apk/app-release.apk`).
The server runs on plain `http://` for now: the manifest has `usesCleartextTraffic="true"` (remove it when the server moves to https).

1. First start: no server -> Settings page opens; save `http(s)://host:port` -> back to login; invalid URL is rejected.
2. Login: empty fields message; wrong password message and cleared password; correct driver login -> Delivery page; non-driver (role 0/1) refused.
3. Restart the app: stays signed in. Kill app, wait >15 min, open: still signed in (silent refresh). Airplane mode while open: friendly "server" error, no logout.
4. Home tab: pie chart loads, pull-to-refresh does not duplicate slices.
5. Orders tab: GPS permission prompt; list sorted; GPS off -> message (no crash); Waze link; open client -> fiches.
6. Fiche flow: deliver without photos (when photos not required), photo flow (camera cancel does not crash), save -> FTP upload -> status; delete line; pass to next day; list reloads in all tabs.
7. Delivered tab lists the delivered points.
8. Change password: weak password message; wrong old password message; success -> signed out -> login with the new password.
9. Menu: logout returns to login; back button does not return into the app.
10. Another device with the same user, then change password on one: the other is sent to login at its next refresh.
