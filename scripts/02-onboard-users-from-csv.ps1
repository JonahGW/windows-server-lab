<#
.SYNOPSIS
    Bulk-creates users from a CSV file, puts each in their department OU and group.

.DESCRIPTION
    Reads a CSV with the columns GivenName, Surname, SamAccountName, Department, Title.
    For each row it creates the user in OU=<Department>,OU=Users,OU=WBLab, adds the user
    to GG-<Department> and forces a password change at first logon.
    The initial password is typed once into a hidden prompt; it is never written to a
    file, the log or the CSV.

.PARAMETER CsvPath
    Path to the CSV file (see sample-users.csv; it holds fictional sample data).

.NOTES
    Lab use only. Source: Lesson 22 of the author's learning log (users from lab-users.csv).
    Commands were run in the lab; this script file was assembled afterwards with AI
    assistance (Claude) and was then re-run piece by piece (see TEST STATUS).
    The column names are reconstructed; compare them with your own CSV.
    Tip from the lab: pasting a long block into a VM window can cut off the last line.
    Run this as a saved .ps1 file instead of pasting it.

    TEST STATUS: Run on 31 Dec 2026 against the finished lab (-WhatIf): all 8 users reported 'already exists', no errors (one parse bug found and fixed). The CREATE path was not exercised.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$CsvPath,
    [string]$DomainDN = 'DC=wblab,DC=local',
    [string]$UpnSuffix = 'wblab.local'
)

Import-Module ActiveDirectory
$users = Import-Csv -Path $CsvPath
if (-not $users) { throw "No rows found in $CsvPath" }

$initialPassword = Read-Host 'Initial password for all new users' -AsSecureString

foreach ($u in $users) {
    $sam  = $u.SamAccountName
    $ouDn = "OU=$($u.Department),OU=Users,OU=WBLab,$DomainDN"

    if (Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue) {
        Write-Warning "Skipping ${sam}: already exists"
        continue
    }
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDn'" -ErrorAction SilentlyContinue)) {
        Write-Warning "Skipping ${sam}: OU $ouDn not found (run 01-create-ou-structure.ps1 first)"
        continue
    }

    if ($PSCmdlet.ShouldProcess($sam, "Create user in $($u.Department)")) {
        New-ADUser -Name "$($u.GivenName) $($u.Surname)" `
                   -GivenName $u.GivenName -Surname $u.Surname `
                   -SamAccountName $sam -UserPrincipalName "$sam@$UpnSuffix" `
                   -Department $u.Department -Title $u.Title `
                   -Path $ouDn -AccountPassword $initialPassword `
                   -ChangePasswordAtLogon $true -Enabled $true
        Add-ADGroupMember -Identity "GG-$($u.Department)" -Members $sam
        Write-Host "Created $sam in $($u.Department)"
    }
}

# Check: enabled users per OU
Get-ADUser -Filter * -SearchBase "OU=Users,OU=WBLab,$DomainDN" -Properties Department |
    Select-Object SamAccountName, Department, Enabled | Sort-Object Department, SamAccountName
