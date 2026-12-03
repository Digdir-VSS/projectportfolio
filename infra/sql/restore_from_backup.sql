-- Puts the data from a backup made with backup_schema.sql back into the portfolio schema.
--
-- For each table it deletes the current rows and copies the backed-up rows in, using the
-- columns both have. Columns added after the backup stay empty. Views are not changed:
-- recreate one, if needed, from the definition saved in [_view_definitions].
--
-- Runs as a dry run by default: it shows the row counts it would end up with, then rolls
-- back. Set @dry_run = 0 to keep the restore. Set @only_table to restore a single table.

SET XACT_ABORT ON;
DECLARE @dry_run BIT = 1;
DECLARE @target SYSNAME = N'portfolio';
DECLARE @backup SYSNAME = N'portfolio_backup';
DECLARE @only_table SYSNAME = NULL;   -- e.g. N'Vurdering'; NULL restores every table in the backup
DECLARE @table SYSNAME, @columns NVARCHAR(MAX), @sql NVARCHAR(MAX);

IF NOT EXISTS (SELECT 1 FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id WHERE s.name = @backup)
    THROW 50000, 'The backup schema has no tables.', 1;

BEGIN TRANSACTION;

DECLARE tables_to_restore CURSOR LOCAL FAST_FORWARD FOR
    SELECT b.name
    FROM sys.tables b JOIN sys.schemas bs ON bs.schema_id = b.schema_id
    JOIN sys.tables t ON t.name = b.name JOIN sys.schemas ts ON ts.schema_id = t.schema_id AND ts.name = @target
    WHERE bs.name = @backup AND b.name <> N'_view_definitions'
      AND (@only_table IS NULL OR b.name = @only_table)
    ORDER BY b.name;
OPEN tables_to_restore;
FETCH NEXT FROM tables_to_restore INTO @table;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT @columns = STRING_AGG(CAST(QUOTENAME(bc.name) AS NVARCHAR(MAX)), N', ')
    FROM sys.columns bc
    JOIN sys.columns tc ON tc.name = bc.name AND tc.object_id = OBJECT_ID(QUOTENAME(@target) + N'.' + QUOTENAME(@table))
    WHERE bc.object_id = OBJECT_ID(QUOTENAME(@backup) + N'.' + QUOTENAME(@table)) AND tc.is_computed = 0;

    SET @sql = N'DELETE FROM ' + QUOTENAME(@target) + N'.' + QUOTENAME(@table) + N'; '
             + N'INSERT INTO ' + QUOTENAME(@target) + N'.' + QUOTENAME(@table) + N' (' + @columns + N') '
             + N'SELECT ' + @columns + N' FROM ' + QUOTENAME(@backup) + N'.' + QUOTENAME(@table) + N';';
    EXEC sp_executesql @sql;

    SET @sql = N'SELECT N''' + @table + N''' AS table_name, '
             + N'(SELECT COUNT(*) FROM ' + QUOTENAME(@target) + N'.' + QUOTENAME(@table) + N') AS rows_after_restore, '
             + N'(SELECT COUNT(*) FROM ' + QUOTENAME(@backup) + N'.' + QUOTENAME(@table) + N') AS rows_in_backup;';
    EXEC sp_executesql @sql;

    FETCH NEXT FROM tables_to_restore INTO @table;
END
CLOSE tables_to_restore;
DEALLOCATE tables_to_restore;

IF @dry_run = 1
BEGIN
    ROLLBACK TRANSACTION;
    PRINT 'Dry run: nothing was changed. Set @dry_run = 0 to keep the restore.';
END
ELSE
BEGIN
    COMMIT TRANSACTION;
    PRINT 'Restored from the backup.';
END
