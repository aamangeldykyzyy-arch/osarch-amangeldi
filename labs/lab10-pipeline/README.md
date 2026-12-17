# Lab 10 - The fleet report

One script, `scripts/Get-FleetReport.ps1`, reads a messy staff list (`input/staff.csv`) and last night's machine reports (`input/inventory.csv`), measures the machine it runs on live, cleans and joins the data, and writes two outputs: `output/fleet-clean.csv` and `output/fleet-report.html`.

## How to run it

Needs PowerShell 7 on Windows (it uses `Get-CimInstance` for the live data).

    & 'C:\Users\Asus\Documents\osarch-amangeldi\labs\lab10-pipeline\scripts\Get-FleetReport.ps1'

It works from any folder: every path is built from `$PSScriptRoot`. Tested from `C:\Users\Asus` (`cd $HOME`), both files were written to `output/` with new timestamps.

## What was wrong with the input

| Problem | How I found it | Rows | What the script does |
|---------|----------------|------|----------------------|
| Same EmployeeId twice (E1007, E1015) | `Group-Object EmployeeId \| Where-Object Count -gt 1` | 2 extra | keeps the first, counts the rest |
| Department spelled several ways: `it`, `I.T.`, `Information Technology`, `FIN`, `finance `, `Human Resources`, `sales ` | `Group-Object Department -CaseSensitive` | 8 | maps to IT, Finance, HR, Sales, Logistics with a lookup table |
| Spaces around values: `finance `, `sales `, `zarina kenzhebekova ` | `Group-Object Department -CaseSensitive` with `"[$($_.Name)]"`; `Where-Object { $_.FullName -ne $_.FullName.Trim() }` | 3 | trims every value |
| E-mail in capitals (E1009) | `Where-Object Email -cmatch '[A-Z]'` | 1 | converts to lower case |
| Empty EmployeeId (Arman Dzhaksybekov) | `Where-Object { [string]::IsNullOrWhiteSpace($_.EmployeeId) }` | 1 | flagged |
| Empty Department (E1017) | `Where-Object { [string]::IsNullOrWhiteSpace($_.Department) }` | 1 | flagged |
| Empty Hostname (E1014) | `Where-Object { [string]::IsNullOrWhiteSpace($_.Hostname) }` | 1 | flagged |
| Date in dd.MM.yyyy (E1003, E1009, E1020) | `Where-Object HireDate -notmatch '^\d{4}-\d{2}-\d{2}$'` | 3 | converted to yyyy-MM-dd |
| Ambiguous date `03/04/2023` (E1011) | same command | 1 | flagged |
| Impossible date `2023-02-30` (E1018) | `[datetime]::TryParseExact(..., 'yyyy-MM-dd', ...)` failed | 1 | flagged |
| Machine not in inventory (ALM-SAL-04, ALM-FIN-05, ALM-HR-03) | `Where-Object { $_.Hostname -notin $inventory.Hostname }` | 3 | flagged: no machine report |
| Machines with no owner (ALM-OLD-07, ALM-MTG-01) | `$inventory \| Where-Object { $_.Hostname -notin $staff.Hostname }` | 2 machines | listed separately in the report |

## Rows

| | Rows |
|---|---|
| Rows in | 25 |
| Duplicates removed | 2 (E1007, E1015) |
| Rows flagged | 6 |
| Rows OK | 17 |

Check: in = OK + flagged + duplicates → 25 = 17 + 6 + 2. The script prints this check itself: `Check: 25 in = 17 OK + 6 flagged + 2 duplicates -> True`.

The 6 flagged rows stay in `fleet-clean.csv` with `Status = FLAGGED` and the reason in `Issue`:

| EmployeeId | Name | Issue |
|---|---|---|
| (empty) | Arman Dzhaksybekov | no EmployeeId; no machine report |
| E1011 | Kamila Ismailova | bad date '03/04/2023' |
| E1014 | Bauyrzhan Tokayev | no Hostname |
| E1017 | Leila Suleimenova | no Department |
| E1018 | Olzhas Baimukhanov | bad date '2023-02-30'; no machine report |
| E1019 | Assel Nurpeisova | no machine report |

Needs attention (less than 10 GB free or more than 30 days up): 7 machines. Machines with no owner: 2.

## What did not work the first time

- I typed `} $me` on one line: ParserError "Unexpected token". `$me` has to be a separate command.
- I built `$me` before running `Get-CimInstance`, so OS, MemoryGB and FreeDiskGB were empty or 0.
- `Export-Csv -NoTypeInformation` printed a warning in PowerShell 7.7: the parameter is obsolete, PowerShell 7 never writes the #TYPE line. I removed it.
- The live numbers from my machine were written as `"15,6"` (Russian regional format) while the inventory uses `"112.4"`. Read back, `[double]"15,6"` would become 156. Fixed with `[string]$m.MemoryGB`: a PowerShell cast always uses a dot.