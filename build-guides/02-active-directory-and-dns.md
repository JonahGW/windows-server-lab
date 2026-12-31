# 02 - Domain controller: Active Directory and DNS

**Goal:** promote `WS-DC01` to the first domain controller of a new forest `wblab.local` with AD-integrated DNS.
**Scope:** one DC, one domain. No second DC, no replication, no backup of the domain.

## Steps

1. **Lab network.** Create an internal switch `LabNet` on the host and add a second NIC to the VM (`Add-VMNetworkAdapter -VMName WS-DC01 -Name LabNic -SwitchName LabNet`). In the VM, give the LabNet adapter a static address and point DNS at itself:
   ```powershell
   New-NetIPAddress -InterfaceAlias LabNet -IPAddress 10.10.10.10 -PrefixLength 24
   Set-DnsClientServerAddress -InterfaceAlias LabNet -ServerAddresses 127.0.0.1
   ```
   ![LabNet address and DNS](img/g02-labnet-ip.png)
2. **Install the role:**
   ```powershell
   Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
   ```
   ![AD DS role installed](img/g02-adds-role.png)
3. **Promote** (a Directory Services Restore Mode password is requested at a hidden prompt; keep it on paper, not in a file):
   ```powershell
   Install-ADDSForest -DomainName wblab.local -DomainNetbiosName WBLAB -InstallDns
   ```
4. **Verify** after the restart:
   ```powershell
   Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DomainMode
   Get-Service NTDS, DNS, Netlogon
   Resolve-DnsName wblab.local            # expect 10.10.10.10
   dcdiag /q
   ```
   ![Domain check](img/g02-domain-check.png)

## Results and limits
- Domain `wblab.local`, mode `Windows2025Domain`; NTDS, DNS and Netlogon running; `wblab.local` resolves to 10.10.10.10.
- `dcdiag /q` reported two event-log failures (DFSREvent, SystemLog) from a boot-time event; the connectivity, advertising, SYSVOL, NetLogons and services tests passed. I did not investigate further.
- The DC advertised a second, unreachable address in DNS: see [RCA-01](../troubleshooting-logs/RCA-01-dc-advertised-unreachable-address.md).
