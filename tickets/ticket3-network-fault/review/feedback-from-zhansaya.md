[feedback-from-zhansaya.md](https://github.com/user-attachments/files/36324515/feedback-from-zhansaya.md)
# Review of Ticket 3 README — reviewer: Azat Zhansaya

**Scope:** I reviewed the README and reproduced both faults and both fixes on my own virtual machines (Windows with CMD, Ubuntu 26.04 with bash, VMware NAT, subnet 192.168.100.0/24). I did not see her transcripts or `evidence/` files, so I did not review them.

I knew the cause in advance because I broke the machines from her description. So this run checks that her fixes work and her text is clear. It does not check blind diagnosis.

## My own run

### Windows (CMD as administrator)

- **Fault applied** with her kind of command: `netsh interface ipv4 set dnsservers name="Ethernet0" source=static address=192.0.2.53 validate=no`. It applied silently.
- **Appeared as described:** yes. `ping 192.168.100.2` and `ping 8.8.8.8` answered 4/4; `ping google.com` said "could not find host"; `nslookup google.com` timed out against 192.0.2.53; `nslookup google.com 8.8.8.8` and `nslookup google.com 192.168.100.2` answered. `netsh interface ipv4 show dnsservers` showed "Statically Configured DNS Servers: 192.0.2.53".
- **Fix worked:** after returning DNS to DHCP and rebooting, `DNS Servers` was `192.168.100.2`, `DHCP Enabled: Yes`, and `ping google.com` answered 4/4. The fix survived a reboot.
- **A mistake of mine worth noting:** I first ran two different DNS fault commands one after the other. Windows keeps one static DNS per adapter, so the second overwrote the first, and `show dnsservers` revealed it. The README does not mention this; one line would save the next reader from the same mistake.
- **Her "one lost packet" dead end did not happen on my machine** (8.8.8.8 answered 4/4). This is normal variation, not a defect in her README.

### Linux (bash)

- **Baseline:** `/etc/resolv.conf` was a link (`-> ../run/systemd/resolve/stub-resolv.conf`), and `ping google.com` worked.
- **Fault applied:** `sudo rm /etc/resolv.conf`, then a plain file with `nameserver 192.0.2.53`.
- **Appeared as described:** yes. Address and default route (`default via 192.168.100.2 proto dhcp`) were fine; `ping 8.8.8.8` answered 3/3; `ping google.com` gave "Temporary failure in name resolution"; `ls -l` showed a plain file (`-rw-r--r--`); `cat` showed `nameserver 192.0.2.53`; `resolvectl status` showed `resolv.conf mode: foreign` and DNS `192.168.100.2`; `resolvectl query google.com` answered. This confirms her key point: systemd-resolved is healthy, only the file is wrong.
- **Fix worked:** `sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf` and `sudo systemctl restart systemd-resolved` gave `mode: stub`, `ping google.com` 3/3, and `curl -sI https://www.google.com` returned `HTTP/2 200`.
- **Survived a reboot:** after `sudo reboot`, the link, `mode: stub` and `ping google.com` (3/3) were all still correct.
- **Difference worth a line:** on my Ubuntu the original link was relative (`../run/systemd/resolve/stub-resolv.conf`); her command creates an absolute one (`/run/systemd/resolve/stub-resolv.conf`). Both work.
- **Other observations:** the first SSH attempt after starting the VM timed out and the second worked (the VM had probably just booted; I did not investigate). A placeholder left in my copy of a ping command (`<gateway>`) caused a bash syntax error; that was my mistake, not hers.

**First step where I got stuck:** none caused by her README. The only problems were mine (two fault commands in a row on Windows, a placeholder left in a command on Linux).

**Overall: worked completely.**

## Review against the rubric

**Real request identified.** Strong and specific to this ticket. She points out that "the internet is broken" is the intern's guess and the real failure is name resolution, which breaks both websites and `\\server\share`, and that "both computers" is only half a shared cause (same dead DNS address, different places). Suggestion: one sentence on why name lookup is what a shared folder needs would make the link explicit.

**Solution works.** Reproduced successfully on a machine that is not hers (this review). Both fixes survive a reboot. If the README keeps its "How the scenario was set up" section, mention that this review is the independent reproduction.

**Evidence.** Rich and specific (root-cause files, boot-time proof, recorded session). Suggestions: the proof that the fault script ran on Windows is a screenshot; a text equivalent would be stronger. Add a line near the evidence list saying that 192.0.2.53 is a reserved documentation address, which is why nothing ever answers there.

**Decisions justified.** Good: each fix names an alternative and the trade-off (DHCP versus a manual DNS server; restoring the systemd-resolved link versus a hand-written `resolv.conf`).

**What I would do differently.** Specific and honest.

## Small improvements

1. State that Windows holds one static DNS per adapter, so injecting a second fault replaces the first.
2. Say explicitly that on Linux routing was ruled out before DNS (the order of reasoning).
3. Mention that a relative or absolute link target are both fine after the fix.
4. Add the `curl` check as a one-liner (`curl -sI ... | head -1`) so the output stays short.

## Paragraph she can add to her README (section 3 or 4)

> **Reproduction by another person.** A classmate, Azat Zhansaya, reproduced both faults and both fixes on her own virtual machines (Windows and Ubuntu, VMware NAT) following this README. Both faults appeared as described, both fixes worked and survived a reboot. The review and her command outputs are in `review/feedback-from-zhansaya.md`.
