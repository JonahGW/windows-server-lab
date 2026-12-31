# Windows Server 2025 and Active Directory Lab (Hyper-V)

A small Windows domain built on one laptop to learn and demonstrate core Windows Server administration: Active Directory, DNS, DHCP, Group Policy, file services and recovery.

> **Read this first.** This is a **lab** on my own laptop with **fictional users and no real data**. It is a single domain controller and one client, not a production environment. The commands were drafted with AI assistance (Claude); I ran them in the lab and read every result, and the learning log records what each step proved and where it fell short. The PowerShell files in `scripts/` were assembled from those commands afterwards. On 31 Dec 2026 I ran scripts 01 to 06 against the finished lab (mostly with `-WhatIf`, see the TEST STATUS note in each header); that found and fixed several bugs. The **create-from-scratch paths of 01, 02 and 05 were not exercised** (everything already existed), and the host scripts `01-create-lab-vms.ps1`, `stop-lab.ps1` and `test-from-client.ps1` have not been re-run as files. Review and test the scripts before relying on them.

![Topology](topology/topology.png)
*Editable source: [`topology/topology.drawio`](topology/topology.drawio) (open at diagrams.net).*

## Environment

| Item | Value |
|---|---|
| Host | Windows 11 Pro laptop, 8 GB RAM, Hyper-V |
| Domain | `wblab.local` (NetBIOS `WBLAB`), mode Windows2025Domain, one forest, one DC |
| Lab network | `LabNet` internal switch, `10.10.10.0/24`, no gateway, no internet |
| Internet | Default Switch (NAT), used only briefly for licence activation |

### Virtual machines
| VM | OS | CPU | Memory | Disk | Address |
|---|---|---|---|---|---|
| `WS-DC01` | Windows Server 2025 Standard Evaluation (Desktop Experience), build 26100, 180-day licence | 2 | Dynamic: start 1 GB, min 768 MB, max 1,792 MB | 50 GB dynamic | `10.10.10.10` static (LabNet); Internet NIC disabled |
| `WIN11-C01` | Windows 11 Enterprise Evaluation 26H2, build 26300.9457, licence to 30/03/2027 | 2 | Dynamic: start 1 GB, min 512 MB, max 2 GB | 50 GB dynamic, vTPM | DHCP reservation `10.10.10.110` |

### Addressing
| Range | Use |
|---|---|
| `10.10.10.10` | WS-DC01 (static): DNS, DHCP, AD DS, file server |
| `10.10.10.100 - .150` | DHCP scope `LabNet`, 8-day leases |
| `10.10.10.110` | Reservation for WIN11-C01 |
| DNS | `10.10.10.10` (zones `wblab.local`, `_msdcs.wblab.local`, reverse `10.10.10.in-addr.arpa`) |

## Services implemented

| Service | What is configured | Proven by |
|---|---|---|
| **Hyper-V** | Two generation 2 VMs, an internal switch, Dynamic Memory, checkpoints | [01](build-guides/01-hyper-v-and-server-install.md) |
| **AD DS** | Forest `wblab.local`, OU tree, 4 global groups, 8 fictional users from CSV, password and lockout policy | [02](build-guides/02-active-directory-and-dns.md), [03](build-guides/03-users-groups-and-group-policy.md) |
| **DNS** | AD-integrated forward zone, reverse zone with PTR records (added by hand) | [02](build-guides/02-active-directory-and-dns.md), [06](build-guides/06-dhcp-and-reverse-dns.md) |
| **DHCP** | One authorised server, one scope, options 6 and 15, one reservation | [06](build-guides/06-dhcp-and-reverse-dns.md) |
| **Group Policy** | Screen lock (all users), Control Panel restriction (not IT); backup, delete, restore | [03](build-guides/03-users-groups-and-group-policy.md), [07](build-guides/07-recovery-and-event-logs.md) |
| **File services** | 5 SMB shares, NTFS permissions on groups, Access-Based Enumeration, tested with real logins | [04](build-guides/04-file-shares-and-ntfs-permissions.md) |
| **Client join** | Windows 11 client joined to the domain; policies, lockout and DNS dependency proved from it | [05](build-guides/05-windows-11-client-join.md) |
| **Recovery** | GPO restore; AD Recycle Bin restore of a deleted user; lockout source from Event 4740 | [07](build-guides/07-recovery-and-event-logs.md) |

### Not implemented (so not claimed)
A second domain controller or replication, DHCP failover, file backup and restore, System State backup, WSUS, certificate services, Entra ID / Azure AD, Exchange, DFS, FSRM quotas, auditing. Everything runs on one machine in a closed network.

## Repository layout
```
README.md                  this overview
topology/                  diagram (PNG, Mermaid source, draw.io source)
scripts/                   numbered PowerShell scripts (commented, no passwords)
scripts/host/              Hyper-V host scripts: create VMs, start/stop the lab, client tests
build-guides/              one guide per service, with screenshots
troubleshooting-logs/      root-cause notes on problems that really happened
```

## Incident reports
1. [RCA-01](troubleshooting-logs/RCA-01-dc-advertised-unreachable-address.md) - the DC advertised an address clients cannot reach (DNS).
2. [RCA-02](troubleshooting-logs/RCA-02-vm-paused-critical-host-disk-full.md) - a VM paused because the host disk was full (checkpoints).
3. [RCA-03](troubleshooting-logs/RCA-03-evaluation-licence-expired-watermark.md) - a new evaluation Windows 11 reported its licence as expired.

## Build order
1. `scripts/host/01-create-lab-vms.ps1` (host) and install both operating systems ([01](build-guides/01-hyper-v-and-server-install.md)).
2. Promote the DC ([02](build-guides/02-active-directory-and-dns.md)).
3. `scripts/01` to `scripts/04` on the DC.
4. Join the client ([05](build-guides/05-windows-11-client-join.md)), then `scripts/05` (DHCP) and `scripts/06` (recovery).
5. Start and stop the lab with `scripts/host/start-lab.ps1` and `stop-lab.ps1` (server first, a 3-minute wait, then the client).

## Security notes
- Passwords are typed into hidden prompts and kept on paper; none is stored in this repository.
- The accounts and names are fictional. The screenshots were chosen to avoid password prompts, but look at each image again before you publish the repository.
- The Windows 11 RAM-check bypass and the permanent AD Recycle Bin setting are lab choices; do not copy them to a real machine without thinking.
