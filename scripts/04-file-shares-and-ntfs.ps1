<#
.SYNOPSIS
    Creates the department shares with NTFS permissions on groups and Access-Based Enumeration.

.DESCRIPTION
    Share layer: Full = Domain Admins, Change = Authenticated Users (broad on purpose).
    NTFS layer (the real rules, set with icacls, inheritance removed):
      Domain Admins and SYSTEM  Full
      GG-<Department>           Modify on its own folder
      GG-Management             Read and Execute on Finance and Operations
      Domain Users              Modify on Public
    Access-Based Enumeration is turned on for the four department shares (Public is left open).

.NOTES
    Lab use only. Source: Lesson 24 of the author's learning log. The commands were run in
    the lab; this script file was assembled afterwards with AI assistance (Claude) and has
    not yet been re-run end to end as a file.
    Test afterwards as a REAL user and only trust the result if the login itself succeeded
    (my first test in the lab was invalid because the logins failed and the next commands ran
    as the administrator).
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Root   = 'C:\Shares',
    [string]$NetBios = 'WBLAB'
)

$depts = 'Finance','Operations','IT','Management'
$shares = $depts + 'Public'

foreach ($s in $shares) {
    $path = Join-Path $Root $s
    if (-not (Test-Path $path)) { New-Item -ItemType Directory -Path $path | Out-Null }

    if (-not (Get-SmbShare -Name $s -ErrorAction SilentlyContinue)) {
        if ($PSCmdlet.ShouldProcess($s, 'Create SMB share')) {
            New-SmbShare -Name $s -Path $path `
                -FullAccess "$NetBios\Domain Admins" -ChangeAccess 'NT AUTHORITY\Authenticated Users' | Out-Null
        }
    }

    # NTFS: reset inheritance, then grant explicit rules. (OI)(CI) = this folder, subfolders and files.
    icacls $path /inheritance:r | Out-Null
    icacls $path /grant "$NetBios\Domain Admins:(OI)(CI)F" "NT AUTHORITY\SYSTEM:(OI)(CI)F" | Out-Null
}

foreach ($d in $depts) {
    icacls (Join-Path $Root $d) /grant "$NetBios\GG-${d}:(OI)(CI)M" | Out-Null
}
foreach ($d in 'Finance','Operations') {
    icacls (Join-Path $Root $d) /grant "$NetBios\GG-Management:(OI)(CI)RX" | Out-Null
}
icacls (Join-Path $Root 'Public') /grant "$NetBios\Domain Users:(OI)(CI)M" | Out-Null

# Hide folders the user cannot open
foreach ($d in $depts) { Set-SmbShare -Name $d -FolderEnumerationMode AccessBased -Force }

Get-SmbShare | Where-Object Name -in $shares | Select-Object Name, Path, FolderEnumerationMode
icacls (Join-Path $Root 'Finance')
