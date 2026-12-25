# Labs 11 + 12 - One tool, two shells, one new employee

## How to run it

| Entry | bash | PowerShell |
|---|---|---|
| Disk usage | `./tool.sh disk` | `.\tool.ps1 -Action Disk` |
| Who is logged on | `./tool.sh users` | `.\tool.ps1 -Action Users` |
| Show one account and its groups | `./tool.sh check dabenova` | `.\tool.ps1 -Action Check -UserName dabenova` |
| Onboard a new employee | `sudo ./tool.sh newuser dabenova` | `.\tool.ps1 -Action NewUser -UserName dabenova` (as Administrator) |

## End state

| Item | Linux | Windows | Why |
|---|---|---|---|
| Account | dabenova | dabenova | Her own login, so we can see who did what and disable only her account if she leaves |
| Groups | its own group + staff | Users + staff | Own group: owns her private files. Users: basic rights to log on and work, not everything like an admin. staff: access to shared department files is given to the group once, not to each person |
| Administrator rights | not in sudo | not in Administrators | If her password is stolen, the attacker does not get control of the whole machine |
| Home directory | /home/dabenova, mode 750 | created at first logon | Other users cannot open her private files |
| Password | set by me, must be changed at first login | the same | I know the first password, so she must replace it with one only she knows |
## Which shell was easier

- **Disk usage: PowerShell.** `Get-PSDrive` showed only three drives with used and free GB. `df -h` printed ten lines, and most of them were tmpfs or other system entries, not real disks.
- **Who is logged on: PowerShell.** `quser` worked at once. In Ubuntu `who` printed nothing, so I had to add `loginctl list-sessions`.
- **Show one account: bash.** `id` printed all groups on one line. In PowerShell I had to find "Local Group Memberships" at the bottom of a long `net user` page.
- **Onboard a new employee: PowerShell.** It asked for the password once and the group commands have clear names. In bash the password is typed twice, and `chage -d 0` is hard to understand without help.

## What did not work the first time

- `who` printed nothing on my Ubuntu. I ran it without the script, it was still empty, so the script was not the problem. I added `loginctl list-sessions`.
- `sudo` did not accept my password while `script` was recording. In a new window the same password worked, so I started the recording with `sudo script -q -a` and continued in the same file.
- My scheduled task on Windows returned `LastTaskResult : 1` and there was no log. `Test-Path` showed that `C:\lab\tool.ps1` did not exist. I copied the script there and the result became 0.
