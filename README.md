# Operating System Architecture - Amangeldi

Course: Operating System Architecture, Innotech University, Almaty
Repository: `osarch-amangeldi`

## Labs

| # | Lab | Folder | Status |
|---|---|---|---|
| 0 | Inventory your own machine | [labs/lab00-inventory](labs/lab00-inventory) | Submitted |
| 1 | Your first virtual machine | [labs/lab01-first-vm](labs/lab01-first-vm) | Submitted |
| 2 | A Windows guest, and a network between them | [labs/lab02-win-vm](labs/lab02-win-vm) | Submitted |
| 3 | Teardown, and the same machine from the command line | [labs/lab03-teardown](labs/lab03-teardown) | Submitted |
| 4 | Partition, mirror, fail, recover | [labs/lab04-storage](labs/lab04-storage) | Submitted |
| 5 | Encoding forensics | [labs/lab05-encoding](labs/lab05-encoding) | Submitted |
| 6 | Live processes and memory pressure | [labs/lab06-processes](labs/lab06-processes) | Submitted |
| 7 | CLI dojo | [labs/lab07-cli-dojo](labs/lab07-cli-dojo) | Submitted |
| 8 | Bandit 0–12, and your first bash script | [labs/lab08-bandit](labs/lab08-bandit) | Submitted |
| 9 | The help-system scavenger hunt | [labs/lab09-powershell-help](labs/lab09-powershell-help) | Submitted |
| 10 | Pipeline | [labs/lab10-pipeline](labs/lab10-pipeline) | Submitted |
| 11 | One tool, two shells | [labs/lab11-12-onboarding](labs/lab11-12-onboarding) | Submitted |
| 12 | Onboarding, twice | [labs/lab11-12-onboarding](labs/lab11-12-onboarding) | Submitted |

## Tickets

| # | Ticket | Folder | Status |
|---|---|---|---|
| 1 | VM build document | [tickets/ticket1-vm-build-doc](tickets/ticket1-vm-build-doc) | Submitted |
| 2 | Office hardware specification | [tickets/ticket2-office-hardware-specification](tickets/ticket2-office-hardware-specification) | Submitted |
| 3 | Network fault diagnosis | [tickets/ticket3-network-fault](tickets/ticket3-network-fault) | Submitted |
| 4 | HR staff report | [tickets/ticket4-hr-csv](tickets/ticket4-hr-csv) | Submitted |

## AI assistants used

| Work | AI tool | What I used it for |
|---|---|---|
| Lab 0 | Claude | Finding the right commands for CPU, memory and disk; explaining the output; help with README wording |
| Lab 1 | Claude | Step-by-step help with the Ubuntu VM setup and snapshot; help with README wording |
| Lab 2 | Claude | Step-by-step help with the Windows VM, network mode, firewall rule and memory experiment; help with README wording |
| Lab 3 | Claude | Finding the ASUS spec page and a teardown of my model; explaining the command output; help with README wording |
| Ticket 1 | Claude | Step-by-step help with the rebuild, explaining errors, drafting BUILD.md and README |
| Lab 4 | Claude | Step-by-step help with adding the virtual disks, the Windows partition steps and the RAID 1 mirror (mdadm); explaining the command output and errors |
| Lab 5 | Claude | Step-by-step help with the diagnosis (file, xxd, iconv, cat -A); explaining the bytes and why the Kazakh letters decide between CP1251, RK1048 and PT154; the BOM test, LibreOffice and cat |
| Lab 6 | Claude | Step-by-step help with the three tools and the memory pressure test; explaining the memory numbers and the OOM / Event 2004 logs |
| Ticket 2 | Claude | Help with working out the load and bottleneck for each of the four roles; finding vendors that deliver to Kazakhstan; checking the budget arithmetic; help with README and builds.md wording |
| Lab 8 | Claude | Hints on which commands to use on the levels where I was stuck, and explaining how they work so I could write the reasoning myself|
| Ticket 3 | Claude | Writing the script that introduced a random network fault; step-by-step help with the diagnosis and explaining the output; turning my outputs into the transcript tables|
| Labs 11 + 12 | Claude | Writing the code of tool.sh and tool.ps1 in small parts and explaining each part; step-by-step help with running, recording and scheduling; help with README wording |
| Ticket 4 | Claude | Writing the code of Build-StaffReport.ps1 in three parts and explaining it; finding the problems in the CSV; drafting the README |

All commands were run by me on my own machine, and all evidence files are my own output.
