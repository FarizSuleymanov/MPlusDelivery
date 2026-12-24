# dapp redesign plan

Status: phases 0-5 implemented (2026-12-24), waiting for the device check.
Phase 1 notes: buttons are styled by the theme and the existing confirm dialog is kept (no new widgets for them); report counts are read in `lib/model/order_report.dart`.
`fn_getOrderReport` now counts each client once (run on the local DB 2026-12-24; added to both SQL scripts).
The analysis behind this plan is from code reading only; the app has not been run on a device.

> 2026-12-24: the look now follows MPlus Pro 3 (see [design.md](memory/design.md)). That replaces the earlier decisions below on dark mode, the darker teal, the logo and the login background.

## Goals

- A driver sees "where do I go next and how much is left" without tapping.
- Every main action is visible; swipe stays only as a shortcut.
- Readable outdoors: strong contrast, large touch targets (min 48 dp).
- One theme and shared widgets instead of per-screen styling.

Out of scope: business rules (route order, GPS check, one point on the way, photo requirement), FTP upload, login flow.

## Decisions (user, 2026-12-24)

1. Home follows the shown mockup: progress, status counts, next stop, main action, Waze.
2. Both light and dark mode. Default: follow the system setting.
3. No delivered amount on Home (no backend change for it).
4. Keep the teal brand colour, darker shade for contrast.
5. Keep the current logo and launcher icon.

## Phase 0 - fix existing UI bugs

| Bug | File | Fix |
|---|---|---|
| Pull-to-refresh on Home has no scrollable child | `lib/pages/delivery/home.dart` | Wrap content in an always-scrollable list |
| Header always has 3 columns, Logo rows have 2 | `lib/pages/delivery/pointfiches.dart` | Hide "Sıra" header when there are no row numbers |
| White text on light teal when `hasPassedFiche` and status != 0 | `lib/pages/delivery/locations.dart` | Keep status colour; show "passed" as a badge |
| "Midar" typo, no cancel button in amount dialog | `lib/dialog/alertdialog.dart` | Fix text, add "Ləğv et" |
| GPS permission errors in English | `lib/util/utils.dart` | Azerbaijani messages |

## Phase 1 - theme and shared widgets

- Light and dark themes; remove the forced `ThemeMode.light` in `lib/main.dart`. No hardcoded colours in screens (white, black, `white24`).
- `lib/theme/`: `ColorScheme`, text styles, spacing, card, button, input and snackbar themes.
- Status model in one place (label, icon, colour), used by all screens. It replaces `getStatusColor`, `getStatusText`, `getStatusIcon` and `getCarLineStatusColor`.
- Note the two different numberings: point status (0 waiting, 1 on the way, 2 at the address) and report status (0..5, adds done, deleted, moved).
- Shared widgets: status badge, point card, empty state, error state with retry, loading, primary button, confirm dialog.

## Phase 2 - Home

Layout, top to bottom:

1. Greeting with driver name and date; account menu.
2. Progress card: delivered / total, progress bar.
3. Status tiles: waiting, on the way, moved to next day.
4. Next stop card: name, distance, status action button, Waze.
5. "All orders" button.

Data:

- Counts: existing `LocationPoints/GetOrderReport`.
- Next stop: the list from `LocationPoints/GetSortedPoints`. It needs GPS, so Home and Orders must share one state holder (no second request, no second status logic).
- Move status-change logic out of `locations.dart` into that holder so both screens use the same guards.
- `fn_getOrderReport` counts distinct clients per status, so a client with mixed line statuses is counted twice in a total. Decide the rule, then change the function (show the SQL first; add to `00_full_upgrade.sql` and `full_install.sql`).
- Pie chart: remove; drop `syncfusion_flutter_charts` if nothing else uses it.
- If GPS fails, still show counts and offer retry on the next stop card.

## Phase 3 - delivery screens

| Screen | Changes |
|---|---|
| Shell | Screen titles, clearer tab icons, waiting count badge on "Sifarişlər" |
| Orders | Card with status badge, distance, visible action button and Waze; bottom padding under refresh button; empty state |
| Delivered | Auto-height card, done badge, distance, count header, empty state |
| Invoices (`pointfiches`) | Labelled card per invoice; "Tam təhvil" and "Natamam təhvil" buttons; "Sil" and "Növbəti günə ötür" in an overflow menu |
| Invoice detail | Item name first, code and line total secondary, delivered/ordered large with "−/+" and tap to type; "not received" action; bottom "Təhvil ver" bar instead of FAB |
| Photos | Thumbnail grid, visible delete icon, count, full-width submit; remove the nested `Scaffold` |

Keep every existing confirmation dialog for irreversible actions, with clearer wording and button labels that name the action.

## Phase 4 - login, settings, password

- Login: keep the background image; full-width "Daxil ol" button; show-password icon; settings icon with enough contrast.
- Settings: normal save button instead of FAB, short hint with an example address.
- Change password: lock icons, show-password toggle, password rules visible before submit.

## Phase 5 - polish

- Consistent wording of all texts.
- Check large system font, small screens and both light and dark mode on every screen.

## Verification (each phase)

- `flutter analyze` and a release APK build.
- The repository currently has no Dart tests (`test/` is absent); add widget tests for the status model and the point card in phase 1.
- Device check with `docs/DeviceTestChecklist.md`; update it when a flow changes.

## Order and risk

Phases go 0 → 5, each in its own commit. Phase 2 carries the most risk because it moves status-change logic; test route order, GPS check and "another point on the way" after it.
