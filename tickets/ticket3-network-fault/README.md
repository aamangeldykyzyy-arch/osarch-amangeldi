# Ticket 3 - The intern cannot see the shared folder
 
## 1. What was asked
 
> From: Madina S. (Accounts)
> Subject: internet not working on the new machines
>
> The intern cannot open the shared folder and says the internet is
> broken. I checked on my machine and everything is fine. Both new
> computers have the problem. It was working on Friday. Please fix
> today, we have reporting.
 
## 2. What was actually needed
 
**Where the request is wrong or misleading**
 
- *"The internet is broken"* is the intern's guess, not a fact. The only concrete symptom is that the shared folder does not open. In the end the internet itself was not broken at all: both machines reached the internet by IP address. Only turning *names* into addresses failed, and that is what breaks both a website typed by name and a shared folder opened as `\\server\share`.
- *"I checked on my machine and everything is fine"* is useful: the network, the router and the file server work, so the fault is on the two new machines themselves, not in the office network.
- *"It was working on Friday"* means a setting was changed, not that hardware failed. So I looked for a wrong configuration and for where it is stored.
- *"Both new computers have the problem"* suggests one shared cause. That turned out to be half true: on both machines the name lookup was pointed at the same dead server (192.0.2.53), but the setting was broken in a different place on each - on Windows in the adapter's DNS setting, on Linux in the file `/etc/resolv.conf`.
 
**What the request leaves out, and what I would have asked Madina**
 
1. What exactly does the error say? ("Network path not found"? "This site can't be reached"?) - the exact text points to the layer that is broken.
2. What was changed on Friday? Did someone set up or update the new machines?
3. Do websites open at all, or nothing?
4. *(also missing: the name or path of the shared folder.)*
 
**What I assumed instead of an answer**
 
- The shared folder is opened by name (`\\server\share`), so it needs the same name lookup as a website. There is no file server in my lab, so I used `google.com` as the stand-in for "a name that must resolve", and `curl` to a website as the stand-in for "it opens".
- The fix must survive a restart: office computers are restarted every day, so a fix that disappears after a reboot is not a fix.
- Use the command line only: CMD on Windows, bash on Linux.
 
**How the scenario was set up**
 
No pre-broken virtual machines were distributed for this ticket. To keep the diagnosis genuine, I introduced the fault with a small script that picks one network fault at random and does not show which one it chose (written with the help of Claude, see the AI declaration in the root README). I took a VMware snapshot (`clean-before-ticket3`) before running it and only checked which fault it was after I had finished the diagnosis. Proof that the script ran: `evidence/win-evidence/win-00-fault-applied.png` and `evidence/linux-evidence/linux-00-fault-applied.txt`. The bad DNS address it used, 192.0.2.53, belongs to 192.0.2.0/24, a range reserved for documentation examples, which is why nothing ever answers there.
 
Machines: `lab02-win11` (Windows 11, VMware NAT) and `lab01` (Ubuntu 26.04 Server, VMware NAT), both in 192.168.245.0/24.
 
## 3. What I did
 
Method on both machines: check from the bottom up - interface → address → gateway → internet by IP → names → a real web page - and write down what I expect before running each command. The full tables are in [transcript-windows.md](transcript-windows.md) and [transcript-linux.md](transcript-linux.md).
 
### Windows (CMD)
 
1. Interface and address were fine: `Ethernet0` enabled and connected, address `192.168.245.130/24` from DHCP, gateway `192.168.245.2`. But `ipconfig /all` showed **DNS Servers: 192.0.2.53**, outside my network - suspicious, noted, and left until the lower layers were checked.
2. The gateway and `8.8.8.8` answered. One lost packet to 8.8.8.8 was a **dead end**: 10 more pings showed 0% loss.
3. `ping google.com` → `could not find host`. `nslookup google.com` → `DNS request timed out` from 192.0.2.53, while `nslookup google.com 8.8.8.8` and `nslookup google.com 192.168.245.2` both answered.
4. Root cause:
   ```
   netsh interface ipv4 show dnsservers name="Ethernet0"
   → Statically Configured DNS Servers: 192.0.2.53
   ```
   The DNS server had been set by hand, and a static DNS overrides the correct one from DHCP. (A new `set … static` command replaces the previous static DNS rather than adding to it, as my reviewer found when she ran two fault commands in a row.)
5. Fix:
   ```
   netsh interface ipv4 set dnsservers name="Ethernet0" source=dhcp
   ipconfig /flushdns
   ```
6. Checked `ping google.com`, `nslookup`, `curl -I https://www.google.com` (HTTP 200), then rebooted and checked again.
 
**Decision:** I returned DNS to DHCP instead of typing a DNS server by hand. *Alternatives:* a manual `8.8.8.8` works but would not know internal names such as the file server; a manual `192.168.245.2` works today but breaks again if the network changes. DHCP keeps the machine the same as Madina's.
 
### Linux (bash)
 
1. Interface `ens33` up, address `192.168.245.129/24`, and `ip route` showed `default via 192.168.245.2` - **ruled out** a routing fault like the one in the example in the brief.
2. The gateway and `8.8.8.8` answered with 0% loss.
3. `ping google.com` → `Temporary failure in name resolution` (the DNS server did not answer - different from `Name or service not known`).
4. Root cause:
   ```
   ls -l /etc/resolv.conf   → -rw-r--r-- … Dec 10 17:10 /etc/resolv.conf   (a plain file, not a link)
   cat /etc/resolv.conf     → nameserver 192.0.2.53
   resolvectl status        → resolv.conf mode: foreign; ens33 DNS Servers: 192.168.245.2
   resolvectl query google.com → answers (Data from: network)
   ```
   In Ubuntu `/etc/resolv.conf` must be a link to the systemd-resolved stub (`127.0.0.53`). It had been replaced by a plain file pointing to a dead server, so programs never used the correct DNS that systemd-resolved already had from DHCP.
5. Fix:
   ```
   sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
   sudo systemctl restart systemd-resolved
   ```
   The original Ubuntu link may be relative (`../run/systemd/resolve/stub-resolv.conf`); this command makes an absolute one. Both work.
6. Checked `ls -l`, `resolvectl status` (`mode: stub`), `ping google.com`, `curl -sI https://www.google.com` (HTTP/2 200), then rebooted and checked again.
 
**Decision:** I restored the standard link instead of writing `nameserver 192.168.245.2` into the file. *Alternative:* a hand-written file works, but it bypasses systemd-resolved and would break again when the network or DHCP changes.
 
### Reproduction by another person
 
A classmate, Azat Zhansaya, reproduced both faults and both fixes on her own virtual machines (Windows and Ubuntu 26.04, VMware NAT, network 192.168.100.0/24 which is not my machines or my network), following this README. Both faults appeared as described, both fixes worked and survived a reboot, and she did not get stuck on anything in the README. Her review and her command outputs are in [review/](review/feedback-from-zhansaya.md). From her feedback I added the notes above on 192.0.2.53, on Windows replacing the static DNS, and on relative and absolute links.
 
### Which shell made the search easier, and why
 
For me **CMD was easier for this fault**. One command, `ipconfig /all`, showed the address, the gateway *and* the DNS server on one screen, so the strange DNS server was visible at the second step. On Linux the same information is split: the route is in `ip route`, the DNS server programs actually use is in `/etc/resolv.conf`, and the one systemd-resolved knows is in `resolvectl status` and these can disagree, which is exactly what happened here.
 
Bash was better in other ways: `| tee file` shows and saves output in one go, `script` recorded the whole session for evidence, and the error messages are more precise (`Temporary failure in name resolution` told me the server did not answer, not that the name was unknown). In both shells the hardest part for me was understanding long outputs and avoiding typing mistakes in file paths.
 
Non-technical explanation for Madina: [explanation.md](explanation.md)
 
## 4. Evidence
 
Every file in `evidence/` is listed below with what it proves. All command output was saved as text while I worked (`> file & type file` in CMD, `| tee file` in bash); the only picture is the screenshot of the fault script's message, which was on screen for a moment and could not be saved as text.
 
**Windows** (times from the VM clock, UTC+6)
- [evidence/win-evidence/win-00-fault-applied.png](evidence/win-evidence/win-00-fault-applied.png) - the random fault script ran on this machine (code W-345)
- [evidence/win-evidence/win-01-interface.txt](evidence/win-evidence/win-01-interface.txt) - the adapter Ethernet0 is enabled and connected (adapter ruled out)
- [evidence/win-evidence/win-02-ipconfig.txt](evidence/win-evidence/win-02-ipconfig.txt) - address and gateway from DHCP are fine; DNS server 192.0.2.53 is out of place
- [evidence/win-evidence/win-03-ping-loopback.txt](evidence/win-evidence/win-03-ping-loopback.txt) - the TCP/IP stack works
- [evidence/win-evidence/win-04-ping-gateway.txt](evidence/win-evidence/win-04-ping-gateway.txt) - the gateway is reachable (local network ruled out)
- [evidence/win-evidence/win-05-ping-internet-ip.txt](evidence/win-evidence/win-05-ping-internet-ip.txt) - the internet is reachable by IP; one lost packet
- [evidence/win-evidence/win-06-ping-internet-ip-x10.txt](evidence/win-evidence/win-06-ping-internet-ip-x10.txt) - dead end: 10/10 replies, the lost packet was not the fault
- [evidence/win-evidence/win-07-ping-name.txt](evidence/win-evidence/win-07-ping-name.txt) - names do not resolve
- [evidence/win-evidence/win-08-nslookup-default.txt](evidence/win-evidence/win-08-nslookup-default.txt) - the configured DNS server 192.0.2.53 does not answer
- [evidence/win-evidence/win-09-nslookup-8888.txt](evidence/win-evidence/win-09-nslookup-8888.txt) - a public DNS server answers, so DNS traffic gets through
- [evidence/win-evidence/win-10-nslookup-gateway.txt](evidence/win-evidence/win-10-nslookup-gateway.txt) - the network's own DNS (192.168.245.2) answers, so only the setting is wrong
- [evidence/win-evidence/win-11-dns-source.txt](evidence/win-evidence/win-11-dns-source.txt) - **root cause:** DNS set statically to 192.0.2.53
- [evidence/win-evidence/win-12-dns-after-fix.txt](evidence/win-evidence/win-12-dns-after-fix.txt) - after the fix DNS comes from DHCP (192.168.245.2)
- [evidence/win-evidence/win-13-ping-name-fixed.txt](evidence/win-evidence/win-13-ping-name-fixed.txt) - names resolve again
- [evidence/win-evidence/win-14-nslookup-fixed.txt](evidence/win-evidence/win-14-nslookup-fixed.txt) - lookups go to the correct DNS server, no timeouts
- [evidence/win-evidence/win-15-curl-fixed.txt](evidence/win-evidence/win-15-curl-fixed.txt) - a real web page loads (HTTP 200)
- [evidence/win-evidence/win-16-after-reboot-dns.txt](evidence/win-evidence/win-16-after-reboot-dns.txt) - after the reboot DNS still comes from DHCP
- [evidence/win-evidence/win-17-after-reboot-ping.txt](evidence/win-evidence/win-17-after-reboot-ping.txt) - after the reboot names still resolve
- [evidence/win-evidence/win-18-boot-time.txt](evidence/win-evidence/win-18-boot-time.txt) - the machine rebooted at 22:38, after the fix at 22:35
- [evidence/win-evidence/win-history.txt](evidence/win-evidence/win-history.txt) - the commands typed after the reboot
 
**Linux** (times from the VM clock, UTC)
- [evidence/linux-evidence/linux-session.log](evidence/linux-evidence/linux-session.log) - the full recorded session, including typing mistakes: proof the work was done live and in this order
- [evidence/linux-evidence/linux-00-fault-applied.txt](evidence/linux-evidence/linux-00-fault-applied.txt) - sudo log: the random fault script ran at 17:10
- [evidence/linux-evidence/linux-01-link.txt](evidence/linux-evidence/linux-01-link.txt) - interface ens33 is up (interface ruled out)
- [evidence/linux-evidence/linux-02-addr.txt](evidence/linux-evidence/linux-02-addr.txt) - ens33 has the address 192.168.245.129/24
- [evidence/linux-evidence/linux-03-route.txt](evidence/linux-evidence/linux-03-route.txt) - the default route via 192.168.245.2 is present (routing ruled out)
- [evidence/linux-evidence/linux-04-ping-gateaway.txt](evidence/linux-evidence/linux-04-ping-gateaway.txt) - the gateway is reachable
- [evidence/linux-evidence/linux-05-ping-internet-ip.txt](evidence/linux-evidence/linux-05-ping-internet-ip.txt) - the internet is reachable by IP
- [evidence/linux-evidence/linux-06-ping-name.txt](evidence/linux-evidence/linux-06-ping-name.txt) - names do not resolve ("Temporary failure in name resolution")
- [evidence/linux-evidence/linux-07-resolvconf-ls.txt](evidence/linux-evidence/linux-07-resolvconf-ls.txt) - **root cause, part 1:** /etc/resolv.conf is a plain file changed at 17:10, not the usual link
- [evidence/linux-evidence/linux-08-resolvconf-cat.txt](evidence/linux-evidence/linux-08-resolvconf-cat.txt) - **root cause, part 2:** the file points to the dead server 192.0.2.53
- [evidence/linux-evidence/linux-09-resolve-status.txt](evidence/linux-evidence/linux-09-resolve-status.txt) - systemd-resolved calls the file "foreign" and knows the correct DNS 192.168.245.2
- [evidence/linux-evidence/linux-10-resolvectl-query.txt](evidence/linux-evidence/linux-10-resolvectl-query.txt) - names resolve when asked through systemd-resolved, so only the file is wrong
- [evidence/linux-evidence/linux-11-resolvconf-fixed-ls.txt](evidence/linux-evidence/linux-11-resolvconf-fixed-ls.txt) - after the fix /etc/resolv.conf is the stub link again
- [evidence/linux-evidence/linux-12-resolvconf-fixed-cat.txt](evidence/linux-evidence/linux-12-resolvconf-fixed-cat.txt) - programs ask the stub resolver 127.0.0.53 again
- [evidence/linux-evidence/linux-13-resolvectl-fixed.txt](evidence/linux-evidence/linux-13-resolvectl-fixed.txt) - resolv.conf mode is stub, the bad server is gone
- [evidence/linux-evidence/linux-14-ping-name-fixed.txt](evidence/linux-evidence/linux-14-ping-name-fixed.txt) - names resolve again
- [evidence/linux-evidence/linux-15-curl-fixed.txt](evidence/linux-evidence/linux-15-curl-fixed.txt) - a real web page loads (HTTP/2 200)
- [evidence/linux-evidence/linux-16-boot-time.txt](evidence/linux-evidence/linux-16-boot-time.txt) - the machine rebooted at 17:48, after the fix at 17:39
- [evidence/linux-evidence/linux-17-after-reboot-resolvconf.txt](evidence/linux-evidence/linux-17-after-reboot-resolvconf.txt) - after the reboot the link is still in place
- [evidence/linux-evidence/linux-18-after-reboot-ping.txt](evidence/linux-evidence/linux-18-after-reboot-ping.txt) - after the reboot names still resolve
 
**Review by another person** (in `review/`)
- [review/feedback-from-zhansaya.md](review/feedback-from-zhansaya.md) - her review: both fixes reproduced on her machines, and her suggestions
- [review/reproduction-zhansaya-windows.txt](review/reproduction-zhansaya-windows.txt) - her Windows run: the fault appears as described, the fix works and survives a reboot
- [review/reproduction-zhansaya-linux.txt](review/reproduction-zhansaya-linux.txt) - her Linux run: the fault appears as described, the fix works and survives a reboot
 
## 5. What I would do differently
 
- **Save the CMD history before rebooting.** `doskey /history` only remembers the current window, so after the reboot it contained only the post-reboot checks. The earlier commands are proven by the saved output files, but the history itself was lost.
- **Start recording before running anything.** The Linux VM rebooted before I took the screenshot of the fault script's code. I recovered the proof from the sudo log, but starting `script` first would have captured it directly.
- **Be careful with paths and options.** Several commands failed on typing mistakes (`~evidence` without `/`, `linux-07/` instead of `linux-07-`, `-sl` instead of `-sI`). Next time I would use Tab completion for paths instead of typing them out.
- **Test the shared folder itself.** My lab had no file server, so I proved the fix with web names. In a real office I would also open `\\server\share` with `net view` / `net use` to confirm the user's actual symptom is gone.
 
