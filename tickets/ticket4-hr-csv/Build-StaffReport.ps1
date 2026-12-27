<#
.SYNOPSIS
Cleans the HR staff export and builds a report by department.
.DESCRIPTION
Removes duplicates by email, normalises names, department names and dates,
flags records with empty required fields, impossible dates or bad salaries.
Stops with exit code 1 if the file is missing, empty or has missing columns.
Flagged rows stay in the output with Status = CHECK, they are never dropped.
.PARAMETER InputPath
Path to the source CSV (UTF-8).
.PARAMETER OutputDir
Directory for staff-clean.csv and staff-report.html. Created if missing.
.EXAMPLE
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
#>
param(
    [Parameter(Mandatory)][string]$InputPath,
    [Parameter(Mandatory)][string]$OutputDir
)

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    Write-Host "ERROR: Input file not found: $InputPath"
    exit 1
}

# "  ERLAN   KASSYMOV " -> "Erlan Kassymov"
function Format-Name([string]$Text) {
    $t = ($Text -replace '\s+', ' ').Trim().ToLowerInvariant()
    (Get-Culture).TextInfo.ToTitleCase($t)
}

# "I.T.", "it ", "Information Technology" -> "IT"
function Format-Department([string]$Text) {
    switch ($Text.Trim().ToLowerInvariant()) {
        'it'                     { 'IT' }
        'i.t.'                   { 'IT' }
        'information technology' { 'IT' }
        'hr'                     { 'HR' }
        'human resources'        { 'HR' }
        'fin'                    { 'Finance' }
        'finance'                { 'Finance' }
        'ops'                    { 'Operations' }
        'operations'             { 'Operations' }
        'sales'                  { 'Sales' }
        default                  { $Text.Trim() }
    }
}

# Dates with slashes are month/day/year: the file has 8/19/2024
function Format-Date([string]$Text) {
    $formats = [string[]]('yyyy-MM-dd', 'dd.MM.yyyy', 'M/d/yyyy')
    $date = [datetime]::MinValue
    $ok = [datetime]::TryParseExact($Text.Trim(), $formats,
        [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None, [ref]$date)
    if ($ok) { $date.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture) } else { '' }
}

# 3710000 -> "3 710 000"
function Format-Money($Number) {
    ([long]$Number).ToString('#,0', [Globalization.CultureInfo]::InvariantCulture).Replace(',', ' ')
}

$known = 'IT', 'HR', 'Finance', 'Operations', 'Sales'
$raw = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)

# Stop if the file is empty or a column is missing
if ($raw.Count -eq 0) {
    Write-Host "ERROR: The input file has no rows: $InputPath"
    exit 1
}
$required = 'EmployeeID', 'FullName', 'Email', 'Department', 'Position', 'HireDate', 'Salary'
$missing = @($required | Where-Object { $_ -notin $raw[0].PSObject.Properties.Name })
if ($missing) {
    Write-Host "ERROR: Missing columns: $($missing -join ', '). Check the column names and that the separator is a comma."
    exit 1
}

$seen = @{}
$duplicates = 0

$clean = foreach ($row in $raw) {
    $email = "$($row.Email)".Trim().ToLowerInvariant()
    if ($email -and $seen.ContainsKey($email)) { $duplicates++; continue }
    if ($email) { $seen[$email] = $true }

    $name = Format-Name $row.FullName
    $dept = Format-Department $row.Department
    $date = Format-Date $row.HireDate
    $salary = "$($row.Salary)".Trim()

    $issues = @()
    if (-not $name)  { $issues += 'name is empty' }
    if (-not $email) { $issues += 'email is empty' }
    if (-not $dept)  { $issues += 'department is empty' }
    elseif ($dept -notin $known) { $issues += "unknown department '$dept'" }
    if (-not $date)  { $issues += "bad hire date '$($row.HireDate)'" }
    if ($salary -notmatch '^\d+$') { $issues += "bad salary '$salary'" }
    if ($email -like 'test@*') { $issues += 'looks like a test record' }

    [pscustomobject]@{
        EmployeeID = $row.EmployeeID
        FullName   = $name
        Email      = $email
        Department = $dept
        Position   = "$($row.Position)".Trim()
        HireDate   = $date
        Salary     = $salary
        Status     = if ($issues) { 'CHECK' } else { 'OK' }
        Issue      = $issues -join '; '
    }
}
$clean = @($clean | Sort-Object Department, FullName)
$flagged = @($clean | Where-Object Status -eq 'CHECK')

$outDir = (New-Item -ItemType Directory -Path $OutputDir -Force).FullName
$utf8 = New-Object Text.UTF8Encoding $true
$csvPath = Join-Path $outDir 'staff-clean.csv'
$htmlPath = Join-Path $outDir 'staff-report.html'
[IO.File]::WriteAllLines($csvPath, [string[]]($clean | ConvertTo-Csv -NoTypeInformation), $utf8)

# HTML report: totals first, then one table per department, then rows to check
$css = '<meta charset="utf-8"><title>Staff report</title><style>body{font-family:Segoe UI,Arial;margin:30px}table{border-collapse:collapse;margin-bottom:25px}th,td{border:1px solid #ccc;padding:5px 10px;text-align:left}th{background:#eee}</style>'
$ok = @($clean | Where-Object Status -eq 'OK')
$groups = @($ok | Group-Object Department)
$body = @('<h1>Staff report by department</h1>')
$totals = @(foreach ($g in $groups) {
    [pscustomobject]@{
        Department  = $g.Name
        Employees   = $g.Count
        TotalSalary = Format-Money ($g.Group | Measure-Object Salary -Sum).Sum
    }
})
$totals += [pscustomobject]@{
    Department  = 'TOTAL'
    Employees   = $ok.Count
    TotalSalary = Format-Money ($ok | Measure-Object Salary -Sum).Sum
}
$body += $totals | ConvertTo-Html -Fragment
foreach ($g in $groups) {
    $body += "<h2>$($g.Name) ($($g.Count))</h2>"
    $body += $g.Group | Select-Object EmployeeID, FullName, Email, Position, HireDate, Salary | ConvertTo-Html -Fragment
}
$body += "<h2>Needs checking by HR ($($flagged.Count)) - not included in totals</h2>"
if ($flagged) {
    $body += $flagged | Select-Object EmployeeID, FullName, Email, Department, Position, Issue | ConvertTo-Html -Fragment
}
[IO.File]::WriteAllLines($htmlPath, [string[]](ConvertTo-Html -Head $css -Body $body), $utf8)

Write-Host "Rows in:              $($raw.Count)"
Write-Host "Duplicates removed:   $duplicates"
Write-Host "Flagged for checking: $($flagged.Count)"
Write-Host "Rows out:             $($clean.Count)"
Write-Host "Saved: staff-clean.csv, staff-report.html"
exit 0