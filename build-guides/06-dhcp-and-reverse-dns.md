# 06 - DHCP, a reservation and a reverse DNS zone

**Goal:** automatic addressing on the lab network, a fixed address for the client, and address-to-name lookups.
**Script:** [`05-dhcp-and-reverse-dns.ps1`](../scripts/05-dhcp-and-reverse-dns.ps1).
**Scope:** one DHCP server on the single DC; no failover, no gateway.

## Design
| Item | Value |
|---|---|
| Scope | `LabNet` 10.10.10.0/24, range 10.10.10.100 - 10.10.10.150, 8-day leases |
| Options | 6 DNS server 10.10.10.10, 15 DNS domain `wblab.local` (no router option: no gateway) |
| Reservation | `WIN11-C01` -> 10.10.10.110 (by MAC address, inside the scope range) |
| Reverse zone | `10.10.10.in-addr.arpa` (AD-integrated, secure dynamic updates) |

A DHCP server in a domain must be **authorised in Active Directory** (`Add-DhcpServerInDC`) or it will not hand out addresses.

![Scope created](img/g06-dhcp-scope.png)

## Client
Switch the interface to DHCP: `Set-NetIPInterface -InterfaceAlias Ethernet -Dhcp Enabled`. (`Remove-NetIPAddress` then reports that no address matches; that is harmless, switching to DHCP already removed it.) The client received 10.10.10.101 and later the reserved 10.10.10.110 after `ipconfig /release` and `/renew`.
![Lease list](img/g06-client-lease.png)
![Reservation and zones](img/g06-reservation-zone.png)

## Reverse lookups
`Resolve-DnsName` printed something that looked like an answer, but its *Section* column said **Question**. `nslookup 10.10.10.110` said *Non-existent domain* and the zone held no PTR record. Automatic registration did not create them in this lab and I did not find out why, so I added them by hand:
```powershell
Add-DnsServerResourceRecordPtr -ZoneName 10.10.10.in-addr.arpa -Name 110 -PtrDomainName WIN11-C01.wblab.local
Add-DnsServerResourceRecordPtr -ZoneName 10.10.10.in-addr.arpa -Name 10  -PtrDomainName WS-DC01.wblab.local
```
![PTR records and nslookup](img/g06-ptr.png)

## Limits
Single DHCP server, no failover or split scope, no exclusions or policies. The lease list also showed `10.10.10.100` for a host named `DESKTOP-B15AJS9`; I believe it is the laptop's own virtual adapter on LabNet but did not confirm it.
