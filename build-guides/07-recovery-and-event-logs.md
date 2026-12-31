# 07 - Recovery exercises and event logs

**Goal:** practise getting things back, and find the cause of an incident in the logs.
**Script:** [`06-recovery-gpo-and-ad-objects.ps1`](../scripts/06-recovery-gpo-and-ad-objects.ps1).

## A. Group Policy backup and restore
`Backup-GPO` -> `Remove-GPO` (confirmed gone) -> `Restore-GPO -BackupId` (confirmed back) -> **re-link** to the OUs. The setting came back (`NoControlPanel = 1`) but the **links did not**: a GPO backup holds settings, not links. The Finance OU's own link list shows only `WB-Restrict-ControlPanel` because `WB-Users-ScreenLock` is linked on the parent `Users` OU and is inherited.
![GPO restore](img/g07-gpo-restore.png)

## B. Active Directory Recycle Bin
Enabling it is **permanent** (PowerShell warns). A disabled test user was created, deleted, found with `Get-ADObject -IncludeDeletedObjects` (`Deleted True`) and restored to the same OU with its attributes.
![Recycle Bin](img/g07-recycle-bin.png)

## C. Event logs
- **Event 4740** (Security, on the DC) names the account and the **Caller Computer Name**: `homar` was locked out from `WIN11-C01`. That is where a help-desk investigation starts.
- System log **7036** shows service state changes (DNS stopped 12:06:03, running 12:10:56); Security **4768** is a Kerberos ticket request, **4776** an NTLM validation, **4624** a logon.
- The client's *Group Policy Operational* log only returned service start-up events when I looked, so I used `gpresult` as proof instead.
![Event 4740](img/g07-event-4740.png)

## Not done
File backup and restore, System State backup, authoritative restore, a restore from an earlier date. I do not claim a backup and disaster-recovery plan.
