# RCA-01 - Domain controller advertised an address clients cannot reach

| | |
|---|---|
| **Environment** | Lab domain `wblab.local`, single DC `WS-DC01` with two NICs (Default Switch for internet, internal `LabNet`) |
| **Detected** | After promotion, by reading the DNS answers for the DC's name |
| **Impact** | Potential only: no client existed yet. A client on LabNet could have been given `192.168.218.34`, which it cannot reach. Not observed |
| **Status** | Fixed (workaround) |

## Symptom
`Resolve-DnsName ws-dc01.wblab.local` returned **two** addresses: `10.10.10.10` (LabNet) and `192.168.218.34` (Internet NIC, DHCP from the Default Switch).
![Both addresses](img/rca1-dns-two-addresses.png)

## Investigation
1. `Set-DnsServerSetting -ListenAddresses ...` failed: that parameter does not exist.
2. `dnscmd /ResetListenAddresses 10.10.10.10` worked and limited the addresses the DNS service listens on.
3. I deleted the extra A record, but **`nltest /dsregdns` registered it again** (Netlogon re-registers all the DC's addresses).
4. I had already turned off DNS registration on the Internet NIC in the adapter settings, yet the address still reappeared. I did not isolate which component re-registered it.

## Root cause
A multi-homed domain controller registers the addresses of **every** network card in DNS. Confirmed by the record coming back after deletion; the exact registering component was not isolated.

## Fix
`Disable-NetAdapter -Name "Internet"` while doing domain work. The lookup then returned only `10.10.10.10`.
![Fixed](img/rca1-dns-fixed.png)

## Prevention
- Give a domain controller **one** NIC, or keep any second NIC disabled while domain labs run.
- If internet is needed in the VM: enable the NIC, do the task, disable it, delete the extra A record and run `nltest /dsregdns` + `ipconfig /registerdns`.
- After promotion, always read the DC's own DNS answers.

## Evidence
Lesson 21 of the learning log, Figures 21.8 and 21.9.
