# Ticket 4 - HR staff report

## 1. What was asked

> From: Aliya B. (HR)
> Subject: staff list
>
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. What was actually needed

**A tool, not a clean-up.** "Every month from now on" means the next file will have the same problems, so I wrote a script that takes any input file.

**What the request left out:**

| Not said | What I assumed | What I would ask |
|---|---|---|
| Totals of what? | Number of people and sum of salaries per department | "Do you need headcount, salaries, or both?" |
| What makes two rows the same person? | The same email, ignoring capital letters and spaces | "Can two people share one email?" |
| What to do with incomplete rows? | Keep them, mark them CHECK, leave them out of the totals | "Who can give me the missing data?" |
| How to read 4/12/2022? | Month/day/year, because the file also has 8/19/2024 | "Is it 12 April or 4 December?" |

The biggest gap is the incomplete rows. If I deleted them, HR would lose people without knowing it.

**Where the request was wrong:**

- "Just clean it up" is not possible for 4 rows. A script cannot know a missing name, email or department, or the real date behind 31.02.2023.
- "The names look strange" sounds like damaged data, but the letters in the file are correct. The file is UTF-8 without a BOM, so Excel can show them wrongly. Some names also have extra spaces or wrong capital letters.

## 3. What I did

I wrote `Build-StaffReport.ps1`. To run it, open PowerShell in this folder:

```
powershell -ExecutionPolicy Bypass -File .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
```

| Rows in | Duplicates removed | Flagged | Rows out |
|---|---|---|---|
| 47 | 5 | 4 | 42 |

**Rows HR must check:** 1039 (no email), 1040 (no department), 1041 (no name), 1042 (date 31.02.2023 does not exist, and it looks like a test record).

**Decisions and alternatives:**

| Decision | Alternative | Why I chose it, and the cost |
|---|---|---|
| Flag bad rows | Delete them | A deleted person disappears and HR does not know about it. The script also cannot invent an email, only HR knows it. The cost: someone must fix 4 rows by hand |
| Find duplicates by email | By full name | Two different people can have the same name. The cost: a person with two emails is not found |
| Keep the first duplicate | Keep the last one | In this file both rows are the same after cleaning, so nothing is lost. In another month the last row could be newer |
| Fixed list of department names | Accept any name | A typing mistake is flagged and does not become a new department. The cost: a real new department must be added to the script |
| Short error message | `Write-Error` | One clear line for HR instead of several red lines. The exit code is still 1 |

## 4. Evidence

| File | What it proves |
|---|---|
| [evidence/get-help-output.txt](evidence/get-help-output.txt) | `Get-Help` works on the script |
| [evidence/missing-file-error.txt](evidence/missing-file-error.txt) | A wrong path gives one clear message and exit code 1 |

## 5. What I would do differently

- I would ask Aliya about the date format before writing the script. I guessed that 4/12/2022 is 12 April. If it is 4 December, the hire date in the report is wrong and nobody will notice.
- I would keep the department names in a separate CSV file, so HR can add a new department without changing the script.
