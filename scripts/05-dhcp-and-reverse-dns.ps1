<#
.SYNOPSIS
    Installs DHCP, authorises it, creates one scope, a reservation and a reverse DNS zone.

.DESCRIPTION
    Scope LabNet 10.10.10.0/24, range .100 to .150, 8-day leases, options: DNS server and
    DNS domain name only (the lab network has no gateway). Reservation for the client by MAC.
    Reverse zone 10.10.10.in-addr.arpa with the PTR records added by hand.

.PARAMETER ClientMac
    MAC address of the client, format 00-15-5d-0f-52-03 (get it from the DHCP lease list).

.NOTES
    Lab use only. Source: Lesson 26 of the author's learning log. The commands were run in
    the lab; this script file was assembled afterwards with AI assistance (Claude) and was then re-run piece by piece (see TEST STATUS).
    In the lab the PTR records were NOT created automatically even with secure dynamic
    updates turned on, so they were added manually (last section). The cause was not found.
    One DHCP server only: there is no failover or split scope.
    Re-run test (31 Dec 2026): the first version failed with 'already exists' errors on a
    finished lab and ignored -WhatIf; this version checks first and honours -WhatIf.
    (Get-DhcpServerv4Reservation cannot take -ScopeId and -IPAddress together, so it is filtered.)

    TEST STATUS: Run on 31 Dec 2026 with -WhatIf against the finished lab: scope, reservation and zone reported 'already exists - skipped' (two bugs found and fixed). The CREATE path was not exercised.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$ClientMac,
    [string]$ServerFqdn  = 'WS-DC01.wblab.local',
    [string]$ServerIp    = '10.10.10.10',
    [string]$ScopeId     = '10.10.10.0',
    [string]$ReservedIp  = '10.10.10.110',
    [string]$ClientFqdn  = 'WIN11-C01.wblab.local'
)

$zone = '10.10.10.in-addr.arpa'

if ($PSCmdlet.ShouldProcess('DHCP Server role', 'Install, create security groups and restart service')) {
    Install-WindowsFeature DHCP -IncludeManagementTools
    Add-DhcpServerSecurityGroup
    Restart-Service dhcpserver
}
if ($PSCmdlet.ShouldProcess($ServerFqdn, 'Authorise DHCP server in Active Directory')) {
    Add-DhcpServerInDC -DnsName $ServerFqdn -IPAddress $ServerIp      # safe to repeat: only warns if already authorised
}

if (-not (Get-DhcpServerv4Scope -ScopeId $ScopeId -ErrorAction SilentlyContinue)) {
    if ($PSCmdlet.ShouldProcess($ScopeId, 'Create DHCP scope LabNet')) {
        Add-DhcpServerv4Scope -Name 'LabNet' -StartRange 10.10.10.100 -EndRange 10.10.10.150 `
            -SubnetMask 255.255.255.0 -State Active
    }
} else { Write-Host "Scope $ScopeId already exists - skipped" }
if ($PSCmdlet.ShouldProcess($ScopeId, 'Set DNS server and domain name options')) {
    Set-DhcpServerv4OptionValue -ScopeId $ScopeId -DnsServer $ServerIp -DnsDomain 'wblab.local'
}

# Reservation (the address must be inside the scope range)
$haveRes = Get-DhcpServerv4Reservation -ScopeId $ScopeId -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress.IPAddressToString -eq $ReservedIp }
if (-not $haveRes) {
    if ($PSCmdlet.ShouldProcess($ReservedIp, "Reserve for $ClientMac")) {
        Add-DhcpServerv4Reservation -ScopeId $ScopeId -IPAddress $ReservedIp -ClientId $ClientMac `
            -Name 'WIN11-C01' -Description 'Lab client'
    }
} else { Write-Host "Reservation $ReservedIp already exists - skipped" }

# Reverse lookup zone, AD-integrated, with secure dynamic updates
if (-not (Get-DnsServerZone -Name $zone -ErrorAction SilentlyContinue)) {
    if ($PSCmdlet.ShouldProcess($zone, 'Create reverse lookup zone')) {
        Add-DnsServerPrimaryZone -NetworkId '10.10.10.0/24' -ReplicationScope Domain
    }
} else { Write-Host "Zone $zone already exists - skipped" }
if ($PSCmdlet.ShouldProcess($zone, 'Set secure dynamic updates')) {
    Set-DnsServerPrimaryZone -Name $zone -DynamicUpdate Secure
}

# PTR records added by hand (see NOTES)
foreach ($ptr in @{ 110 = $ClientFqdn; 10 = $ServerFqdn }.GetEnumerator()) {
    $exists = Get-DnsServerResourceRecord -ZoneName $zone -Name $ptr.Key -RRType Ptr -ErrorAction SilentlyContinue
    if (-not $exists -and $PSCmdlet.ShouldProcess("$($ptr.Key).$zone", 'Add PTR record')) {
        Add-DnsServerResourceRecordPtr -ZoneName $zone -Name $ptr.Key -PtrDomainName $ptr.Value
    }
}

# Checks
Get-DhcpServerInDC
Get-DhcpServerv4Scope | Select-Object ScopeId, Name, StartRange, EndRange, State
Get-DhcpServerv4OptionValue -ScopeId $ScopeId
Get-DhcpServerv4Reservation -ScopeId $ScopeId
nslookup $ReservedIp $ServerIp
