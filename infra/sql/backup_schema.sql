-- Copies every table in the portfolio schema, with its data, into a backup schema,
-- and saves the definition of each view there too.
--
-- The copies have the same columns and data, but no keys or indexes: they are for getting
-- data back, not for running the app against. Run it while nobody is saving in the app,
-- so all tables are copied at the same point.
--
-- Everything happens in one transaction: if any copy fails, nothing is left behind.
-- The script stops if the backup schema already holds tables, so it never overwrites a backup.

SET XACT_ABORT ON;
DECLARE @source SYSNAME = N'portfolio';
DECLARE @backup SYSNAME = N'portfolio_backup';   -- e.g. N'portfolio_backup_20261203' to keep several
DECLARE @table SYSNAME, @sql NVARCHAR(MAX);

IF EXISTS (SELECT 1 FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id WHERE s.name = @backup)
    THROW 50000, 'The backup schema already holds tables. Choose another name, or drop the old backup first.', 1;

BEGIN TRANSACTION;

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = @backup)
BEGIN
    SET @sql = N'CREATE SCHEMA ' + QUOTENAME(@backup) + N';';
    EXEC sp_executesql @sql;
END

-- Tables: a full copy of each
DECLARE tables_to_copy CURSOR LOCAL FAST_FORWARD FOR
    SELECT t.name FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = @source ORDER BY t.name;
OPEN tables_to_copy;
FETCH NEXT FROM tables_to_copy INTO @table;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'SELECT * INTO ' + QUOTENAME(@backup) + N'.' + QUOTENAME(@table)
             + N' FROM ' + QUOTENAME(@source) + N'.' + QUOTENAME(@table) + N';';
    EXEC sp_executesql @sql;
    FETCH NEXT FROM tables_to_copy INTO @table;
END
CLOSE tables_to_copy;
DEALLOCATE tables_to_copy;

-- Views: their definitions, so they can be recreated exactly
SET @sql = N'CREATE TABLE ' + QUOTENAME(@backup) + N'.[_view_definitions] '
         + N'(view_name SYSNAME, definition NVARCHAR(MAX), backed_up_at DATETIME2);';
EXEC sp_executesql @sql;
SET @sql = N'INSERT INTO ' + QUOTENAME(@backup) + N'.[_view_definitions] (view_name, definition, backed_up_at) '
         + N'SELECT v.name, m.definition, SYSUTCDATETIME() FROM sys.views v '
         + N'JOIN sys.schemas s ON s.schema_id = v.schema_id JOIN sys.sql_modules m ON m.object_id = v.object_id '
         + N'WHERE s.name = @source;';
EXEC sp_executesql @sql, N'@source SYSNAME', @source = @source;

COMMIT TRANSACTION;

-- Check: every table should show the same number of rows in both columns
SELECT @sql = STRING_AGG(CAST(
           N'SELECT N''' + t.name + N''' AS table_name, '
         + N'(SELECT COUNT(*) FROM ' + QUOTENAME(@source) + N'.' + QUOTENAME(t.name) + N') AS rows_original, '
         + N'(SELECT COUNT(*) FROM ' + QUOTENAME(@backup) + N'.' + QUOTENAME(t.name) + N') AS rows_backup'
       AS NVARCHAR(MAX)), N' UNION ALL ') WITHIN GROUP (ORDER BY t.name)
FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
WHERE s.name = @source;
EXEC sp_executesql @sql;

SET @sql = N'SELECT view_name, backed_up_at FROM ' + QUOTENAME(@backup) + N'.[_view_definitions];';
EXEC sp_executesql @sql;
