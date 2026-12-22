# LObjectServices plan (generic Logo LObjects web service)

Path: `D:\MyProjects\C#\API\LObjectServices`. We write it ourselves (decided 2026-12-22). General purpose: used by dapi and other projects, not Delivery-specific.

## Decisions

- LObjects **2.98** (`UnityObjects` COM server, 32-bit, out-of-process). Interop is generated from `LOBJECTS.exe` by `tools/generate-interop.ps1`.
- .NET 10, ASP.NET Core, Windows only, runs on the Logo server.
- **Firm and period** are request parameters (period 0 = the firm's working period).
- **One Logo user**: all LObjects calls run one at a time on a single STA thread.
- Callers: several projects, each with its own API key (`X-Api-Key`, HTTPS only).
- No `Idempotency-Key` (removed on user request, 2026-12-22): a repeated write creates a second document; callers must check before retrying.
- Three layers: generic CRUD, batch (one transaction), special operations.

## API

Base: `/api/v1/firms/{firm}/periods/{period}`. `{type}` = LObjects `DataObjectType` without `do` (e.g. `salesDispatch`, `materialSlip`, `accountsRP`).

| Method | Route | Purpose |
|---|---|---|
| POST | `/objects/{type}` | insert |
| GET | `/objects/{type}/{ref}` | read (XML export) |
| PATCH | `/objects/{type}/{ref}` | change fields; add / update / delete lines |
| DELETE | `/objects/{type}/{ref}` | delete |
| GET | `/api/v1/types` | list of types |
| GET | `/health` | liveness (no Logo login) |

Body (POST / PATCH). Field names are Logo XML tags:

```json
{
  "fields": { "NUMBER": "~", "DATE": "2026-12-22", "TIME": { "$time": "14:30:00" } },
  "lines": { "TRANSACTIONS": [ { "fields": { "MASTER_CODE": "A1", "QUANTITY": 2 } } ] },
  "options": { "fillAccCodes": true, "reCalculate": true, "applyCampaign": false }
}
```

In PATCH each line has `op`: `add` (default), `update`, `delete`. `update`/`delete` select the line with `index` (0-based) or `match` (field = value pairs, must hit exactly one line).

Errors (ProblemDetails): 400 bad request, 401 key, 404 not found, 422 Logo validation, 502 Logo connection, 503 queue busy.

Special operations (same base):

| Method | Route | Body |
|---|---|---|
| POST | `/dispatches/{ref}/invoice` | `number`, `date`, `docNumber`, `specialCode`, `authCode`, `notes[4]`, `checkRights` |
| POST | `/orders/{ref}/ship` | `ficheType`, `document` (same fields) |
| POST | `/invoices/{ref}/cancel` | - |
| POST | `/invoices/{ref}/undo` | - |

Batch (same base): `POST /batch` with `operations[]` = `{action, type, ref, data, document, ficheType}`; `action` = insert, update, delete, invoiceDispatch, shipOrder; `ref` may be `"$0"` (result of an earlier operation); max 50. All in one SQL transaction. Cancel / undo invoice are not allowed (LObjects gives no transaction control there).

## Phases

| # | Phase | Status |
|---|---|---|
| 1 | Skeleton, auth, queue, session, generic CRUD; checked with a fake Logo | **done**; the user reports the API worked on the real server |
| 2 | Verify on a real Logo 2.98 server (login, firm/period, XML export, new ref after Post, each needed type) | in progress: salesDispatch read/update, invoiceDispatch, materialSlip insert, batch atomicity verified 2026-12-22 |
| 3 | Special operations: dispatch to invoice (`DispatchBilling`, one dispatch), `CancelInvoice`, `UndoInvoice`, `OrderShipping` | **done in code** (fake-tested only; verify `ficheType` and cancel/undo meaning on real Logo) |
| 4 | Batch endpoint: several operations in one transaction (`OpenTrans=false` + SQL transaction via `IQuery`); must be proven on real Logo | **done in code** (fake-tested only; atomicity NOT proven on real Logo) |

## Run

- Credentials and API keys go into `appsettings.Local.json` (not committed; see `appsettings.Local.example.json`).
- Without Logo: set `ASPNETCORE_ENVIRONMENT=Development` and `Logo__UseFake=true`.
- On the Logo server: register LObjects 2.98, fill the Logo user, publish the service.

## Open points

- Test each document type and special operation on the Logo server.
- Batch: before relying on it, run a batch whose second operation fails and check in Logo that the first left nothing.
- Hosting: Windows service or IIS; the account needs COM rights to start LObjects.
- If other LObjects applications run on the same server, check `Logo:KillProcessOnDisconnect`.
