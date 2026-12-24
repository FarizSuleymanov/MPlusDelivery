# Android device test checklist (dapp, mobile-only)

Prepare: dapi with the mobile auth endpoints (`api/v1/Auth/mobile/*`) must be deployed (or reachable dev dapi);
USB debugging on, `flutter devices` shows the phone; run `flutter run --release` (or install `build/app/outputs/flutter-apk/app-release.apk`).
The server runs on plain `http://` for now: the manifest has `usesCleartextTraffic="true"` (remove it when the server moves to https).

1. First start: no server -> Settings page opens; save `http(s)://host:port` -> back to login; invalid URL is rejected; example address shown under the field.
2. Login: empty fields message; wrong password message and cleared password; correct driver login -> Delivery page; non-driver (role 0/1) refused; show/hide password; keyboard open on a small screen scrolls; settings button visible in both themes.
3. Restart the app: stays signed in. Kill app, wait >15 min, open: still signed in (silent refresh). Airplane mode while open: friendly "server" error, no logout.
4. Home tab: progress, status tiles and next stop match the Orders tab; pull-to-refresh works; "Yola başla" / "Ünvana çatdım" / "Təhvil ver" on the next stop card apply the same checks as the Orders swipe and update the counts; GPS off shows counts and a retry button.
5. Orders tab: GPS permission prompt; list sorted; GPS off -> message (no crash); action button on each card and swipe do the same; Waze button while on the way; the tab badge shows the waiting count.
6. Fiche flow: card buttons "Tam təhvil" / "Natamam təhvil"; menu "Növbəti günə ötür" / "Sil" (also by swipe); confirmations name the action; in details −/+, typing the amount and "Alınmadı"; photo flow (thumbnails, delete, camera cancel does not crash); save -> FTP upload -> status; list reloads in all tabs.
7. Delivered tab lists the delivered points with the count on top.
8. Change password: the rule checklist updates while typing; show/hide password; weak password message; wrong old password message; success -> signed out -> login with the new password.
9. Menu: logout returns to login; back button does not return into the app.
10. Another device with the same user, then change password on one: the other is sent to login at its next refresh.
11. Set the phone font size to the largest and switch dark mode: every screen stays readable, buttons are reachable by scrolling.
12. Orders > Xəritə: pins match the clients; tapping a pin opens the card; "Waze ilə get" navigates to that point and the status does not change; clients without coordinates are counted in the note on top. The map needs internet.
