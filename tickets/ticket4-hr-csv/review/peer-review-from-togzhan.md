# Peer review: Ticket 4

Reviewer: Togzhan Ilyas

I ran the script on my Windows 11 VM (DESKTOP-5UHTR3O, Windows PowerShell 5.1.26100, culture en-US), following only your README. My output is in run-on-another-machine.txt.

## Result
47 rows in, 5 duplicates removed, 4 flagged for checking, 42 rows out.
This matches your README. Department totals: Finance 7, HR 7, IT 10, Operations 7, Sales 7.

## What works well
- The script ran on the first try on another computer.
- Kazakh letters are correct in the HTML report.
- Dates are all yyyy-MM-dd, department names are fixed.
- The 4 flagged rows are kept, they have their own table "Needs checking by HR" with a reason, and they are not in the totals.
- A wrong input path gives one line "ERROR: Input file not found" and exit code 1.
- No path from your computer in the script, and the .ps1 has only ASCII characters.

## What to fix
1. **A salary that is not a number crashes the totals.** I changed the salary of ID 1022 to "abc".
   Measure-Object printed a red error with a stack trace (line 108), row 1022 was not flagged,
   and the script still said "Saved" and exit code 0.
   Suggestion: check that Salary is only digits (for example `$row.Salary -notmatch '^\d+$'`) and flag the row.
2. **A missing column is not detected.** I renamed the `Email` header to `Mail`.
   The script finished with 0 duplicates, all 47 rows flagged "email is empty", and exit code 0.
   Suggestion: after Import-Csv, check that all 7 column names are there and exit 1 with one clear message.
3. **The test record is not flagged as a test.** ID 1042 (Тест Тестов, test@company.kz) is flagged only
   because of the bad date. Your README says it looks like a test record, but if next month its date is correct,
   it will be counted as a real employee. Suggestion: also flag emails that start with `test@`.
4. **Totals: no grand total, and big numbers are hard to read.** The totals table has no TOTAL row
   (38 people, 18 690 000). The salaries are shown as 3710000, but the README shows 3 710 000.
   Suggestion: add a TOTAL row and format with `ToString('N0')`.
5. **README:** section 4 lists only 2 evidence files, `run-on-another-machine.txt` is missing.
   "How to run" says "Download the repository" - if the repository is private, another person cannot do this,
   so it is better to name the files that are needed.
