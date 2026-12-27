# Ticket 4 - HR sent a spreadsheet and it is a disaster

## 1. What was asked

> From: Aliya B. (HR)
> Subject: staff list
>
> Attached is our staff list. I need it by department with totals, and
> some people are in there twice I think. Also the names look strange
> in some places. Could you just clean it up? We will need this every
> month from now on.

## 2. What was actually needed

Aliya asks for one clean file. What she needs is a **tool**: "every month from now on" means the next file will have the same problems.

**Where the request is wrong**

- *"Could you just clean it up?"* It is not possible to clean everything. In 4 rows the information is missing or impossible: no name, no email, no department, and the hire date 31.02.2023. A script cannot know the right value, only HR can.
- *"The names look strange in some places."* This sounds like damaged data, but the letters in the file are correct, including the Kazakh ones. The file is UTF-8 without a BOM, so Excel can open it with the wrong encoding. The real problems in the names are extra spaces and capital letters: `  ЕРЛАН   ҚАСЫМОВ `, `дана жұмабаева`.
- *"Some people are in there twice I think."* This is true, and it is 5 people. But only 1 of the 5 pairs is an exact copy. In the others the email, date, department or name is written differently, so they are not easy to see.

**What the request leaves out**

| What is missing | What I would have asked | What I assumed instead of an answer |
|---|---|---|
| **What to do with incomplete rows** (the biggest gap) | Who can give me the missing data? Can I leave these people out? | I must not lose anybody. The rows stay in the CSV with Status = CHECK, have their own table in the report, and are not in the totals |
| Totals of what | Number of people, salaries, or both? | Both, for each department |
| Who is "the same person" | Can two people share one email? | No. The same email is the same person, and capital letters and spaces do not matter |
| How to read `4/12/2022` | Is it 12 April or 4 December? | 12 April. The same file has `8/19/2024`, and there is no month 19, so slashes mean month/day/year |
| Which department names are correct | Is `Ops` the same as `Operations`? | Yes. I use five names: IT, HR, Finance, Operations, Sales |
| Who will see the report | It has salaries. Is it only for HR? | Only for HR, so I kept the salaries in it |

## 3. What I did

I wrote [Build-StaffReport.ps1](Build-StaffReport.ps1) in three parts and ran it after each part. I had step-by-step help from Claude (see the AI declaration in the root README). All commands were run in Windows PowerShell 5.1 in the folder `tickets/ticket4-hr-csv`.

**Step 1. Help, parameters and the check for a missing file.** Then I checked that the file is read correctly:

```
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
→ Rows in: 47
```

**Step 2. Cleaning.** The script fixes these problems:

| Problem | In the file | After |
|---|---|---|
| Spaces and capital letters in names | `  ЕРЛАН   ҚАСЫМОВ ` | `Ерлан Қасымов` |
| One department, many names | `it`, `I.T.`, `Information Technology` | `IT` |
| Three date formats | `18.07.2022`, `8/19/2024`, `2020-11-02` | `2022-07-18`, `2024-08-19`, `2020-11-02` |
| The same person twice | `a.nurlanova@company.kz`, `A.Nurlanova@company.kz` | one row |

I ran it again:

```
.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
→ Rows in:              47
  Duplicates removed:   5
  Flagged for checking: 4
  Rows out:             42
```

47 - 5 = 42, so no row was lost in silence.

**Step 3. Which rows cannot be repaired.**

```
Import-Csv output\staff-clean.csv -Encoding UTF8 | Where-Object Status -eq 'CHECK' | Format-Table EmployeeID, FullName, Issue
→ 1040  Карина Ли       department is empty
  1042  Тест Тестов     bad hire date '31.02.2023'; looks like a test record
  1039  Бекзат Ғазизов  email is empty
  1041                  name is empty
```

HR should decide if the test record 1042 must be deleted.

**Step 4. The HTML report.** It has a totals table, one table for each department, and the table "Needs checking by HR".

```
start output\staff-report.html
```

| Department | Employees | Total salary |
|---|---|---|
| Finance | 7 | 3 710 000 |
| HR | 7 | 2 850 000 |
| IT | 10 | 5 680 000 |
| Operations | 7 | 3 220 000 |
| Sales | 7 | 3 230 000 |
| **TOTAL** | **38** | **18 690 000** |

38 people and 4 flagged rows make 42.

**Step 5. The help and a wrong path.**

```
Get-Help .\Build-StaffReport.ps1 -Full
.\Build-StaffReport.ps1 -InputPath .\input\nope.csv -OutputDir .\output
→ ERROR: Input file not found: .\input\nope.csv
  exit code: 1
```

**Step 6. No path from my own machine in the script.** This search found nothing:

```
Select-String "C:\\|asus" Build-StaffReport.ps1
```

**Step 7. Peer review and fixes.** My partner Togzhan ran the first version on her machine and then tried to break it. I repeated her tests, and she was right:

| What Togzhan found | What I changed |
|---|---|
| A salary that is not a number gave a red error in the totals, and the row was not flagged | The row is flagged: `bad salary 'abc'` |
| If a column was missing, the script continued with exit code 0 | It stops with one line, `ERROR: Missing columns: Email`, and exit code 1 |
| A test record with a correct date would count as a real employee | Emails that start with `test@` are flagged |
| No total for the whole company, and big numbers were hard to read | The report has a TOTAL row and spaces in the numbers |

After the changes the result for this file is the same: 47, 5, 4, 42.

**How to run it on another machine.** You need two files: `Build-StaffReport.ps1`, and next to it a folder `input` with `staff-raw.csv` inside. Open PowerShell in the folder with the script and run:

```
powershell -ExecutionPolicy Bypass -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

Next month Aliya puts the new file in `input` and writes its name after `-InputPath`.

**Decisions**

- **I flag bad rows and do not delete them.** If I delete a row, the person disappears and HR does not know about it. The script also cannot invent an email. *Alternative:* delete them, and the table looks cleaner. *What I pay for my choice:* someone must fix 4 rows by hand.
- **I find duplicates by email.** *Alternative:* by full name, but two different people can have the same name. *What I pay:* if one person has two emails, the script does not see the duplicate.
- **I keep the first row of a pair.** In this file both rows are the same after cleaning, so nothing is lost. *Alternative:* keep the last row. That is better if HR adds the newer data at the end of the file.
- **The list of departments is fixed.** A typing mistake is flagged and does not become a new department. *Alternative:* accept any name. *What I pay:* a real new department must be added to the script.
- **One line for a missing file.** *Alternative:* `Write-Error` from the brief prints several red lines, and an HR person can think that the script is broken. The exit code is 1 in both cases.

**What went wrong**

- I pasted the script into the PowerShell window and not into Notepad. Nothing was damaged. I cleared the window and pasted it into the file.
- Notepad added `\` before `#` and `*` when I pasted this README, so the headings were broken. I found it with `Select-String "^## " README.md`, which showed nothing, and replaced the file.

## 4. Evidence

- [evidence/get-help-output.txt](evidence/get-help-output.txt) `Get-Help` works on my own script
- [evidence/missing-file-error.txt](evidence/missing-file-error.txt) a wrong path gives one clear message and exit code 1, not a stack trace
- [evidence/run-on-another-machine.txt](evidence/run-on-another-machine.txt) my partner Togzhan ran the script on her Windows VM, following only this README, and got the same numbers: 47, 5, 4, 42

Togzhan's full review: [review/peer-review-from-togzhan.md](review/peer-review-from-togzhan.md)

## 5. What I would do differently

- **Ask Aliya about the dates before writing the script.** I decided that `4/12/2022` is 12 April. If it is 4 December, the hire date in the report is wrong and nobody will notice.
- **Keep the department names in a separate CSV file.** Now HR cannot add a new department without changing the script, and this tool must work every month.
- **Test the script with broken files before I give it to my partner.** I tested only the file from HR and a wrong path. Togzhan found the problems with a bad salary and a missing column in a few minutes.
