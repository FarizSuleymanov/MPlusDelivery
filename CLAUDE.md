# CLAUDE.md

## Projects

| Short name | Path | Stack | Notes |
|---|---|---|---|
| **dapp** (main) | `D:\MyProjects\Flutter\MPlusDelivery` | Flutter | Single project that currently contains both mobile and web targets. In the future the web side will be rewritten in React (see dbor); dapp will keep **only the mobile side**. |
| **dapi** | `D:\MyProjects\C#\API\mplus_delivery` | .NET Core API | Backend API. MS SQL connection string lives in dapi `appsettings`. |
| **dbor** | `D:\MyProjects\ReactCore\MplusDeliveryBackofficeReact` | React | Future BackOffice web app. Currently empty. |

## Related project: MPlus Pro 3

A related project of the same company: a sales and distribution app used by salespeople. Its own `CLAUDE.md` is in **main**.

| Short name | Path | Notes |
|---|---|---|
| **main** | `D:\MyProjects\Flutter\MplusPro3` | Flutter mobile app (MPlus Pro 3). |
| **mapi** | `D:\MyProjects\C#\API\mplus_pro3` | C# backend API of the mobile app. |
| **lapi** | `D:\MyProjects\C#\API\mplus_license` | C# license API (`reg.mplus.az`). |
| **oldBO** | `D:\MyProjects\Flutter\MPlusDepoProBackoffice` | Old backoffice (Flutter). |
| **newBO** | `D:\MyProjects\ReactCore\MPlusPro3BackofficeReact` | New backoffice (React). |

## General Rules

1. **Token economy**: use tokens as sparingly as possible. Read only what is needed; prefer targeted search over reading whole files.
2. **Use subagents** for broad searches, multi-file reading and independent parallel work, so the main context stays small.
3. **Language**: talk to the user in **Azerbaijani**. Write all `.md` files in **English**.
4. **Discuss before acting**: on every prompt, first analyze precisely, then tell the user what you understood and ask open questions. Start work only after getting full answers. Never invent facts or guess about things you do not understand; discuss them first.
5. **Database**: the MS SQL connection is in dapi `appsettings`. Connect and analyze the database when needed.
6. **SQL scripts**: read-only `SELECT` queries (including `INFORMATION_SCHEMA`/system catalog reads) for analysis may be run freely without showing them first. Any script that changes data or schema (INSERT, UPDATE, DELETE, DDL, EXEC of procedures that modify data) must never be executed directly: show it to the user first and run it only after an explicit OK.
7. **Markdown files location**: keep all `.md` files in the dapp project folder. Except `CLAUDE.md` (project root), all other `.md` files go under `docs/`.
8. **Memory**: `docs/memory.md` is the index only. Details are split into small files under `docs/memory/` so no file grows large. Record needed information there and keep files short.
9. **Plans**: `docs/PlanFordbor.md` is reserved for the dbor (React BackOffice) plan. Leave it empty until the analysis is done and the plan is agreed with the user.
10. **Database upgrade script**: `docs/sql/00_full_upgrade.sql` contains ALL database changes made for dbor/dapi v1 in one idempotent script (new columns, tables, indexes, trigger, procedures). Running it on a server with the old version brings the DB to the current version. Every new schema/procedure change must also be added there (keep it idempotent). `docs/sql/full_install.sql` installs a new empty database; add every change there too. `02_test_user.sql` and `05_test_admin.sql` are local test helpers and are not committed.
11. **Status**: dbor (React BackOffice) is finished and deployed. Open tasks live in `docs/RemainingWork.md`.
