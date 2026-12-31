<#
.SYNOPSIS
    Recovery exercises: GPO backup, delete and restore; AD Recycle Bin; unlock an account.

.DESCRIPTION
    Part A  Back up a GPO, delete it, restore it, re-link it (links are NOT in a backup).
    Part B  Enable the AD Recycle Bin (PERMANENT for the forest), create a disabled test user,
            delete it, find it in the bin, restore it, then remove it.
    Part C  Unlock a locked-out account and show who caused the lockout (Event 4740).
    Run the parts one at a time and read the output of each.
    Test run 31 Dec 2026: A and B are written to be repeatable (folder is created if missing,
    the Recycle Bin step is skipped when already on).

.NOTES
    Lab use only. Source: Lessons 25 and 27 of the author's learning log. The commands were
    run in the lab; this script file was assembled afterwards with AI assistance (Claude) and
    was then re-run piece by piece (see TEST STATUS).
    NOT covered by this lab: file backup and restore, System State backup, authoritative restore.

    TEST STATUS: Parts A and B run on 31 Dec 2026 against the finished lab (two bugs found and fixed). Part C was not re-run.
#>
param(
    [ValidateSet('A','B','C')][string]$Part = 'A',
    [string]$GpoName = 'WB-Restrict-ControlPanel',
    [string]$BackupPath = 'C:\LabFiles\GPOBackup',
    [string]$DomainDN = 'DC=wblab,DC=local',
    [string]$LockedUser = 'homar'
)
Import-Module ActiveDirectory, GroupPolicy

switch ($Part) {
'A' {
    if (-not (Test-Path $BackupPath)) { New-Item -ItemType Directory -Path $BackupPath | Out-Null }   # Backup-GPO needs the folder to exist
    $b = Backup-GPO -Name $GpoName -Path $BackupPath -Comment 'restore test'
    "Backed up: $($b.DisplayName)  $($b.Id)"
    Remove-GPO -Name $GpoName
    "After delete, found: " + [bool](Get-GPO -Name $GpoName -ErrorAction SilentlyContinue)
    Restore-GPO -BackupId $b.Id -Path $BackupPath | Out-Null
    "After restore, found: " + [bool](Get-GPO -Name $GpoName -ErrorAction SilentlyContinue)
    # The restored GPO has no links: link it again
    foreach ($ou in 'Operations','Finance','Management') {
        New-GPLink -Name $GpoName -Target "OU=$ou,OU=Users,OU=WBLab,$DomainDN" | Out-Null
    }
    Get-GPRegistryValue -Name $GpoName -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' -ValueName NoControlPanel
}
'B' {
    # Irreversible: once on, the Recycle Bin cannot be turned off
    $rb = Get-ADOptionalFeature -Filter "Name -eq 'Recycle Bin Feature'"
    if ($rb.EnabledScopes.Count -eq 0) {
        Enable-ADOptionalFeature 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target (Get-ADDomain).DNSRoot -Confirm
        Start-Sleep 15
    } else { 'Recycle Bin already enabled - skipped' }
    New-ADUser -Name 'Test Restore' -SamAccountName trestore -Path "OU=IT,OU=Users,OU=WBLab,$DomainDN" -Enabled $false
    Remove-ADUser trestore -Confirm:$false
    # Older runs leave deleted copies of this test user in the bin, so pick the NEWEST one only
    $deleted = Get-ADObject -Filter 'samAccountName -eq "trestore"' -IncludeDeletedObjects -Properties whenChanged |
        Sort-Object whenChanged -Descending
    "Deleted copies in the bin: $(@($deleted).Count) (restoring the newest)"
    $deleted | Select-Object -First 1 | Select-Object Name, Deleted, whenChanged | Format-List
    $deleted | Select-Object -First 1 | Restore-ADObject
    Get-ADUser trestore | Select-Object Name, DistinguishedName, Enabled | Format-List
    Remove-ADUser trestore -Confirm:$false      # clean up
}
'C' {
    Get-ADUser $LockedUser -Properties LockedOut, BadLogonCount | Select-Object SamAccountName, LockedOut, BadLogonCount
    # Which machine caused it?
    Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4740} -MaxEvents 3 | ForEach-Object {
        $_.TimeCreated.ToString()
        ($_.Message -split "`n" | Select-String 'Account Name|Caller Computer Name' | Out-String)
    }
    Unlock-ADAccount -Identity $LockedUser
    Get-ADUser $LockedUser -Properties LockedOut | Select-Object SamAccountName, LockedOut
}
}
