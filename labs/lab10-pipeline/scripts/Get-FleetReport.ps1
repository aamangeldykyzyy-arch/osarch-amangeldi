# Get-FleetReport.ps1 - Lab 10: the fleet report
# Reads input/staff.csv and input/inventory.csv, measures this machine live,
# and writes output/fleet-clean.csv and output/fleet-report.html 

# ---------- Paths: built from the script's own folder (lecture, section 11) ----------
param(
    [string]$StaffPath     = (Join-Path $PSScriptRoot '../input/staff.csv'),
    [string]$InventoryPath = (Join-Path $PSScriptRoot '../input/inventory.csv'),
    [string]$OutDir        = (Join-Path $PSScriptRoot '../output')
)
if (-not (Test-Path $StaffPath))     { throw "Staff list not found: $StaffPath" }
if (-not (Test-Path $InventoryPath)) { throw "Inventory not found: $InventoryPath" }
if (-not (Test-Path $OutDir))        { New-Item -ItemType Directory -Path $OutDir | Out-Null }

# ---------- Step 1: live data from this machine (lecture, section 6) ----------
$os   = Get-CimInstance Win32_OperatingSystem
$cs   = Get-CimInstance Win32_ComputerSystem
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"

$me = [PSCustomObject]@{
    Hostname   = $env:COMPUTERNAME
    OS         = "$($os.Caption) $($os.Version)"
    MemoryGB   = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
    FreeDiskGB = [math]::Round($disk.FreeSpace / 1GB, 1)
    UptimeDays = [math]::Round((Get-Uptime).TotalDays, 1)
    LastUser   = $cs.UserName
    ReportedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm')
}

# ---------- Read the input (lecture, sections 1 and 7) ----------
$staff    = @(Import-Csv $StaffPath)
$machines = @(Import-Csv $InventoryPath) + $me      # last night's reports + this machine, live
$rowsIn   = $staff.Count

Write-Host "Read $rowsIn staff rows and $($machines.Count) machines (including $($me.Hostname), live)"
# ---------- Step 3: clean - repair what you can, flag what you can't (lecture, sections 4 and 5) ----------

# Every spelling found in Step 2 -> one of the five departments.
# Hashtable keys ignore case, so 'IT' also finds 'it'.
$deptMap = @{
    'it' = 'IT';  'i.t.' = 'IT';  'information technology' = 'IT'
    'finance' = 'Finance';  'fin' = 'Finance'
    'hr' = 'HR';  'human resources' = 'HR'
    'sales' = 'Sales'
    'logistics' = 'Logistics'
}

# Dates: accept only these two formats, output yyyy-MM-dd
$formats = [string[]]('yyyy-MM-dd', 'dd.MM.yyyy')
$culture = [Globalization.CultureInfo]::InvariantCulture

$cleaned = foreach ($row in $staff) {
    $issues = @()

    # Repair: trim everything, e-mail in lower case
    $id       = $row.EmployeeId.Trim()
    $name     = $row.FullName.Trim()
    $email    = $row.Email.Trim().ToLower()
    $hostname = $row.Hostname.Trim()
    $deptRaw  = $row.Department.Trim()
    $dateRaw  = $row.HireDate.Trim()

    # Flag: empty required fields
    if (-not $id)       { $issues += 'no EmployeeId' }
    if (-not $name)     { $issues += 'no FullName' }
    if (-not $hostname) { $issues += 'no Hostname' }

    # Department: look it up; a spelling not in the table is flagged, not guessed
    $dept = $null
    if (-not $deptRaw) {
        $issues += 'no Department'
    } else {
        $dept = $deptMap[$deptRaw]
        if (-not $dept) { $issues += "unknown department '$deptRaw'" }
    }

    # Date: parse strictly; ambiguous or impossible dates are flagged
    $hire   = $null
    $parsed = [datetime]::MinValue
    if (-not $dateRaw) {
        $issues += 'no HireDate'
    } elseif ([datetime]::TryParseExact($dateRaw, $formats, $culture,
                [Globalization.DateTimeStyles]::None, [ref]$parsed)) {
        $hire = $parsed.ToString('yyyy-MM-dd')
    } else {
        $issues += "bad date '$dateRaw'"
    }

    [PSCustomObject]@{
        EmployeeId = $id
        FullName   = $name
        Department = $dept
        Email      = $email
        Hostname   = $hostname
        HireDate   = $hire
        Issues     = $issues
    }
}

# Duplicates: removed AFTER normalising, keep the first of each EmployeeId (lecture, section 5)
$unique = @($cleaned | Group-Object EmployeeId | ForEach-Object { $_.Group[0] })
$dupes  = $rowsIn - $unique.Count

Write-Host "After cleaning: $($unique.Count) unique rows, $dupes duplicates removed" 
# ---------- Step 4: join, filter, sort, group (lecture, sections 7 and 8) ----------

# One side into a hashtable by Hostname
$byHost = @{}
foreach ($m in $machines) { $byHost[$m.Hostname] = $m }

# Walk the people, look each machine up. No machine report = flagged, not dropped.
$clean = foreach ($p in $unique) {
    $issues = @($p.Issues)
    $m = if ($p.Hostname) { $byHost[$p.Hostname] }     # an empty key would throw
    if ($p.Hostname -and -not $m) { $issues += 'no machine report' }

    [PSCustomObject]@{
        EmployeeId = $p.EmployeeId
        FullName   = $p.FullName
        Department = $p.Department
        Email      = $p.Email
        Hostname   = $p.Hostname
        HireDate   = $p.HireDate
        OS         = $m.OS
                MemoryGB   = [string]$m.MemoryGB      # [string] always uses a dot: 15.6, not 15,6
        FreeDiskGB = [string]$m.FreeDiskGB
        UptimeDays = [string]$m.UptimeDays
        Status     = if ($issues) { 'FLAGGED' } else { 'OK' }
        Issue      = $issues -join '; '
    }
}

# Machines with no owner: in the inventory, but nobody in the staff list sits at them
$owned   = @($unique | Where-Object Hostname | ForEach-Object Hostname)
$orphans = @($machines | Where-Object { $_.Hostname -notin $owned })

# Needs attention: less than 10 GB free or more than 30 days up. Cast first: CSV values are strings
$attention = @($machines | Where-Object { [double]$_.FreeDiskGB -lt 10 -or [double]$_.UptimeDays -gt 30 })

$flagged = @($clean | Where-Object Status -eq 'FLAGGED').Count
$ok      = @($clean | Where-Object Status -eq 'OK').Count

Write-Host "Joined: $ok OK, $flagged flagged; $($attention.Count) machines need attention; $($orphans.Count) with no owner"
Write-Host "Check: $rowsIn in = $ok OK + $flagged flagged + $dupes duplicates -> $($rowsIn -eq $ok + $flagged + $dupes)"

# ---------- Step 5: export twice (lecture, section 9) ----------
$csvPath  = Join-Path $OutDir 'fleet-clean.csv'
$htmlPath = Join-Path $OutDir 'fleet-report.html'

# CSV straight from the objects. utf8BOM so Excel shows Cyrillic correctly
$clean | Sort-Object Department, FullName | Export-Csv $csvPath -Encoding utf8BOM

# HTML: one fragment per section, assembled into one page
$summary = [PSCustomObject]@{
    'Rows in'            = $rowsIn
    'Duplicates removed' = $dupes
    'Rows flagged'       = $flagged
    'Rows OK'            = $ok
}
$summaryPart = $summary | ConvertTo-Html -Fragment -As List -PreContent '<h2>Summary</h2>'

$deptParts = foreach ($g in $clean | Group-Object Department | Sort-Object Name) {
    $title = if ($g.Name) { $g.Name } else { '(no department)' }
    $g.Group | Sort-Object FullName | ConvertTo-Html -Fragment -Property FullName, Hostname, OS, FreeDiskGB, UptimeDays, Status -PreContent "<h2>$title ($($g.Count))</h2>"
}

$attentionPart = $attention | Sort-Object Hostname | ConvertTo-Html -Fragment -Property Hostname, OS, FreeDiskGB, UptimeDays, LastUser -PreContent '<h2>Needs attention: less than 10 GB free or more than 30 days up</h2>'

$orphanPart = $orphans | ConvertTo-Html -Fragment -Property Hostname, OS, LastUser -PreContent '<h2>Machines with no owner</h2>'

$flaggedPart = $clean | Where-Object Status -eq 'FLAGGED' | ConvertTo-Html -Fragment -Property EmployeeId, FullName, Department, Hostname, Issue -PreContent '<h2>Flagged rows</h2>'

$css  = '<style>body{font-family:sans-serif} td,th{border:1px solid #ccc;padding:4px 8px}</style>'
$body = @('<h1>Fleet report</h1>') + $summaryPart + $deptParts + $attentionPart + $orphanPart + $flaggedPart
ConvertTo-Html -Title 'Fleet report' -Head $css -Body $body | Out-File $htmlPath -Encoding utf8

Write-Host "Wrote $csvPath"
Write-Host "Wrote $htmlPath"