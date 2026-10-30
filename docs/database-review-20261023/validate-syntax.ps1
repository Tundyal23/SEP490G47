$ErrorActionPreference = 'Stop'
$reviewParserPath = 'C:\Program Files\Microsoft SQL Server Management Studio 22\Release\Common7\IDE\Extensions\Application\Microsoft.SqlServer.TransactSql.ScriptDom.dll'
Add-Type -Path $reviewParserPath
function Get-ReviewInventory($reviewAst) {
    $reviewCounts = @{Tables=0;Columns=0;PrimaryKeys=0;UniqueConstraints=0;ForeignKeys=0;Checks=0;Defaults=0;Indexes=0}
    $reviewStack = [System.Collections.Generic.Stack[object]]::new()
    $reviewStack.Push($reviewAst)
    while ($reviewStack.Count -gt 0) {
        $reviewNode = $reviewStack.Pop()
        switch ($reviewNode.GetType().Name) {
            'CreateTableStatement' {$reviewCounts.Tables++;$reviewCounts.Columns+=$reviewNode.Definition.ColumnDefinitions.Count}
            'UniqueConstraintDefinition' {if($reviewNode.IsPrimaryKey){$reviewCounts.PrimaryKeys++}else{$reviewCounts.UniqueConstraints++}}
            'ForeignKeyConstraintDefinition' {$reviewCounts.ForeignKeys++}
            'CheckConstraintDefinition' {$reviewCounts.Checks++}
            'DefaultConstraintDefinition' {$reviewCounts.Defaults++}
            'CreateIndexStatement' {$reviewCounts.Indexes++}
        }
        foreach ($reviewProperty in $reviewNode.PSObject.Properties) {
            if ($reviewProperty.Name -eq 'ScriptTokenStream') {continue}
            $reviewValue = $reviewProperty.Value
            if ($reviewValue -is [Microsoft.SqlServer.TransactSql.ScriptDom.TSqlFragment]) {$reviewStack.Push($reviewValue)}
            elseif ($reviewValue -is [System.Collections.IList]) {
                foreach ($reviewChild in $reviewValue) {
                    if($reviewChild -is [Microsoft.SqlServer.TransactSql.ScriptDom.TSqlFragment]) {$reviewStack.Push($reviewChild)}
                }
            }
        }
    }
    return $reviewCounts
}
$reviewParser = [Microsoft.SqlServer.TransactSql.ScriptDom.TSql160Parser]::new($true)
$reviewFiles = @(
    'C:\Users\Admin\Downloads\DBSQL22102026.sql',
    (Join-Path $PSScriptRoot 'Database_Migration_Safe.sql'),
    (Join-Path $PSScriptRoot 'Database_Verify.sql'),
    (Join-Path $PSScriptRoot 'Live_Inspection_ReadOnly.sql'),
    (Join-Path $PSScriptRoot 'Live_Data_Profile_ReadOnly.sql')
)
$reviewResults = foreach ($reviewFile in $reviewFiles) {
    $reviewErrors = [System.Collections.Generic.List[Microsoft.SqlServer.TransactSql.ScriptDom.ParseError]]::new()
    $reviewReader = [System.IO.StringReader]::new([System.IO.File]::ReadAllText($reviewFile))
    $reviewAst = $reviewParser.Parse($reviewReader, [ref] $reviewErrors)
    $reviewReader.Dispose()
    [PSCustomObject]@{File=[System.IO.Path]::GetFileName($reviewFile); Errors=@($reviewErrors | ForEach-Object { @{Line=$_.Line;Column=$_.Column;Message=$_.Message} }); BatchCount=$reviewAst.Batches.Count; Inventory=(Get-ReviewInventory $reviewAst)}
}
$reviewResults | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'syntax-validation.json') -Encoding utf8
$reviewResults | Format-List
if (@($reviewResults | Where-Object {$_.Errors.Count -gt 0}).Count -gt 0) { exit 1 }
