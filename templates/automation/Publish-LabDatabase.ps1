param(
    [Parameter(Mandatory)][string] $Dacpac,
    [Parameter(Mandatory)][string] $ExpectedStatus
)
$ErrorActionPreference = 'Stop'
if (-not $env:SQL_CONNECTION_STRING) { throw 'Missing target connection secret.' }
Import-Module SqlServer -ErrorAction Stop
$arguments = @(
    '/Action:Publish'
    "/SourceFile:$Dacpac"
    "/TargetConnectionString:$env:SQL_CONNECTION_STRING"
    '/p:BlockOnPossibleDataLoss=True'
    '/p:DropObjectsNotInSource=False'
)
& sqlpackage @arguments
if ($LASTEXITCODE -ne 0) { throw "SqlPackage failed: $LASTEXITCODE" }
$query = @'
CREATE TABLE #result (status_text nvarchar(20), status_code tinyint);
INSERT INTO #result EXEC dbo.uspGetTicketStatusText @Status = 1;
IF (SELECT COUNT(*) FROM #result) <> 1
    THROW 50001, 'Unexpected procedure row count.', 1;
SELECT DB_NAME() AS database_name,
       dbo.ufnTicketStatusText(1) AS function_status,
       status_text,
       status_code
FROM #result;
'@
$result = Invoke-Sqlcmd -ConnectionString $env:SQL_CONNECTION_STRING -Query $query -AbortOnError -DisableVariables -DisableCommands -ErrorAction Stop
if ($result.function_status -cne $ExpectedStatus -or
    $result.status_text -cne $ExpectedStatus -or $result.status_code -ne 1) {
    throw 'Function or procedure returned an unexpected result.'
}
$result | Format-Table -AutoSize
