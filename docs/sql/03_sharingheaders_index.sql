/* 03_sharingheaders_index.sql - approved by user (2026-12-19). Index for date/code lookups in sharing list and report. */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_SharingHeaders_date_code' AND object_id=OBJECT_ID('dbo.SharingHeaders'))
    CREATE NONCLUSTERED INDEX IX_SharingHeaders_date_code ON dbo.SharingHeaders(shh_date) INCLUDE (shh_code, shh_description);
