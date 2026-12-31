<#
.SYNOPSIS
    Creates the lab OU structure and the four department security groups.

.DESCRIPTION
    Builds OU=WBLab with Users (IT, Operations, Finance, Management), Computers,
    Groups and ServiceAccounts (nine OUs in all), then four global security
    groups GG-IT, GG-Operations, GG-Finance and GG-Management.
    Safe to re-run: existing OUs and groups are skipped.

.NOTES
    Lab use only (domain wblab.local). Run on the domain controller as a domain admin.
    Source: Lesson 22 of the author's learning log. The commands were run in the lab;
    this file was assembled afterwards with AI assistance (Claude) and was then re-run piece by piece (see TEST STATUS). Review it before you rely on it.

    TEST STATUS: Run on 31 Dec 2026 against the finished lab (-WhatIf): all 9 OUs and 4 groups reported 'Exists', no errors. The CREATE path was not exercised.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$DomainDN = 'DC=wblab,DC=local',
    [string[]]$Departments = @('IT','Operations','Finance','Management')
)

Import-Module ActiveDirectory

function New-OuIfMissing {
    param([string]$Name, [string]$Path)
    $dn = "OU=$Name,$Path"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($dn, 'Create OU')) {
            # ProtectedFromAccidentalDeletion stays at its default (True)
            New-ADOrganizationalUnit -Name $Name -Path $Path
            Write-Host "Created $dn"
        }
    } else { Write-Host "Exists  $dn" }
}

# Top-level OU and its children
New-OuIfMissing -Name 'WBLab' -Path $DomainDN
$root = "OU=WBLab,$DomainDN"
foreach ($ou in 'Users','Computers','Groups','ServiceAccounts') { New-OuIfMissing -Name $ou -Path $root }

# One OU per department under Users
foreach ($dept in $Departments) { New-OuIfMissing -Name $dept -Path "OU=Users,$root" }

# Global security groups, one per department
foreach ($dept in $Departments) {
    $g = "GG-$dept"
    if (-not (Get-ADGroup -Filter "Name -eq '$g'" -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($g, 'Create group')) {
            New-ADGroup -Name $g -GroupScope Global -GroupCategory Security -Path "OU=Groups,$root"
            Write-Host "Created group $g"
        }
    } else { Write-Host "Exists  group $g" }
}

# Check
Get-ADOrganizationalUnit -Filter * -SearchBase $root | Select-Object Name, DistinguishedName
Get-ADGroup -Filter "Name -like 'GG-*'" | Select-Object Name, GroupScope, GroupCategory
