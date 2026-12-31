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
    the lab; this script file was assembled afterwards with AI assistance (Claude) and has
    not yet been re-run end to end as a file.
    In the lab the PTR records were NOT created automatically even with secure dynamic
    updates turned on, so they were added manually (last section). The cause was not found.
    One DHCP server only: there is no failover or split scope.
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

Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerSecurityGroup
Restart-Service dhcpserver
Add-DhcpServerInDC -DnsName $ServerFqdn -IPAddress $ServerIp      # authorise in Active Directory

Add-DhcpServerv4Scope -Name 'LabNet' -StartRange 10.10.10.100 -EndRange 10.10.10.150 `
    -SubnetMask 255.255.255.0 -State Active
Set-DhcpServerv4OptionValue -ScopeId $ScopeId -DnsServer $ServerIp -DnsDomain 'wblab.local'

# Reservation (the address must be inside the scope range)
Add-DhcpServerv4Reservation -ScopeId $ScopeId -IPAddress $ReservedIp -ClientId $ClientMac `
    -Name 'WIN11-C01' -Description 'Lab client'

# Reverse lookup zone, AD-integrated, with secure dynamic updates
Add-DnsServerPrimaryZone -NetworkId '10.10.10.0/24' -ReplicationScope Domain
Set-DnsServerPrimaryZone -Name '10.10.10.in-addr.arpa' -DynamicUpdate Secure

# PTR records added by hand (see NOTES)
Add-DnsServerResourceRecordPtr -ZoneName '10.10.10.in-addr.arpa' -Name 110 -PtrDomainName $ClientFqdn
Add-DnsServerResourceRecordPtr -ZoneName '10.10.10.in-addr.arpa' -Name 10  -PtrDomainName $ServerFqdn

# Checks
Get-DhcpServerInDC
Get-DhcpServerv4Scope | Select-Object ScopeId, Name, StartRange, EndRange, State
Get-DhcpServerv4OptionValue -ScopeId $ScopeId
Get-DhcpServerv4Reservation -ScopeId $ScopeId
nslookup $ReservedIp $ServerIp
