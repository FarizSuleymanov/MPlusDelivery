# Logo Tiger Integration Plan (DRAFT - analysis stage)

Status: phases 0-2 done. Phases 4-9 wait for the customer DB with real qaimes. Phase 11-12 wait for LObject API docs. Next: phase 3.

> **Changed 2026-12-22:** the LObject API is no longer written by a third party. We write it ourselves as a generic service (see [PlanForLObjectServices.md](PlanForLObjectServices.md)). Wherever this file says "third party" or "waits for LObject docs", read it as "waits for LObjectServices".

## 1. Goal

Support **Logo Tiger** next to **Mikro ERP**. The ERP type is chosen by a parameter (per firm DB), so both can run in parallel.

- **SELECT / UPDATE**: open SQL against the Logo database (same pattern as Mikro).
- **INSERT / UPDATE of documents**: never direct SQL. Sent over HTTP to the LObject API on the customer's licensed Logo server. **The LObject API is written by a third party** who will send us its documentation; we only build the client side (dapi) once the contract is known.
- First test target: local DB `Newbetaazerbaycan` (SQL Server `.`).
- Work is done **query by query**: each phase below is one query/operation, reviewed and approved separately.

## 2. Current Mikro design (what we replace)

- C# does not touch Mikro tables. All Mikro access is hidden in procs/functions in `MPlusDelivery1` (cross-DB `<MikroDB>.dbo.X`) and in write procs created inside the Mikro DB (`docs/sql/DeliveryMikroSP.sql`).
- ERP settings live in `dbo.Settings` (`MikroDBName`, `MikroSeries`, ...); validated in `SettingsAdminService.cs`. dbor UI: `settings-form.tsx`. No ERP type, firm or period field exists.
- `dbo.Users` has `usr_warehouse`, `usr_return_warehouse`; roles 0 Admin, 1 Logistics, 2 Driver. No workplace field.
- Abstraction seam: `sp_ErpGetWarehouses`, `fn_MikroGetParameters`, `fn_Get*` functions, `sp_getSharingReport`, `sp_getCarStock`, `sp_MPlusDelivery*` write procs, hardcoded `Mikro*` names in `TransferService.cs` / `LocationPointService.cs`.

## 3. Findings in Newbetaazerbaycan (read-only)

- Logo naming: `LG_{FIRM:000}_{PERIOD:00}_TABLE`. Card tables are per firm (`LG_100_ITEMS`, `LG_100_CLCARD`), movement tables per firm+period (`LG_100_12_STFICHE`).
- Firms (`L_CAPIFIRM`): 100 Country Rep., 101 Factory, 102 Planting. Periods (`L_CAPIPERIOD`): firm 100 -> 10/11/12 (2023/2024/2025); firm 101 -> 6/7/8; firm 102 -> 3/4/5. Only year 2025 exists (test DB).
- **Workplace (Is yeri) = Logo Division**: `L_CAPIDIV` (firm 100: 0 General Mgmt, 1 Baku, 2 Gence, 3 Berde, 4 Seki, 5 Lenkeran, 6 Sabirabad, 7 Goycay, 8 Quba, 9 Naxcivan, 10-13 factory/tea house).
- **Warehouse**: `L_CAPIWHOUSE` (NR, NAME, DIVISNR). Many per division (service warehouses 2xxx, central 10x0, returns 12xx, showcase). DIVISNR 0 = shared/general.
- Cards: `LG_100_ITEMS` (CODE, NAME), `LG_100_CLCARD` (CODE, DEFINITION_), 7994 items, 30891 clients. Salesmen `LG_SLSMAN`(124). `_YK_DRIVERS`(10) is a custom table (FULLNAME only).
- Movement data is **empty**: STFICHE, ORFICHE, ORFLINE, INVOICE = 0 rows (ORFICHE is not used by our flow). `LG_100_12_STLINE` table does **not** exist (view `LV_100_12_STLINE` is broken). Only master data can be tested here; movement queries need real data or a fuller DB.
- Other DBs on the server: MikroDB_V15_*/V16_01 (Mikro tests), MPlusDelivery1 (app DB).

## 4. Parameters (new)

Add to `dbo.Settings` + dbor settings screen + `SettingsAdminService` whitelist:

| Key | Meaning |
|---|---|
| `ErpType` | `Mikro` or `LogoTiger` |
| `LogoDBName` | Logo database (validate against sys.databases, same regex rule) |
| `LogoFirmNo` | Firm number (e.g. 100); shown only when LogoTiger |
| `LogoPeriodNo` | Period number (e.g. 12); shown only when LogoTiger |
| `LogoApiUrl` | Base URL of the LObject API on customer server |
| `LogoApiKey` | API credential (stored securely, never printed/committed) |
| `LogoSeries` / numbering | Open question Q6 |

Mikro keys stay unchanged. Table names are built from firm/period (`LG_{firm}_{period}_X`) only after strict numeric validation.

## 5. Users and Workplace (Is yeri)

Decisions (from user):
- Workplace = Logo Division (`L_CAPIDIV.NR`). **0 is a real workplace** (General Management). **General / all = -1** (our own sentinel, not a Logo value).
- A user has **exactly one** choice: one workplace or All (changed 2026-12-23; before it could be several). Table `dbo.UserWorkplaces(usr_guid, wp_no)` (idempotent, also added to `docs/sql/00_full_upgrade.sql`). A `-1` row = all workplaces.
- Drivers: at least one real workplace is **mandatory** (not -1). Default for non-driver users: -1.
- A user with a specific workplace sees and distributes only that division's cars and qaimes, plus its warehouses (warehouses by `L_CAPIWHOUSE.DIVISNR`). Cars are matched through the driver's workplace (`IDriverScope` in dapi): driver list, sharing edit/save/distribute, car stock and transfers, map, report. A driver without a workplace is hidden from such users. In a saved sharing, cars of another workplace keep their lines but receive no new ones.
- Warehouse coordinates (added 2026-12-23): `Settings` rows `DepotLocation` (general) and `DepotLocation.{workplace}`, value `latitude,longitude`; edited on the dbor settings screen, read by `api/v1/depots`. Auto distribution does not use depots (see 12.2); they are shown on the maps. The sharing editor has car-map and all-cars-map tabs (read-only, points only).
- Enforced server-side in queries/API, not only in UI. dbor users screen has a single select (the phase 1 query; "All" = -1, not offered for drivers).

## 6. Phases (one query each - review one by one)

Legend: R = open SQL read, U = open SQL update, W = LObject API write.

| # | Phase | Type | Mikro today | Logo equivalent (draft) | Status |
|---|---|---|---|---|---|
| 0 | ERP parameters + settings UI | - | `Settings` keys | section 4 | **done** (dapi SettingsAdminService + dbor settings form; build OK, not yet tested live) |
| 1 | Workplaces list | R | none | `SELECT NR,NAME FROM [LogoDb].dbo.L_CAPIDIV WHERE FIRMNR=@firm ORDER BY NR` -> `GET api/v1/erp/workplaces` (409 if ERP is not Logo) | **done** (LogoReadService; build OK, SQL verified on Newbetaazerbaycan firm 100: 14 rows) |
| 1A | Users: workplaces + driver capacity | R/W | none | `UserWorkplaces(uwp_user_guid, uwp_workplace)`, `Users.usr_capacity_kg`, `Users.usr_max_orders` (script `docs/sql/09_user_workplaces_capacity.sql` + section 7 of `00_full_upgrade.sql`, run on local DB). Users API + dbor user dialog (multi-select workplaces, -1 = all; driver needs a specific one when Logo is active; capacity kg and max orders for drivers). `GET erp/warehouses` is limited server-side to the caller's workplaces | **done** (script run on local MPlusDelivery1; API not live-tested) |
| 2 | Warehouses | R | `sp_ErpGetWarehouses` (DEPOLAR) | `SELECT NR,NAME FROM [LogoDb].dbo.L_CAPIWHOUSE WHERE FIRMNR=@f [AND DIVISNR IN (...)]` -> same `GET api/v1/erp/warehouses?workplaces=1,2` (Mikro path unchanged; -1 or empty = all). **done** (build OK, SQL verified: 110 rows firm 100). Per-user automatic filter comes with the `UserWorkplaces` step (users phase) | 
| 3 | Driver ERP params | R | `fn_MikroGetParameters` (Settings + Users) | `GetLogoParameters(driverGuid)` in LocationPointService: same Settings + Users read, typed `LogoParameter` (db, firm, period, series, MainClientInInvoice, DriverWarehouse, DriverReturnWarehouse = Logo L_CAPIWHOUSE.NR); no DB change. **done** (build OK). Not wired into SaveFiche (phase 11). Driver workplaces added with `UserWorkplaces` | 
| 4 | Loading list: qaimes (sales dispatch type 1, return dispatch type 0) | R | `sp_getUnsharedFiches` | **done** `LogoReadService.GetUnsharedFichesAsync` -> `GET api/v1/sharings/unshared-fiches` (Logo path): STFICHE TRCODE 3/8, BILLED=0, INVOICEREF=0, CANCELLED=0, date range, workplace via SOURCEINDEX->L_CAPIWHOUSE.DIVISNR (+ caller workplaces), not already in SharingLines; FICHENO stored whole in series (number 0); GPS from CLCARD.INCHARGE "lon,lat"; total = NETTOTAL; weight = SUM(AMOUNT x ITMUNITA.WEIGHT); car = driver regioncode = CLCARD.TAXOFFCODE, or empty when new setting `AiAutoDistribute`=1 (AI step in phase 9). Verified read-only: 18 type-1 + 2 type-0 pending on 2026-12 sample. **Blocker:** `L_CAPIWHOUSE` is missing in the restored DB (workplace filter and phase 2 fail until it is restored) |
| 5 | Car (warehouse) stock | R | `sp_getCarStock` (DB proc -> Mikro `fn_DepodakiMiktar`) | `LogoReadService.GetCarStockAsync`, open SQL in C#: `SUM(STINVTOT.ONHAND)` per item for `INVENNO = warehouse` (all dates), `HAVING > 0`, joined to ITEMS and the main unit (UNITSETL.MAINUNIT=1). Used through `IErpProvider.GetCarStockAsync` by dbor car-stock screen (`BackofficeService`) and by the transfer stock check (`TransferService`, direct Logo/legacy branch to avoid a DI cycle). **done** (build OK; query runs, returns 0 rows because STINVTOT is empty here). **To verify on the live server:** the stock value equals Logo stock report (sum over dates/variants, period 13 opening balance included) |
| 6 | Sharing report | R | `sp_getSharingReport` (6 Mikro joins) | `LogoReadService.GetSharingReportRowsAsync` (via `IErpProvider.GetSharingReportRowsAsync`, `BackofficeService.LoadReportLinesAsync` now uses it): same two-block shape as the proc; our SharingLines + Logo dates: fiche date = STFICHE (FICHENO = shl_fiche_series, TRCODE 8 for type 1 / 3 for type 0, not cancelled), invoice date = INVOICE via STFICHE.INVOICEREF, order date = ORFICHE via STLINE.ORDFICHEREF (empty when none). DTO property names `Mikro*Date` kept for the dbor contract. **done** (build OK; lookups verified with real Logo fiche numbers; end-to-end needs sharings created from Logo qaimes) |
| 7 | Point fiches (mobile `GetPointFiches`) | R | `sp_getPointFiches` | `LogoReadService.GetPointFichesAsync`, called from `LocationPointService.GetPointFiches` when Logo is active: today's SharingLines of the driver+client -> STFICHE by FICHENO (TRCODE 8/3) -> STLINE (LINETYPE 0,1) + ITEMS + UNITSETL (line unit). LineNo = STFICHELNNO (odd numbers: even ones are discount lines), LineTotal = LINENET, OrderRecNo = STLINE.LOGICALREF for return lines (type 0) else 0. **done** (build OK; line join verified on real fiches BKSF120265376 and QYT-3000803; full query needs sharing lines of today for Logo qaimes) |
| 8 | Next document number | R/- | `MAX(evrakno_sira)+1` | `LogoReadService.GetNextDocumentNumberAsync(dbKey, kind)` (`ILogoReadRepo`): own series from setting `LogoSeries` (max 6 chars) + kind letter (I = invoice in INVOICE, R = return dispatch TRCODE 3, T = transfer TRCODE 25 in STFICHE) + 8-digit counter = `MAX(numeric suffix)+1` among FICHENO with exactly that prefix and length (max 15 of 17 chars). Read-only proposal; writers (phases 10-13) must serialize with `sp_getapplock` (as `TransferService` does) and use it only after Logo accepts the document. **done** (build OK; filter SQL checked; no rows of our series exist yet, so first number is `<series><kind>00000001`). Kind letters I/R/T confirmed by the user |
| 9 | Check existing invoice (restore of a delivered line) | R | `sp_CheckAndUpdateStatusDeliveredSharedLine` (Mikro: CARI_HESAP_HAREKETLERI link) | `LogoReadService.HasInvoiceAsync` (STFICHE by FICHENO+TRCODE, not cancelled, `INVOICEREF>0 OR BILLED=1`); `SharingWriteService.RestoreLineAsync` uses it when Logo is active and itself resets `shl_status` to 0 (the Mikro proc did that). **done** (build OK; verified on invoiced fiches SK26009214, SFGY20264579 = 1, pending BK70274550 = 0). Distribution and partial-delivery design: see section 12 |
| 10 | Update lines/header | U->W | `sp_MPlusDeliveryUpdateHeader/UpdateDeleteLine` | **via LObject** (decided). Mikro procs analysed, Logo requirements written in section 13 for the LObject author; no client code until the API documentation arrives | **analysis done**, waits for LObject docs |
| 11 | Complete delivery: convert dispatch to invoice | W | `sp_MPlusDeliveryInsertInvoiceHeader` + lines | **CHANGED:** on "complete" the sales dispatch (qaime) is converted into a sales invoice (faktura) via the third-party LObject API; contract pending its documentation | blocked by API docs |
| 12 | Return document insert | W | `sp_MPlusDeliveryInsertReturnInvoiceLine` | LObject sales-return dispatch (TRCODE 3); to re-confirm with the new qaime flow | blocked by API docs |
| 13 | Warehouse transfer insert | W | `sp_MPlusDeliveryInsertTransfer` | LObject transfer slip (STFICHE TRCODE 25), idempotency kept | to discuss |
| 14 | ERP provider abstraction in C# | - | hardcoded `Mikro*` | `IErpProvider` + `IErpProviderFactory` (Repository/Backoffice/IErpProvider.cs), `MikroErpProvider`, `LogoErpProvider`, `ErpProviderFactory` (Service/Backoffice/ErpProviders.cs); chosen by `ErpType`. Covers now (`IErpProvider`): workplaces, user workplaces, warehouses, unshared fiches, sharing report rows, car stock. Logo-only reads reached directly through `ILogoReadRepo` with an `IsActiveAsync` branch (to avoid DI cycles with Mikro services): point fiches (`LocationPointService`), invoice-exists check (`SharingWriteService`), transfer stock check (`TransferService`), next document number. Still to add when the LObject API exists: complete delivery, cancel, return, transfer (phases 10-13). **done** (build OK, not live-tested) |

Each phase gets: exact SQL / API contract, test with `Newbetaazerbaycan`, result notes, and an approval line.

## 7. Risks

- Test DB has no movement data and a broken STLINE view: phases 4-9 cannot be verified yet.
- LObject API is written by a third party; contract, auth, error and idempotency details depend on their documentation (our proposal in section 8 item 4 may change). No double invoice on retry.
- Open SQL UPDATE on Logo tables can break Logo internals (totals, links); keep UPDATEs minimal or move to LObject.
- Cross-DB and per-period tables: period switch (new year) must be handled by parameter, not code.

## 8. Decisions and open questions

Decided:
1. Workplace 0 is a real one (General Management); general / all = -1.
2. Workplace = Division (`L_CAPIDIV`).
3. A user has one workplace or All (`UserWorkplaces`, one row).
4. (changed) LObject API is written by a third party, who will send the documentation. The auth proposal below stays as our recommendation until then. Proposed auth: HTTPS only + per-customer API key header (`X-Api-Key`, kept in server config), optional IP allowlist of the dapi server, and a mandatory `Idempotency-Key` header on every write. Only dapi calls it; mobile/web never do.
5. All Logo edits/inserts go through LObject; open SQL stays read-only. The existing update procs are `sp_MPlusDeliveryUpdateHeader` and `sp_MPlusDeliveryUpdateDeleteLine` (reviewed in phase 10).
6. Own document series for Logo.
7. (changed) No orders. Loading is by sales dispatches (qaime, STFICHE TRCODE 8); "complete" converts the dispatch into an invoice (faktura) through LObject.
8. One ERP per firm DB at a time, chosen by `ErpType`.
9. Test DB: `Newbetaazerbaycan` for now; full connection string comes later.

10. Auth proposal in 4 approved.
11. Irsaliye `STFICHE.TRCODE`: **8** = wholesale sales dispatch (delivery), **3** = wholesale sales return dispatch.
12. Series is kept in our settings; the series is created by us on the numbering screen (own series per settings), so phase 8 reads/uses that series.
13. Logo user/credentials for LObject will be provided later with the real DB.

Resolved last:
- (obsolete) ORFICHE is no longer used; what Logo must update on completion (dispatch->invoice link, status) is defined by the LObject API docs.

## 9. Answers after the plan change

1. Qaime = wholesale sales dispatch (`STFICHE.TRCODE=8`). The **invoice is the row created when the driver completes** the delivery.
2. Qaimes are selected by **date range, workplace (division) and status**. Distribution to vehicles: considers vehicle volume, order count and invoice weight, and the client's location -> best-fit vehicles (an AI API may be used). **Discussed in detail in phase 9.**
3. Yes, same as Mikro: lines can be deleted or quantities changed, even the invoice can be cancelled. Changed/deleted lines are removed from the invoice and the dispatch, and a **transfer to the vehicle warehouse is written** for them. **Discussed in detail in phase 9.**
4. Returns stay a **separate return dispatch** (`STFICHE.TRCODE=3`).
5. `LG_f_p_STLINE` exists on the customer DB. The user will provide that DB later: **do not start any phase that needs movement data (4-9) until it is given; wait for the user.**

Consequences: phase 9 (new meaning) = detailed design of distribution + partial delivery/cancel flow; phases 4-9 are blocked until the DB arrives; phases 3, 8 (own series) and 14 do not need movement data.

## 10. Restored Newbetaazerbaycan (checked 2026-12-21, read-only)

- New period for firm 100: **13 (2026)**; firms 101: 9, 102: 6. Period 12 (2025) tables are gone; use `LogoPeriodNo = 13` for tests.
- Real data now exists in `LG_100_13_*`: STFICHE 8 = 223,585 / 25 = 39,561 / 3 = 12,484 / 12 = 2,065 / 1 = 1,977 / 6 = 819; INVOICE (TRCODE 8) 223,584, ORFICHE 61,573. Dates 2026-01-05 .. 2026-12-21.
- **Still missing: `LG_100_13_STLINE` (and `ORFLINE`)**. Only the broken views `LV_100_13_STLINE` exist, so line-level queries (phases 4-9) cannot run yet. Needs a restore that includes the STLINE table.
- **No pending dispatches:** every TRCODE 8 fiche has `BILLED=1` and `INVOICEREF>0`, none `CANCELLED`. There is no unbilled sales dispatch in this copy, so the "load qaimes by status" query has nothing to return. Open question: what marks a qaime as "not yet delivered/invoiced" in the customer's real flow?
- STFICHE has no `DIVISION` column; workplace must come from `DEPARTMENT`/`SOURCEINDEX` (warehouse -> `L_CAPIWHOUSE.DIVISNR`) - to decide in phase 4.

## 11. Phase 4 analysis - "loading" = `sp_getUnsharedFiches` (Mikro) -> Logo

What Mikro does today (`sp_getUnsharedFiches @DateFirst,@DateLast`, dynamic SQL in MPlusDelivery1): returns fiches in the date range that are **not yet in any sharing** (no SharingLines row with the same series/number/type, status<>5), from two sources:
- Type 0 = return requests (`IADE_TALEPLERI`, requested qty > delivered qty).
- Type 1 = sales dispatches not yet invoiced (`STOK_HAREKETLERI`, `sth_evraktip=1`, `sth_normal_iade=0`, `sth_fat_recid_recno=0`).
Per fiche: client code/name, client GPS, series+number, total (qty x price - discounts + VAT), weight (**sum of unit weights, not x qty**), suggested car (**driver whose `usr_regioncode` = client tax-office code**).

Logo mapping draft (period 13, firm 100):
- Type 1: `LG_100_13_STFICHE` TRCODE 8, `INVOICEREF=0` / `BILLED=0` (not yet invoiced), `DATE_` in range, workplace by `SOURCEINDEX` -> `L_CAPIWHOUSE.DIVISNR`, lines from `LG_100_13_STLINE` (`LINENET`, `VATAMNT`, `AMOUNT`).
- Client: `LG_100_CLCARD` (`CODE`, `DEFINITION_`, `LATITUTE`, `LONGITUDE`, `TAXOFFCODE`).
- Weight: `LG_100_ITMUNITA.WEIGHT` (unit weight).
- Excluding already shared: same join to our `SharingLines`.

Data facts (restored DB, checked read-only):
- STFICHE TRCODE 8: 223,585 rows, **all** `BILLED=1`, `INVOICEREF>0`, `GRPCODE=2`: no pending dispatch to load.
- `FICHENO` is one alphanumeric string (e.g. `BKSF120265378`, 4-14 chars). Our SharingLines has `series` + integer `number`.
- Client GPS (`LATITUTE`/`LONGITUDE`) is **empty for all 35,247 clients**.
- `TAXOFFCODE` filled for 6,204 clients (values like `R`, `1-06`): possible region code for car matching.
- Unit weight > 0 on only 1,800 of 24,430 unit rows.
- Inserted STLINE sample (Excel) covers about half of the fiches.

Questions for the user (phase 4):
1. Pending marker: is "qaime not yet invoiced" = `BILLED=0` / `INVOICEREF=0` (Mikro analog)? No such row exists in this copy.
2. Returns (Type 0): Mikro reads return **requests**. In Logo what is the source: return dispatches `TRCODE 3` with `BILLED=0`, or some request document?
3. Car suggestion: same rule (driver `usr_regioncode` = client `TAXOFFCODE`)?
4. `FICHENO`: store the whole string in our `shl_fiche_series` and number 0? or add a new column for the full number? (affects SharingLines, procs, mobile)
5. Client GPS is empty in CLCARD: where are coordinates kept (other table/field), or filled later by the drivers/dbor?
6. Weight: use qty x unit weight (needed for the new vehicle capacity)? Many items have no weight.
7. Workplace filter by warehouse division (`SOURCEINDEX` -> `DIVISNR`) correct?

## 12. Phase 9 design: distribution, partial delivery, cancel (open questions)

Findings from the restored DB (read-only, 2026-12-22):
- Item **volume is empty** (`ITMUNITA.VOLUME_` > 0 for 0 of 9,468 items) and **weight is filled for only 16** items. Capacity-based distribution by volume is impossible, by weight almost impossible, until master data is filled (or another source is chosen).
- Pending dispatches carry `SOURCEINDEX` = a real warehouse NR (e.g. 2882) on STLINE; which warehouse that is (central or driver car) decides the direction of the "transfer to the vehicle warehouse".
- Invoice number can differ from the dispatch number (e.g. dispatch `SFGY20264579` -> invoice `ABBK00001957`); the link is `STFICHE.INVOICEREF`.

Questions to agree before coding:
1. Distribution inputs: since volume/weight master data is missing, what is used? (order count only? weight where known? line count? region code?) Who fills item weight/volume?
2. Algorithm: local rule-based (region + max orders + kg capacity, then nearest by GPS) or an external AI API? If AI: which provider, what data may leave the server (client codes/coordinates only?), and is the result a suggestion that logistics can edit before saving?
3. Trigger: a button on the loading screen, or automatic when `AiAutoDistribute=1` while sharing is created?
4. Partial delivery: on "complete", does the driver's changed quantity update the dispatch lines first (LObject), then the dispatch is converted to an invoice? What happens to the discount/promotion lines (even `STFICHELNNO`, LINETYPE 1/2) of changed lines: recalculated by Logo or proportionally by us?
5. Transfer for removed/reduced quantities: from which warehouse to which? (the dispatch `SOURCEINDEX` is the car warehouse -> goods stay in the car, so is a transfer needed at all, or only a Logo-side correction?)
6. Full cancel: cancel the dispatch (STFICHE `CANCELLED`) through LObject, or keep it and create a return? Is a cancelled qaime shown again in the loading list?
7. Restore of a delivered line (status 3 -> 0) stays allowed only while no invoice exists (implemented in phase 9).

### 12.1 User answers (2026-12-22)

1. Weight exists for some items (`ITMUNITA.WEIGHT > 0`): use it. Weight of a qaime = sum(quantity x unit weight) (items without weight count as 0). If `AiAutoDistribute=1`: distribute by qaime weight vs car weight capacity (`usr_capacity_kg`), max order count (`usr_max_orders`) and client locations. Otherwise: by region code.
2. Method follows `AiAutoDistribute` (region or AI). Provider: we research; free if good, otherwise propose paid options. Only minimal data leaves the server: order number, client location, qaime weight, car max weight, car max order count. The result is checked and editable by logistics.
3. Runs from a **button**. With `AiAutoDistribute=1` the split is done only by AI (no region rule). Logistics then edits and saves.
4. Partial delivery: changed quantities go to the dispatch lines through LObject, then the dispatch becomes an invoice. Discount/promotion lines are **recalculated by Logo**.
5. Removed/reduced quantity is moved from the dispatch `SOURCEINDEX` warehouse to the car warehouse; when both are the same warehouse the goods simply stay in the car (no transfer).
6. Full cancel: the dispatch is cancelled through LObject and, as for deleted lines, the goods are transferred to the car warehouse (same principle). Cancelled qaimes are not shown (already filtered by `CANCELLED=0`).

### 12.2 Distribution implemented (area clustering, in-process)

**Changed 2026-12-23:** the OR-Tools routing model (scattered cars) was replaced by k-means area clustering in `DistributionService`; `Google.OrTools` removed. Depots are ignored. A limit may be exceeded by at most 2 orders and 100 kg (`MaxExtraOrders`, `MaxExtraKg`): a full car is skipped only if a car with room is at most 3 km farther (`OverflowToleranceMetres`); dbor marks over-limit cars red. What fits no car stays unassigned (`noCapacity`). All selected cars get an area (no count balancing). `carLoads[].locations` sends clients already on a car so its area grows around them. Unplaced reasons: `noLocation`, `noCapacity`. `GET api/v1/drivers` also returns `capacityKg`, `maxOrders`. The three bullets below describe the old model.

- dapi: NuGet `Google.OrTools` (Service project), `DistributionService` (`IDistributionRepo`), endpoint `POST api/v1/sharings/distribute` (same auth as the other sharing write endpoints). Input: qaimes `{key, latitude, longitude, weight}` + car guids; car weight capacity (`usr_capacity_kg`) and max orders (`usr_max_orders`) are read from the driver cards. Output per qaime: `carGuid` or `reason` (`noLocation`, `tooHeavy`, `noCapacity`) -- a suggestion only, nothing saved. No external service is called, no client names/codes are used.
- Model: capacitated vehicle routing, depot = centroid of the points, haversine distances, weight dimension (kg x 100), order-count dimension (+ mild balancing), unplaced qaimes allowed at a high penalty, time limit 3 s + 1 s per 100 qaimes (max 20 s). Cars without capacity/max orders are treated as unlimited.
- Verified with synthetic data (32 qaimes, 3 cars): capacities respected (399/400 kg, 396/400 kg, 87/100 kg and 2 of 5 orders), unplaced ones reported with reasons; 3.1 s.
- Not done yet: dbor button on the loading screen ("Distribute") + apply result into the editable car selection; when `AiAutoDistribute=1` the region-code suggestion is already skipped by the unshared list; weight fallback through unit conversion (open idea).

### 12.3 Weight rule changed + distribute button (dbor)

- **Weight of a qaime** (`LogoReadService.GetUnsharedFichesAsync`): per line `AMOUNT x (CONVFACT2 / CONVFACT1 of the line's unit) x WEIGHT of the item's MAIN unit (ITMUNITA.LINENR = 1)`, i.e. quantity converted to the main unit times the main-unit weight (conversion direction verified in the data: 1 Koli = CONVFACT2 main units). Phase 4 previously used the weight of the line's own unit row.
- **Warning:** each unshared qaime carries `missingWeightCount` and up to 5 `missingWeightItems` ("code name") for items whose main unit has no weight (counted as 0). dbor shows a warning under the load box listing the distinct items.
- **Data reality:** only 16 of 9,468 items have a main-unit weight (891 have a weight on some unit), so with the current data almost every qaime shows this warning and weights come out 0. Main-unit weights must be filled in Logo (or the rule revisited).
- **Distribute button** (dbor sharing editor): sends the unassigned, movable fiches (key, lat, lng, weight) and the cars with their current load (kg, orders) to `POST api/v1/sharings/distribute`; the server subtracts the load from each car's capacity/max orders; the suggestion fills the car assignment (editable), unplaced ones stay unassigned with reasons shown. Nothing is saved until the user saves the sharing. Strings in az/en/ru.

### 12.4 Weight rule changed again (supersedes the weight/warning rule of 12.3)

- **Weight of a qaime line = `AMOUNT x ITMUNITA.WEIGHT` of the unit selected on the line** (`UNITLINEREF = UOMREF`), no unit conversion. A missing/0 weight of the selected unit counts as 0 and raises the warning "weight is not entered for the unit selected on the qaime" (`missingWeightCount` / `missingWeightItems`, shown by dbor under the load box, az/en/ru).
- Checked on pending qaimes: weights are now filled (e.g. 3530 kg, 3461 kg, 175 kg) and none of the checked qaimes triggers the warning. The "Distribute" button is unchanged.

## 13. Phase 10: what Mikro does on "complete" and what the LObject API must offer

**Mikro today** (`SaveFiche` -> per sales fiche, in one batch): (1) `sp_MPlusDeliveryInsertInvoiceHeader` creates the invoice header (CARI_HESAP_HAREKETLERI, evrak_tip 63) and links the dispatch lines to it (`sth_fat_recid_recno`); (2) per line `sp_MPlusDeliveryUpdateDeleteLine(line no, item, amount, deliveredAmount, ...)`: if delivered < amount -> a **transfer line** (sth_evraktip 2, from the line's `sth_cikis_depo_no` to the driver warehouse) for the shortfall; delivered = 0 -> the dispatch line is **deleted**; otherwise quantity, amount, discounts, VAT, costs are **scaled by delivered/amount**; (3) `sp_MPlusDeliveryUpdateHeader` re-sums the invoice header (total, discounts, VAT, document no) from the lines. Returns (type 0) skip this and insert return lines (phase 12). Everything is direct SQL on the Mikro DB.

**Logo structure** (checked on `BKSF120265376`): each material line (`LINETYPE 0`) is followed by its discount line (`LINETYPE 2`, `PARENTLNREF` = the material line's `LOGICALREF`, amount 0); line numbers 1,2,3,... Prices/discounts live on the lines, so changing a quantity must let **Logo recalculate** the line, its discount line and the totals (decision 4 of section 12.1) -- we must not scale values ourselves.

**Operations needed from the LObject API** (to send to its author; all writes carry a mandatory `Idempotency-Key`, see section 8):
1. **Complete delivery** (preferred, one atomic call per qaime): input = qaime (`STFICHE.LOGICALREF` or `FICHENO` + TRCODE), driver warehouse, list of lines `{lineRef (STLINE.LOGICALREF), deliveredAmount}`. The API: sets delivered quantities (0 = delete the line together with its discount line; otherwise change the amount and let Logo recalculate), converts the qaime into a sales invoice (own series number from phase 8, kind `I`), and writes one transfer slip (TRCODE 25, own number kind `T`) for the shortfalls from each line's `SOURCEINDEX` warehouse to the driver warehouse (nothing when both are the same). Output: invoice `LOGICALREF`/`FICHENO`, transfer `FICHENO` or none, per-line result. All or nothing.
2. **Cancel qaime** (full cancel): cancels the dispatch and writes the transfer of all its quantities to the driver warehouse (same rule). Output: transfer `FICHENO` or none.
3. **Return dispatch** (phase 12) and **warehouse transfer** (phase 13) as separate operations.
4. Errors: a machine-readable code (not found, already invoiced, insufficient stock, locked by another Logo user, validation) with a message; retrying with the same `Idempotency-Key` returns the first result.

**What our side must send / change** (when the API exists): `PointFicheGet` currently carries `LineNo` (= `STFICHELNNO`); the API needs the line's `LOGICALREF` -> expose it to mobile (e.g. in a new field; for return lines `OrderRecNo` already carries it). The existing "no invoice yet" check (phase 9) runs before the call; the numbering lock of phase 8 wraps number allocation if our side allocates the numbers.

**Open questions for the LObject author:** can one call do all of operation 1 atomically; does LObject recalculate discount/promotion lines on amount change; how are stock shortages and locked records reported; does it need our document numbers or does it number by itself (we want our own series).

## 14. LObjectServices verified on the live server (2026-12-22, firm 100, period 13)

Decisions: transfer (materialSlip) fields follow the proven `InsertMove` method; full cancel must be tested (changing LObjectServices is allowed); returns are invoiced too.

Verified with test dispatch 289277:
- `batch` is atomic: line update succeeded, a failing second operation rolled it back.
- Complete delivery = one batch: (0) `update salesDispatch`, line selected by `match {INTERNAL_REFERENCE: STLINE ref}`; (1) `invoiceDispatch` with our number; (2) `insert materialSlip` for the shortfall.
- Result: invoice `MPPI00000001` (salesInvoice ref 262562), transfer `MPPT00000001` (ref 289463, 1010 -> 2133). Logo recalculated line and document discounts itself.
- materialSlip fields used: `GROUP`=3, `TYPE`=25, `NUMBER`, `DATE` (dd.MM.yyyy), `TIME {$time}`, `DOC_NUMBER`, `SOURCE_WH`, `DEST_WH`, `SOURCE_DIVISION_NR`, `DEST_DIVISION_NR`; line: `LINE_TYPE`=0, `ITEM_CODE`, `QUANTITY`, `PRICE`, `UNIT_CODE`, `UNIT_CONV1/2/8`, `SOURCEINDEX`, `DESTINDEX`.
- LObjectServices bug fixed: DataFields must be re-read after `Read` (a cached reference gave E_UNEXPECTED on every PATCH).

Still to test: full cancel, return invoicing (need one more sales dispatch and one return dispatch), removing a line (qty 0 with its discount line).

## 15. Complete delivery implemented in dapi (2026-12-22)

`LogoDeliveryService` + `LObjectClient`, called by `LocationPoints/SaveFiche` when Logo is active. Status 3 on a sales fiche = one batch (quantities, invoice, transfer per source warehouse); status 5 = our DB only; an already invoiced qaime only gets the status. Lines are matched by `STFICHELNNO` -> `STLINE.LOGICALREF` = XML `INTERNAL_REFERENCE` (checked read-only on dispatch 287702).

Not done: full cancel (status 4) and return fiches answer 409; line deletion (delivered 0) is coded but untested; no end-to-end run from the phone yet. Note: the mobile request timeout is 30 s.

## 16. Warehouse transfer on Logo (phase 13, 2026-12-22)

`car-stock/transfers` now writes a materialSlip through LObjectServices when Logo is active (`LogoTransfer`); the Mikro path is unchanged. Destination warehouses come from `L_CAPIWHOUSE`, lines use the item's main unit, no price is sent. The idempotency key is committed before the call and released only when Logo surely saved nothing. Live check 2026-12-22: the same request shape created `MPPT00000002` (ref 289547, 0.25 KG, 2133 -> 1010); Logo filled the unit factors (1/1) and left price and totals empty. The dbor screen itself is not tested end to end (the local Logo copy has no `STINVTOT` rows).

## 17. Full cancel verified on the live server (2026-12-22)

`PATCH salesDispatch/{ref}` with `{"fields":{"CANCELLED":1},"options":{"fillAccCodes":false,"reCalculate":false}}` cancels the qaime: header and all lines read back `CANCELLED=1` (tested on 289277). No LObjectServices change is needed. Stock effect to be confirmed in the Logo UI. Returns are not to be run for now (customer request).

Implemented in `LogoDeliveryService.CancelAsync` (status 4, or status 3 with nothing delivered): one batch = `CANCELLED=1` + transfer of all goods to the car warehouse; an invoiced qaime is refused, an already cancelled one only gets the status. Not run end to end; cancel inside a batch is not live-tested yet.

## 18. Logo numbering option (2026-12-22)

If the Logo document series in dbor settings is empty or `~`, dapi sends number `~` and Logo numbers the invoice and transfer slips itself. Built, not live-tested.

## 19. Logo reads moved to stored procedures (2026-12-23)

The open SQL in C# described above now lives in `sp_Logo*` procedures (section 9 of `docs/sql/00_full_upgrade.sql`); change queries there. The script was run on the local DB. The old `OPTION (HASH JOIN)` made the Logo sharing report always fail; it is removed. Not tested end to end.
