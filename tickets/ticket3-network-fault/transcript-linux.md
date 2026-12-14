# Transcript — Linux VM (bash)

- Machine (`hostname`): lab01 (VMware guest `lab01`, Ubuntu 26.04.1 LTS Server)
- Date: 10.12.2026
- Started / finished: 17:18 / 17:54 (UTC)
- Times are from the VM clock, which is in UTC (local time = UTC+5).
- The whole session is recorded with `script -a ~/evidence/linux-session.log` (stopped before the reboot and started again after it).
- Prompt set with `PS1='[\t] \u@\h:\w\$ '` so every command is timestamped.
- Network: VMware NAT, subnet 192.168.245.0/24, interface ens33
- Evidence: `evidence/linux-*.txt` (output of each command, saved with `| tee file`), `evidence/linux-session.log`
- Proof that the fault was introduced by the script: `evidence/linux-00-fault-applied.txt` (sudo log: `Dec 10 17:10:02 … COMMAND=/usr/bin/bash t3-linux.sh`)
- The time in brackets before each command is taken from the prompt. Typing mistakes (a wrong file name, a wrong option) are visible in the session log and are not listed as separate rows.

| Command | Expected | Got | Concluded |
|---|---|---|---|
| (17:18) `hostname` | the name of this machine | `lab01` | I am on the Linux VM (lab01, Ubuntu Server). Starting the diagnosis here. |
| (17:18) `ip -br link` | ens33 is UP | `lo UNKNOWN`, `ens33 UP 00:0c:29:1b:18:96` (linux-01) | the real interface ens33 is up (lo is loopback and always shows UNKNOWN). The problem is not the interface. |
| (17:20) `ip -br addr` | ens33 has an address like 192.168.245.x/24 | `ens33 UP 192.168.245.129/24` (linux-02) | the machine has an address in the right network, so it got its IP. Next: the route to the outside. |
| (17:22) `ip route` | `default via 192.168.245.2 dev ens33` | `default via 192.168.245.2 dev ens33 proto dhcp`, plus `192.168.245.0/24 dev ens33` (linux-03) | **ruled out:** the default route exists and came from DHCP, so this is not a routing fault like the one in the example in the brief. Next: check that packets really get through. |
| (17:23) `ping -c 4 192.168.245.2` | 4 replies, 0% loss | 4/4, 0% packet loss, ~0.5 ms (linux-04) | the gateway is reachable, the local network works |
| (17:25) `ping -c 4 8.8.8.8` | 4 replies, 0% loss | 4/4, 0% packet loss, 85–202 ms (linux-05) | **ruled out:** the internet is reachable by IP. Address, route and outgoing traffic (no firewall block) are fine. What is left: names. |
| (17:26) `ping -c 4 google.com` | `PING google.com (142.x.x.x)` and replies | `ping: google.com: Temporary failure in name resolution` (linux-06) | the name cannot be resolved while 8.8.8.8 by IP works. "Temporary failure" means the DNS server did not answer (not "Name or service not known"). Need to find which DNS server the machine asks. |
| (17:30) `ls -l /etc/resolv.conf` | a link: `l… -> ../run/systemd/resolve/stub-resolv.conf` | `-rw-r--r-- 1 root root 22 Dec 10 17:10 /etc/resolv.conf` (linux-07) | it is a plain file, not the usual link, and it was changed today at 17:10 — the same minute the sudo log shows the script running. Someone replaced it. |
| (17:32) `cat /etc/resolv.conf` | `nameserver 127.0.0.53` | `nameserver 192.0.2.53` (linux-08) | programs ask 192.0.2.53 for names — an address outside my network, the same bad address as on the Windows machine |
| (17:34) `resolvectl status` | ens33: `DNS Servers: 192.168.245.2` | `resolv.conf mode: foreign`; Global `DNS Servers: 192.0.2.53`; ens33 `DNS Servers: 192.168.245.2` (linux-09) | systemd-resolved knows the correct DNS from DHCP, but reports that /etc/resolv.conf is "foreign" — not its own file — and has picked up the bad address from it |
| (17:35) `resolvectl query google.com` | an answer with addresses if only the file is wrong | `google.com: 142.251.20.102 …`, `Data from: network` (linux-10) | **the actual cause:** DNS itself works; only /etc/resolv.conf was replaced by a plain file pointing to the dead server 192.0.2.53 instead of the stub resolver 127.0.0.53 |
| (17:37) `sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf` | no output (success) | no output | the standard link is restored. Chosen instead of writing `nameserver 192.168.245.2` into the file by hand: a hand-written file bypasses systemd-resolved and would break again if the network changes. |
| (17:39) `sudo systemctl restart systemd-resolved` | no output | no output | resolved restarted, so it drops the bad global server it had read from the foreign file |
| (17:40) `ls -l /etc/resolv.conf` | `l… -> /run/systemd/resolve/stub-resolv.conf` | `lrwxrwxrwx … /etc/resolv.conf -> /run/systemd/resolve/stub-resolv.conf` (linux-11) | /etc/resolv.conf is the systemd-resolved link again |
| (17:40) `cat /etc/resolv.conf \| grep nameserver` | `nameserver 127.0.0.53` | `nameserver 127.0.0.53` (linux-12) | programs ask the local stub resolver (systemd-resolved) again, not the dead server |
| (17:42) `resolvectl status` | `resolv.conf mode: stub`, no 192.0.2.53 | `resolv.conf mode: stub`, ens33 `DNS Servers: 192.168.245.2` (linux-13) | systemd-resolved is back in charge and uses the DNS from DHCP |
| (17:43) `ping -c 4 google.com` | resolves to 142.x.x.x and replies | `google.com (142.251.20.139)`, 3/4 replies, 25% loss (linux-14) | names work again (one lost packet, as seen before — warm-up, not a fault) |
| (17:46) `curl -sI https://www.google.com \| head -n 1` | `HTTP/2 200` | `HTTP/2 200` (linux-15) | a real web page loads. (The first attempt at 17:44 used `-sl` by mistake and downloaded the whole Google page — which also showed the site works.) |
| (~17:48) `exit`, then `sudo reboot` | the session log stops, the VM restarts | `Script done`, the VM restarted (boot time 17:48:45, see linux-16) | now checking that the fix survives a reboot |

## After reboot

| Command | Expected | Got | Concluded |
|---|---|---|---|
| (17:50) `uptime -s` | a boot time later than the fix (17:39) | `2026-12-10 17:48:45` (linux-16) | proof that the machine really rebooted after the fix |
| (17:52) `ls -l /etc/resolv.conf` | still the link to stub-resolv.conf | `lrwxrwxrwx … /etc/resolv.conf -> /run/systemd/resolve/stub-resolv.conf` (linux-17) | the fix survived the reboot |
| (17:53) `ping -c 4 google.com` | resolves and replies | `google.com (142.251.110.113)`, 4/4, 0% packet loss (linux-18) | names work after the reboot. The fault is fixed for good. |

**Root cause (Linux):** `/etc/resolv.conf`, which in Ubuntu must be a link to the systemd-resolved stub (`nameserver 127.0.0.53`), had been replaced by a plain file containing `nameserver 192.0.2.53`, an address that does not answer. Programs therefore asked a dead server for every name, while the correct DNS server from DHCP (192.168.245.2) was known to systemd-resolved but never used.
