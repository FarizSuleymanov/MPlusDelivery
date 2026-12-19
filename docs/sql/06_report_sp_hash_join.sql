-- 06_report_sp_hash_join.sql
-- Problem: sp_getSharingReport takes ~30 s for a 30-day range (9.8M logical reads) because the optimizer
--          picks a bad nested-loop plan for the second UNION branch (12 joins + DISTINCT).
-- Fix:     append OPTION (HASH JOIN) to the dynamic query. Same query, same rows (measured: 7839 rows
--          in 1.4 s vs 30 s for 2025-11-01..2025-11-30). No logic or output change.
-- Method:  the procedure is altered from its CURRENT definition, so nothing else is retyped.
-- Rollback: ALTER the procedure again and remove "+ N' OPTION (HASH JOIN)'" from the EXECUTE line.
-- Run once on MPlusDelivery1 (single batch; no GO inside).
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_getSharingReport'));
IF @d IS NULL OR CHARINDEX(N'OPTION (HASH JOIN)', @d) > 0 OR CHARINDEX(N'EXECUTE sp_executesql @query;', @d) = 0
    THROW 50000, 'Procedure not found, already patched, or unexpected body - nothing changed.', 1;
SET @d = STUFF(@d, CHARINDEX(N'CREATE PROCEDURE', @d), LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
SET @d = REPLACE(@d, N'EXECUTE sp_executesql @query;', N'SET @query = @query + N'' OPTION (HASH JOIN)'';' + CHAR(13) + CHAR(10) + N'    EXECUTE sp_executesql @query;');
EXEC (@d);
