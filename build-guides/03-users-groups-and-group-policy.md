# 03 - OUs, groups, users and Group Policy

**Goal:** a small company structure with department groups, eight fictional users, a stronger password policy and two GPOs.
**Scripts:** [01](../scripts/01-create-ou-structure.ps1), [02](../scripts/02-onboard-users-from-csv.ps1), [03](../scripts/03-password-policy-and-gpos.ps1).

## Design
```
wblab.local
└─ OU=WBLab
   ├─ Users ── IT | Operations | Finance | Management
   ├─ Computers
   ├─ Groups        GG-IT, GG-Operations, GG-Finance, GG-Management (global security)
   └─ ServiceAccounts
```
Permissions go to **groups**, never to individual users. Eight fictional users (two per department) are created from a CSV file.

![OU structure](img/g03-ou-structure.png)
![Groups](img/g03-groups.png)
![Users and group members](img/g03-users-check.png)

## Password and lockout policy
Changed from (min length 7, lockout never) to **min length 10, complexity on, max age 42 days, lockout after 5 attempts for 15 minutes**. It affects new passwords only.
![Policy](img/g03-password-policy.png)

## GPOs
| GPO | Setting | Linked to |
|---|---|---|
| `WB-Users-ScreenLock` | screen saver on, password on resume, 600 s | `OU=Users` (all departments) |
| `WB-Restrict-ControlPanel` | `NoControlPanel = 1` (also blocks Settings) | Operations, Finance, Management - **not IT** |

![Inheritance for Finance and IT](img/g03-gpo-inheritance.png)
![GPO backup and report](img/g03-gpo-backup.png)

## Proof that it works on a client
`gpresult /user WBLAB\eachieng /scope user /r` on the Windows 11 client lists both GPOs and the group `GG-Finance`, and `control` is refused. See [05](05-windows-11-client-join.md).

## Limits
Fictional users; no logon-hours or workstation restrictions; global groups used directly instead of the full AGDLP pattern; no computer-side policies, loopback or WMI filters; the 10-minute screen lock was configured and shown as applied but I did not wait to watch it lock.
