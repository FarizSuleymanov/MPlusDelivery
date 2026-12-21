/* Logo Tiger: user workplaces (Logo division numbers, -1 = all) and driver vehicle capacity.
   Idempotent. Part of 00_full_upgrade.sql (section 7). */
PRINT '== 7. UserWorkplaces + driver capacity ==';
GO
IF OBJECT_ID('dbo.UserWorkplaces','U') IS NULL
    CREATE TABLE dbo.UserWorkplaces(
        uwp_user_guid uniqueidentifier NOT NULL,
        uwp_workplace int              NOT NULL, -- Logo L_CAPIDIV.NR; -1 = all workplaces
        CONSTRAINT PK_UserWorkplaces PRIMARY KEY (uwp_user_guid, uwp_workplace)
    );
GO
IF COL_LENGTH('dbo.Users','usr_capacity_kg') IS NULL ALTER TABLE dbo.Users ADD usr_capacity_kg decimal(10,2) NULL; -- vehicle mass capacity, kg
IF COL_LENGTH('dbo.Users','usr_max_orders')  IS NULL ALTER TABLE dbo.Users ADD usr_max_orders  int           NULL; -- max deliveries (qaime count) per run
GO
