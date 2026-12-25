<#
.SYNOPSIS
Small admin tool: disk usage, logged-on users, account check, onboarding.
.DESCRIPTION
With no -Action the tool shows a menu. With -Action it runs that entry once and exits.
.PARAMETER Action
Disk, Users, Check or NewUser.
.PARAMETER UserName
The account name for Check and NewUser: 3-16 lowercase letters or digits.
.EXAMPLE
.\tool.ps1 -Action Disk
Shows disk usage.
.EXAMPLE
.\tool.ps1 -Action Check -UserName dabenova
Shows one account and its groups.
.EXAMPLE
.\tool.ps1 -Action NewUser -UserName dabenova
Creates the account. Run PowerShell as Administrator.
#>
param(
    [string]$Action,
    [string]$UserName
)
$ErrorActionPreference = 'Stop'

function Stop-Tool([string]$Message, [int]$Code) {
    Write-Host "tool.ps1: $Message"
    exit $Code
}

# ValidateSet is here, not in the top param(), so a wrong entry
# gives one clear line and exit code 2 instead of a long red error
function Resolve-Action {
    param([ValidateSet('Disk', 'Users', 'Check', 'NewUser')][string]$Action)
    $Action
}

function Assert-UserName([string]$Entry, [string]$Name) {
    if (-not $Name) {
        Stop-Tool "give a user name, for example: tool.ps1 -Action $Entry -UserName dabenova" 2
    }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Stop-Tool "user name must be 3-16 lowercase letters or digits, got '$Name'" 2
    }
}

function Show-Disk { Get-PSDrive -PSProvider FileSystem }

function Show-Users { quser | ForEach-Object { $_ } }

function Show-Account([string]$Name) {
    Assert-UserName 'Check' $Name
    if (-not (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue)) {
        Stop-Tool "account '$Name' does not exist" 1
    }
    net user $Name | ForEach-Object { $_ }
}

function New-Employee([string]$Name) {
    Assert-UserName 'NewUser' $Name
    $me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Stop-Tool 'NewUser needs Administrator, open PowerShell with Run as administrator' 1
    }
    if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
        Stop-Tool "account '$Name' already exists - nothing changed" 3
    }
    if (-not (Get-LocalGroup staff -ErrorAction SilentlyContinue)) {
        New-LocalGroup staff | Out-Null
    }
    $pw = Read-Host -AsSecureString 'Password'
    New-LocalUser -Name $Name -Password $pw | Out-Null
    Add-LocalGroupMember -Group Users -Member $Name
    Add-LocalGroupMember -Group staff -Member $Name
    net user $Name /logonpasswordchg:yes | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "could not force a password change for '$Name'" }
    Write-Host "tool.ps1: account '$Name' created"
}

if (-not $Action) {
    Write-Host '1) Disk usage'
    Write-Host '2) Who is logged on'
    Write-Host '3) Show one account and its groups'
    Write-Host '4) Onboard a new employee'
    $choice = Read-Host 'Choose'
    switch ($choice) {
        '1' { $Action = 'Disk' }
        '2' { $Action = 'Users' }
        '3' { $Action = 'Check'; $UserName = Read-Host 'User name' }
        '4' { $Action = 'NewUser'; $UserName = Read-Host 'User name' }
        default { Stop-Tool "'$choice' is not in the menu" 2 }
    }
}

try { $Action = Resolve-Action -Action $Action }
catch { Stop-Tool "'$Action' is not an entry. Use Disk, Users, Check or NewUser." 2 }

try {
    switch ($Action) {
        'Disk'    { Show-Disk }
        'Users'   { Show-Users }
        'Check'   { Show-Account $UserName }
        'NewUser' { New-Employee $UserName }
    }
}
catch { Stop-Tool $_.Exception.Message 1 }
exit 0