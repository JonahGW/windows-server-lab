<#
.SYNOPSIS
    Recovery exercises: GPO backup, delete and restore; AD Recycle Bin; unlock an account.

.DESCRIPTION
    Part A  Back up a GPO, delete it, restore it, re-link it (links are NOT in a backup).
    Part B  Enable the AD Recycle Bin (PERMANENT for the forest), create a disabled test user,
            delete it, find it in the bin, restore it, then remove it.
    Part C  Unlock a locked-out account and show who caused the lockout (Event 4740).
    Run the parts one at a time and read the output of each.

.NOTES
    Lab use only. Source: Lessons 25 and 27 of the author's learning log. The commands were
    run in the lab; this script file was assembled afterwards with AI assistance (Claude) and
    has not yet been re-run end to end as a file.
    NOT covered by this lab: file backup and restore, System State backup, authoritative restore.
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
    Enable-ADOptionalFeature 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target (Get-ADDomain).DNSRoot -Confirm
    Start-Sleep 15
    New-ADUser -Name 'Test Restore' -SamAccountName trestore -Path "OU=IT,OU=Users,OU=WBLab,$DomainDN" -Enabled $false
    Remove-ADUser trestore -Confirm:$false
    Get-ADObject -Filter 'samAccountName -eq "trestore"' -IncludeDeletedObjects | Select-Object Name, Deleted
    Get-ADObject -Filter 'samAccountName -eq "trestore"' -IncludeDeletedObjects | Restore-ADObject
    Get-ADUser trestore | Select-Object Name, DistinguishedName, Enabled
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
