<#
.SYNOPSIS
    Tightens the domain password and lockout policy and creates two GPOs.

.DESCRIPTION
    1. Default Domain password policy: minimum length 10, complexity on, maximum age 42 days,
       lockout after 5 bad attempts, lockout duration 15 minutes, observation window 15 minutes.
    2. GPO WB-Users-ScreenLock: screen saver on, password on resume, 600 seconds, scrnsave.scr.
       Linked to OU=Users (all departments).
    3. GPO WB-Restrict-ControlPanel: NoControlPanel = 1 (also blocks the Settings app).
       Linked to Operations, Finance and Management, NOT to IT.

.NOTES
    Lab use only. Source: Lesson 23 of the author's learning log. The commands were run in
    the lab; this script file was assembled afterwards with AI assistance (Claude) and was then re-run piece by piece (see TEST STATUS).
    NoControlPanel at HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer was
    read back from the restored GPO in Lesson 27. The screen-saver registry path below was checked on 31 Dec 2026 with Get-GPRegistryValue
    on the lab GPO (all four values present).
    The password policy affects NEW passwords only.

    TEST STATUS: Run on 31 Dec 2026 against the finished lab, with -WhatIf and then for real (re-applied the same settings, no errors). Policy values and the screen-saver registry values were read back.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Domain   = 'wblab.local',
    [string]$DomainDN = 'DC=wblab,DC=local'
)

Import-Module ActiveDirectory, GroupPolicy

# 1. Password and lockout policy
if ($PSCmdlet.ShouldProcess($Domain, 'Set default domain password policy')) {
    Set-ADDefaultDomainPasswordPolicy -Identity $Domain `
        -MinPasswordLength 10 -ComplexityEnabled $true -MaxPasswordAge '42.00:00:00' `
        -LockoutThreshold 5 -LockoutDuration '00:15:00' -LockoutObservationWindow '00:15:00'
}
Get-ADDefaultDomainPasswordPolicy | Format-List MinPasswordLength, ComplexityEnabled, MaxPasswordAge, LockoutThreshold, LockoutDuration, LockoutObservationWindow

# 2. Screen lock GPO (user settings), linked to OU=Users
$ss = 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop'
if (-not (Get-GPO -Name 'WB-Users-ScreenLock' -ErrorAction SilentlyContinue)) {
    New-GPO -Name 'WB-Users-ScreenLock' -Comment 'Lock screen after 10 minutes of inactivity' | Out-Null
}
Set-GPRegistryValue -Name 'WB-Users-ScreenLock' -Key $ss -ValueName 'ScreenSaveActive'   -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name 'WB-Users-ScreenLock' -Key $ss -ValueName 'ScreenSaverIsSecure' -Type String -Value '1' | Out-Null
Set-GPRegistryValue -Name 'WB-Users-ScreenLock' -Key $ss -ValueName 'ScreenSaveTimeOut'  -Type String -Value '600' | Out-Null
Set-GPRegistryValue -Name 'WB-Users-ScreenLock' -Key $ss -ValueName 'SCRNSAVE.EXE'       -Type String -Value 'scrnsave.scr' | Out-Null
New-GPLink -Name 'WB-Users-ScreenLock' -Target "OU=Users,OU=WBLab,$DomainDN" -ErrorAction SilentlyContinue | Out-Null

# 3. Control Panel restriction GPO, linked to three departments (not IT)
if (-not (Get-GPO -Name 'WB-Restrict-ControlPanel' -ErrorAction SilentlyContinue)) {
    New-GPO -Name 'WB-Restrict-ControlPanel' -Comment 'Non-IT staff cannot open Control Panel or Settings' | Out-Null
}
Set-GPRegistryValue -Name 'WB-Restrict-ControlPanel' `
    -Key 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' `
    -ValueName 'NoControlPanel' -Type DWord -Value 1 | Out-Null
foreach ($dept in 'Operations','Finance','Management') {
    New-GPLink -Name 'WB-Restrict-ControlPanel' -Target "OU=$dept,OU=Users,OU=WBLab,$DomainDN" -ErrorAction SilentlyContinue | Out-Null
}

# Check: which GPOs does each department inherit?
foreach ($dept in 'Finance','IT') {
    "--- $dept inherits:"
    (Get-GPInheritance -Target "OU=$dept,OU=Users,OU=WBLab,$DomainDN").InheritedGpoLinks | Select-Object DisplayName, Enabled
}
