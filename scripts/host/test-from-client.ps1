<#
.SYNOPSIS
    Runs client-side tests from the host with PowerShell Direct (no network, no clipboard).

.DESCRIPTION
    Tests: (1) join state, (2) policies applied to a user (gpresult), (3) account lockout
    with a made-up wrong password, (4) DNS stopped: forced domain controller lookup.
    The domain admin and the client admin passwords are typed into hidden prompts and kept
    only in memory for the session.

.NOTES
    Lab use only. Source: Lesson 25 of the author's learning log. The commands were run in
    the lab; this script file was assembled afterwards with AI assistance (Claude) and has not
    yet been re-run end to end as a file.
    Run the tests one at a time. Test 3 locks a real lab account: unlock it afterwards with
    Unlock-ADAccount. Test 4 stops DNS: start it again straight away.
    Lab findings: a first-time login still worked about three minutes into a DNS outage
    (Kerberos, probably from the client's cached controller address); a forced lookup failed
    with error 1355.
#>
param(
    [ValidateSet(1,2,3,4)][int]$Test = 1,
    [string]$ClientVm = 'WIN11-C01',
    [string]$DcVm     = 'WS-DC01',
    [string]$TestUser = 'eachieng',
    [string]$LockUser = 'homar'
)

$p = Read-Host 'Client local admin (labadmin) password' -AsSecureString
$c = New-Object System.Management.Automation.PSCredential('.\labadmin', $p)
$q = Read-Host 'Domain Administrator password' -AsSecureString
$d = New-Object System.Management.Automation.PSCredential('WBLAB\Administrator', $q)

switch ($Test) {
1 { Invoke-Command -VMName $ClientVm -Credential $c -ScriptBlock { Get-CimInstance Win32_ComputerSystem | Select-Object Name, Domain, PartOfDomain }
    Invoke-Command -VMName $DcVm -Credential $d -ScriptBlock { Get-ADComputer 'WIN11-C01' | Select-Object Name, DistinguishedName, Enabled } }
2 { Invoke-Command -VMName $ClientVm -Credential $c -ScriptBlock { param($u) gpresult /user "WBLAB\$u" /scope user /r } -ArgumentList $TestUser }
3 { 1..6 | ForEach-Object {
        Invoke-Command -VMName $ClientVm -Credential $c -ScriptBlock { param($u) net use \\WS-DC01\IPC$ /user:"WBLAB\$u" 'NotTheRealPassword1x' 2>&1 } -ArgumentList $LockUser }
    # expect error 1326 five times, then 1909 (locked out)
    Invoke-Command -VMName $DcVm -Credential $d -ScriptBlock { param($u) Get-ADUser $u -Properties LockedOut, BadLogonCount | Select-Object SamAccountName, LockedOut, BadLogonCount } -ArgumentList $LockUser }
4 { Invoke-Command -VMName $DcVm -Credential $d -ScriptBlock { Stop-Service DNS -Force; (Get-Service DNS).Status }
    Invoke-Command -VMName $ClientVm -Credential $c -ScriptBlock { Clear-DnsClientCache; nltest /dsgetdc:wblab.local /force; Resolve-DnsName wblab.local -DnsOnly -ErrorAction Continue }
    Invoke-Command -VMName $DcVm -Credential $d -ScriptBlock { Start-Service DNS; (Get-Service DNS).Status } }
}
