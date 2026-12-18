# CLAUDE.md

## Projects

| Short name | Path | Stack | Notes |
|---|---|---|---|
| **dapp** (main) | `D:\MyProjects\Flutter\MPlusDelivery` | Flutter | Single project that currently contains both mobile and web targets. In the future the web side will be rewritten in React (see dbor); dapp will keep **only the mobile side**. |
| **dapi** | `D:\MyProjects\C#\API\mplus_delivery` | .NET Core API | Backend API. MS SQL connection string lives in dapi `appsettings`. |
| **dbor** | `D:\MyProjects\ReactCore\MplusDeliveryBackofficeReact` | React | Future BackOffice web app. Currently empty. |

## General Rules

1. **Token economy**: use tokens as sparingly as possible. Read only what is needed; prefer targeted search over reading whole files.
2. **Use subagents** for broad searches, multi-file reading and independent parallel work, so the main context stays small.
3. **Language**: talk to the user in **Azerbaijani**. Write all `.md` files in **English**.
4. **Discuss before acting**: on every prompt, first analyze precisely, then tell the user what you understood and ask open questions. Start work only after getting full answers. Never invent facts or guess about things you do not understand; discuss them first.
5. **Database**: the MS SQL connection is in dapi `appsettings`. Connect and analyze the database when needed.
6. **SQL scripts**: never execute directly. Show the script to the user first and run it only after an explicit OK.
7. **Markdown files location**: keep all `.md` files in the dapp project folder. Except `CLAUDE.md` (project root), all other `.md` files go under `docs/`.
8. **Memory**: `docs/memory.md` is the index only. Details are split into small files under `docs/memory/` so no file grows large. Record needed information there and keep files short.
9. **Plans**: `docs/PlanFordbor.md` is reserved for the dbor (React BackOffice) plan. Leave it empty until the analysis is done and the plan is agreed with the user.
