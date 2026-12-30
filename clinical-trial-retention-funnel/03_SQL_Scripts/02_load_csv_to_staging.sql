/* =====================================================================
   02_load_csv_to_staging.sql
   Purpose : Load the five CSV files from notebook 04 into the staging tables
   Edit    : @folder (must end with a backslash)
   Note    : BULK INSERT reads the file from the SQL Server machine, using the SQL Server service account.
             "Operating system error code 5 (Access is denied)" -> copy the CSVs to a folder the service account can read
             (for example C:\SQLData\AACT\) and change @folder.
             If your SQL Server is older than 2017, use SSMS: right-click database > Tasks > Import Flat File instead.
   ===================================================================== */
USE AACT_Funnel;
GO
DECLARE @folder NVARCHAR(400) = N'D:\AACT_Clinical_Trial_Project\02_Processed_Data\final\';
DECLARE @sql NVARCHAR(MAX), @t SYSNAME;

DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM (VALUES (N'dim_reason_category'), (N'dim_reason_mapping'), (N'dim_trial'),
                             (N'fact_group_flow'), (N'fact_dropout_reason')) v(name);
OPEN c;
FETCH NEXT FROM c INTO @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'TRUNCATE TABLE stg.' + QUOTENAME(@t) + N'; '
             + N'BULK INSERT stg.' + QUOTENAME(@t) + N' FROM ''' + @folder + @t + N'.csv'' '
             + N'WITH (FORMAT = ''CSV'', FIRSTROW = 2, FIELDQUOTE = ''"'', CODEPAGE = ''65001'', TABLOCK);';
    PRINT @sql;
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM c INTO @t;
END
CLOSE c;
DEALLOCATE c;
GO

/* Clean text: remove a trailing carriage return left by CRLF line endings, trim, empty text -> NULL */
DECLARE @u NVARCHAR(MAX) = N'';
SELECT @u += N'UPDATE stg.' + QUOTENAME(t.name) + N' SET ' + QUOTENAME(c.name)
           + N' = NULLIF(LTRIM(RTRIM(REPLACE(' + QUOTENAME(c.name) + N', CHAR(13), N''''))), N'''');' + CHAR(10)
FROM sys.tables t
JOIN sys.schemas s ON s.schema_id = t.schema_id AND s.name = N'stg'
JOIN sys.columns c ON c.object_id = t.object_id;
EXEC sys.sp_executesql @u;
GO

/* Row counts must match the notebook output */
SELECT 'dim_reason_category' AS staging_table, COUNT(*) AS rows_loaded, 13    AS expected_rows FROM stg.dim_reason_category
UNION ALL SELECT 'dim_reason_mapping',        COUNT(*), 782   FROM stg.dim_reason_mapping
UNION ALL SELECT 'dim_trial',                 COUNT(*), 1493  FROM stg.dim_trial
UNION ALL SELECT 'fact_group_flow',           COUNT(*), 4021  FROM stg.fact_group_flow
UNION ALL SELECT 'fact_dropout_reason',       COUNT(*), 10048 FROM stg.fact_dropout_reason;
GO
