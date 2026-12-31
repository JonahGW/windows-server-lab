# 05 - Windows 11 client joins the domain

**Goal:** prove from a second machine that the domain, the GPOs, the lockout policy and DNS behave as designed.
**Scope:** one client VM (`WIN11-C01`, Windows 11 Enterprise Evaluation, 1-2 GB RAM). Lab only.

## Steps
1. **Create the VM** on the `LabNet` switch ([host script](../scripts/host/01-create-lab-vms.ps1)). Windows 11 asks for 4 GB RAM, so at the first setup screen press `Shift+F10` and set `BypassRAMCheck`, `BypassTPMCheck`, `BypassSecureBootCheck` = 1 under `HKLM\SYSTEM\Setup\LabConfig` (lab only). Create a local account; keep its password on paper.
   ![Windows 11 Enterprise Evaluation 26H2](img/g05-client-winver.png)
2. **Licence.** The first state said *Windows License is expired* (see [RCA-03](../troubleshooting-logs/RCA-03-evaluation-licence-expired-watermark.md)).
3. **Network.** Static `10.10.10.20/24`, DNS `10.10.10.10`, no gateway (later replaced by DHCP, see [06](06-dhcp-and-reverse-dns.md)). Check reachability *from the client*:
   ```powershell
   Test-NetConnection 10.10.10.10 -Port 389      # TcpTestSucceeded True
   Resolve-DnsName wblab.local                   # 10.10.10.10
   ```
4. **Join:**
   ```powershell
   Add-Computer -DomainName wblab.local -OUPath "OU=Computers,OU=WBLab,DC=wblab,DC=local" -Credential WBLAB\Administrator -Restart
   ```
   (the password is typed into the pop-up, never into a script)
   ![PartOfDomain True](img/g05-partofdomain.png)
   ![Computer account in the right OU](img/g05-computer-account.png)
5. **Policies.** Log in as `WBLAB\eachieng` (Finance): `control` is refused; `gpresult /user WBLAB\eachieng /scope user /r` lists `WB-Restrict-ControlPanel`, `WB-Users-ScreenLock` and `GG-Finance`.
6. **Lockout.** Six wrong-password connections for `homar` from the client: error 1326 five times, then 1909 (locked out); the server shows `LockedOut True`, `BadLogonCount 5`.
   ![Lockout](img/g05-lockout.png)
   ![Unlock](img/g05-unlock.png)
7. **DNS stopped.** Forced domain controller lookup fails with error 1355 and name resolution times out; it works again after `Start-Service DNS`.
   ![DNS down](img/g05-dns-down.png)

## PowerShell Direct
When the VM clipboard stopped working I ran everything from the host with `Invoke-Command -VMName <vm> -Credential $c -ScriptBlock { ... }`. It needs no network and no clipboard. Passwords go into `Read-Host -AsSecureString` prompts. See [`test-from-client.ps1`](../scripts/host/test-from-client.ps1).

## Findings and limits
- A first-time user (never logged on to the client) could still log in about three minutes into a DNS outage, with Kerberos (Event 4768). My explanation, **not proven**: the client still held the controller's address in its locator cache. A longer outage or a restart would probably stop logins; I did not test that.
- Not captured as screenshots: the Control Panel block and the Finance/IT share checks on the client screen (I saw them). The screen-lock timeout was not observed.
- One client, 1 GB start memory (slow), Windows 11 installed with a RAM-check bypass.
