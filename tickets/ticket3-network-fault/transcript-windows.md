[transcript-windows.md](https://github.com/user-attachments/files/36322066/transcript-windows.md)
# Transcript — Windows VM (CMD)

- Machine (`hostname`): DESKTOP-SGCK69I (VMware guest `lab02-win11`, Windows 11 Enterprise Evaluation)
- Date: 10.12.2026
- Started / finished: 22:17 / 22:57
- Times are from the VM clock (the VM is set to UTC+6, one hour ahead of local time).
- Shell: cmd.exe, run as Administrator, prompt set with `prompt $T$S$P$G` so every command is timestamped
- Network: VMware NAT, subnet 192.168.245.0/24
- Evidence: `evidence/win-*.txt` (output of each command, saved with `> file & type file`), `evidence/win-00-fault-applied.png`, `evidence/win-history.txt`
- The time in brackets before each command is taken from the prompt.

| Command | Expected | Got | Concluded |
|---|---|---|---|
| (22:17) `hostname` | the name of this machine | `DESKTOP-SGCK69I` | I am on the Windows VM, not on my laptop. Starting the diagnosis here. |
| (22:20) `netsh interface show interface` | adapter Ethernet0: Enabled, Connected | `Enabled  Connected  Dedicated  Ethernet0` (win-01) | the adapter is on and the virtual cable is connected, so the problem is not the adapter. Checking the IP settings next. |
| (22:24) `ipconfig /all` | an IPv4 address from DHCP, a mask, a gateway and a DNS server | `DHCP Enabled: Yes`, `IPv4 192.168.245.130`, `Mask 255.255.255.0`, `Gateway 192.168.245.2`, `DHCP Server 192.168.245.254`, `DNS Servers 192.0.2.53` (win-02) | address, mask and gateway look normal, so DHCP worked. But the DNS server 192.0.2.53 is not in my network (192.168.245.x) — suspicious. I will not jump to it yet: first check connectivity step by step. |
| (22:26) `ping 127.0.0.1` | 4 replies | 4/4 replies, 0% loss (win-03) | the TCP/IP stack on this machine works |
| (22:28) `ping 192.168.245.2` | 4 replies from the gateway | 4/4 replies, ~1 ms (win-04) | the gateway is reachable: the local network is fine. The problem is further out. |
| (22:28) `ping 8.8.8.8` | 4 replies | 3/4 replies, the first one `Request timed out`, 25% loss, 89–150 ms (win-05) | the internet is reachable by IP address, so routing through the gateway works. One lost packet at the start — probably just warm-up, but I will re-check before ignoring it. |
| (22:29) `ping -n 10 8.8.8.8` | 0% or close to 0% loss if the first loss was random | 10/10 replies, 0% loss, ~85 ms (first one 328 ms) (win-06) | **dead end:** the lost packet was only warm-up, not the fault. The path to the internet by IP is fine. What is left: names (DNS). |
| (22:31) `ping google.com` | `Pinging google.com [142.x.x.x]` and replies | `Ping request could not find host google.com. Please check the name and try again.` (win-07) | the name cannot be turned into an address, while 8.8.8.8 by IP works. So the problem is name resolution (DNS) — this matches the strange DNS server from ipconfig. Need to prove it. |
| (22:32) `nslookup google.com` | an answer with addresses, or a timeout if the configured DNS server is broken | `Server: UnKnown`, `Address: 192.0.2.53`, `DNS request timed out` ×5 (win-08) | the configured DNS server 192.0.2.53 does not answer at all. This is why names do not work. Is it only this server, or DNS in general? |
| (22:33) `nslookup google.com 8.8.8.8` | an answer with addresses | `Server: dns.google`, `google.com → 142.251.20.102 …` (win-09) | a public DNS server answers fine, so DNS itself works and the network lets DNS through |
| (22:34) `nslookup google.com 192.168.245.2` | an answer with an address | `google.com.localdomain → 142.251.110.139` (win-10) | the network's own DNS (the VMware NAT gateway) also answers. Only the configured server 192.0.2.53 is broken. (`.localdomain` is just the connection's DNS suffix being appended.) |
| (22:34) `netsh interface ipv4 show dnsservers name="Ethernet0"` | "configured through DHCP" if normal, "Statically Configured" if set by hand | `Statically Configured DNS Servers: 192.0.2.53` (win-11) | **the actual cause:** the DNS server was set by hand on the adapter, and this static value overrides the correct one from DHCP (192.168.245.2), even though DHCP is enabled. |
| (22:34) `netsh interface ipv4 set dnsservers name="Ethernet0" source=dhcp` | no output (success) | no output | DNS is back to automatic (DHCP). Chosen instead of typing 8.8.8.8 or 192.168.245.2 by hand: a manual value would break again if the network changes, and a public DNS would not know internal names such as the file server. |
| (22:35) `ipconfig /flushdns` | cache cleared | `Successfully flushed the DNS Resolver Cache.` | old failed lookups are forgotten |
| (22:35) `netsh interface ipv4 show dnsservers name="Ethernet0"` | "configured through DHCP: 192.168.245.2" | `DNS servers configured through DHCP: 192.168.245.2` (win-12) | the wrong static server is gone; the correct one comes from DHCP |
| (22:35) `ping google.com` | resolves to 142.x.x.x and replies | `google.com [142.251.110.113]`, 4/4 replies (win-13) | names work again |
| (22:36) `nslookup google.com` | an answer from 192.168.245.2, no timeouts | `Address: 192.168.245.2`, `google.com → 142.251.110.138` (win-14) | the correct DNS server is used |
| (22:36) `curl -I https://www.google.com` | `HTTP 200 OK` | `HTTP/1.1 200 OK` (win-15) | a real web page loads — what the intern called "the internet" works |
| (~22:37) `shutdown /r /t 0` | the VM restarts | the VM restarted (boot time 22:38:19, see win-18) | now checking that the fix survives a reboot |

## After reboot

| Command | Expected | Got | Concluded |
|---|---|---|---|
| (22:55) `netsh interface ipv4 show dnsservers name="Ethernet0"` | still "configured through DHCP: 192.168.245.2" | `DNS servers configured through DHCP: 192.168.245.2` (win-16) | the fix survived the reboot |
| (22:55) `ping google.com` | resolves and replies | `google.com [142.251.110.113]`, 4/4 replies (win-17) | names work after the reboot |
| (22:55) `systeminfo \| find "System Boot Time"` | a boot time later than the fix (22:35) | `System Boot Time: 12/10/2026, 10:38:19 PM` (win-18) | proof that the machine really rebooted after the fix, and everything still works. The fault is fixed for good. |

**Root cause (Windows):** the adapter's DNS server had been set by hand to 192.0.2.53, an address that does not answer. Because a static DNS overrides DHCP, the correct server (192.168.245.2) was ignored, so the machine could reach the internet by IP address but could not turn names into addresses.
