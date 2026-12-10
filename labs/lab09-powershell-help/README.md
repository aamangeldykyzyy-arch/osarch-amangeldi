# Lab 9 - The help-system scavenger hunt

## Q1
**Answer:** `Stop-Service -Force`
**Path:** `Get-Help Stop-Service -Examples` (Example 3 uses -Force) → `Get-Help Stop-Service -Parameter Force`

## Q2
**Answer:** `Get-Command -Noun Process`
**Path:** `Get-Help Get-Command -Examples` (no example for this) → `Get-Help Get-Command -Parameter Noun` → `Get-Command -Noun Process`

## Q3
**Answer:** `-Recurse` (subfolders), `-Depth` (how many levels)
**Path:** `Get-Help Get-ChildItem -Examples` (Example 3 and 8) → `Get-Help Get-ChildItem -Parameter Recurse` → `Get-Help Get-ChildItem -Parameter Depth`

## Q4
**Answer:** `Get-ChildItem -Hidden`
**Path:** `Get-Command Get-ChildItem -Syntax` (found -Hidden) → `Get-Help Get-ChildItem -Parameter Hidden` → `Get-ChildItem -Hidden` (showed .git)

## Q5
**Answer:** `?` = Where-Object, `%` = ForEach-Object, `sort` = Sort-Object
**Path:** `Get-Alias sort` → `Get-Alias %` → `Get-Alias ?` (showed all one-letter aliases, because ? is a wildcard)

## Q6
**Answer:** `Get-Content file.txt -Tail 10`
**Path:** `Get-Command *content*` → `Get-Help Get-Content -Examples` (Example 2 -TotalCount = first lines, not it; Example 4 -Tail = last line) → `Get-Help Get-Content -Parameter Tail`

## Q7
**Answer:** `about_Comparison_Operators`; `-ceq`
**Path:** `Get-Help about_*operator*` → `Get-Help about_Comparison_Operators` ("-ceq is the case-sensitive version of -eq")

## Q8
**Answer:** `WorkingSet64` (short name `WS`)
**Path:** `Get-Process` (column WS) → `Get-Process | Get-Member` (WS = WorkingSet64)

## Q9
**Answer:** `Get-Process | Sort-Object CPU -Descending | Select-Object -First 5 Name, CPU`
**Path:** `Get-Help Sort-Object -Examples` (-Descending) → `Get-Help Select-Object -Examples` (-First) → ran the pipeline

## Q10
**Answer:** `Test-Connection -TcpPort` (also `Test-NetConnection -Port`)
**Path:** `Get-Command Test-*` → `Get-Help Test-NetConnection -Examples` (dead end: no help files) → `Get-Help Test-Connection -Parameter TcpPort` → `Get-Command Test-NetConnection -Syntax` (shows -Port)

## Q11
**Answer:** `Import-Csv file.csv -Delimiter ';'`
**Path:** `Get-Command *csv*` → `Get-Help Import-Csv -Parameter Delimiter`

## Q12
**Answer:** `about_Execution_Policies`. My machine:
```
        Scope ExecutionPolicy
        ----- ---------------
MachinePolicy       Undefined
   UserPolicy       Undefined
      Process       Undefined
  CurrentUser       Undefined
 LocalMachine    RemoteSigned
```
**Path:** `Get-Help Get-ExecutionPolicy -Examples` (Example 1: -List) → `Get-ExecutionPolicy -List` → `Get-Help about_*execution*`

## Q13
**Answer:** `Get-WinEvent -LogName System -MaxEvents 20`
**Path:** `Get-Command *event*` → `Get-Help Get-EventLog` (dead end: no help files) → `Get-Help Get-WinEvent -Examples` (-LogName, -MaxEvents) → `Get-WinEvent -LogName System -MaxEvents 20`

## Q14
**Answer:** `System.DateTime`; `(Get-Date).AddDays(30)`
**Path:** `Get-Date | Get-Member` → `Get-Date | Get-Member -Name Add*` → `(Get-Date).AddDays(30)` (9 January 2027)

## Q15
**Answer:** `-WhatIf`, in `about_CommonParameters`
**Path:** `Get-Help about_*common*` → `Get-Help about_CommonParameters`

## CMD comparison

### Q3
**CMD command:** `dir /S`. No way to limit depth.
**Path:** `dir /?` (/S = subdirectories, nothing about depth) → `tree /?` (no depth either)

### Q4
**CMD command:** `dir /A:H`
**Path:** `dir /?` (/A = attributes, H = hidden) → `dir /A:H` (showed .git)

### Q6
**CMD command:** none.
**Path:** `help` (no tail command in the list) → `type /?` (no options) → `more /?` (+n starts from the beginning, not the end)

## Which shell was harder?

CMD was harder. In PowerShell, the help explained every parameter in a full sentence and had examples. For Q6, three PowerShell commands led me to `-Tail`. In CMD, `help` is only a list of commands, `type /?` has no options at all, and `more /?` only counts lines from the beginning. I decided CMD has no equivalent, but I could not prove it, because `help` says to look at the online reference for more. For Q3, `dir /?` has no switch for depth, and I only knew to check `tree` because the PowerShell help told me about it.