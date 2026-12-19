/*
  07_drop_unused_legacy.sql
  Drops database objects that were only used by the legacy dapi controllers removed in the
  "dapi cleanup" (Users, Sharings, CarStock, Fiche controllers; Permissions.Get/Set; Settings.Set).

  NOT executed automatically. Review, take a backup, then run once.

  Safety: an object is dropped only if NO other object outside this drop list still references it
  (sys.sql_expression_dependencies). If something still depends on it, the object is skipped and a
  message is printed. Re-running is safe (idempotent).

  Objects that are STILL used by dapi and must NOT be dropped:
    sp_getSharingReport, sp_getUnsharedFiches, fn_SharingGetNewCode, sp_CheckAndUpdateStatusDeliveredSharedLine,
    sp_MPlusDeliveryInsertTransfer, sp_getCarStock, sp_getPointFiches, sp_updatePointStatus, sp_ErpGetWarehouses,
    fn_getActivePoints, fn_getPassivePoints, fn_getOrderReport, fn_MikroGetParameters, fn_CheckPermissionForRouteOrder,
    sp_MPlusDelivery* (Mikro side).
*/
SET NOCOUNT ON;

DECLARE @Drop TABLE (Name sysname NOT NULL PRIMARY KEY);
INSERT INTO @Drop (Name) VALUES
    (N'sp_changeUserPassword'),
    (N'sp_UserInsertUpdate'),
    (N'sp_UserDelete'),
    (N'sp_SharingHeadersInsertUpdate'),
    (N'sp_SharingDelete'),
    (N'sp_SharingLinesInsert'),
    (N'fn_getSharingLines'),
    (N'fn_GetRegistrationDataForUser'),
    (N'fn_GetRegistrationDataForSharing'),
    (N'fn_getUserPermissions');

DECLARE @name sysname, @id int, @type char(2), @sql nvarchar(400), @blockers nvarchar(max);

DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT d.Name, o.object_id, o.type
    FROM @Drop d
    JOIN sys.objects o ON o.schema_id = SCHEMA_ID(N'dbo') AND o.name = d.Name;

OPEN c;
FETCH NEXT FROM c INTO @name, @id, @type;
WHILE @@FETCH_STATUS = 0
BEGIN
    -- Objects outside the drop list that reference this one.
    SELECT @blockers = STRING_AGG(OBJECT_NAME(e.referencing_id), N', ')
    FROM sys.sql_expression_dependencies e
    WHERE e.referenced_id = @id
      AND OBJECT_NAME(e.referencing_id) NOT IN (SELECT Name FROM @Drop);

    IF @blockers IS NOT NULL
    BEGIN
        PRINT N'SKIPPED  dbo.' + @name + N' - still referenced by: ' + @blockers;
    END
    ELSE
    BEGIN
        SET @sql = CASE
            WHEN @type IN ('P', 'PC')                  THEN N'DROP PROCEDURE [dbo].' + QUOTENAME(@name)
            WHEN @type IN ('FN', 'IF', 'TF', 'FS', 'FT') THEN N'DROP FUNCTION [dbo].' + QUOTENAME(@name)
            ELSE NULL END;
        IF @sql IS NULL
            PRINT N'SKIPPED  dbo.' + @name + N' - unexpected object type ' + @type;
        ELSE
        BEGIN
            EXEC sys.sp_executesql @sql;
            PRINT N'DROPPED  dbo.' + @name;
        END
    END
    SET @blockers = NULL;
    FETCH NEXT FROM c INTO @name, @id, @type;
END
CLOSE c;
DEALLOCATE c;

-- Objects of the list that do not exist (already dropped) are silently ignored.
