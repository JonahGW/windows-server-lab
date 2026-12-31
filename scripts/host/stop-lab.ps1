<#
.SYNOPSIS  Stops the lab cleanly (client first, then the domain controller) and frees the RAM.
.NOTES     Run on the Hyper-V host. Source: Lesson 25 of the author's learning log.
#>
Stop-VM WIN11-C01
Stop-VM WS-DC01
Get-VM WS-DC01, WIN11-C01 | Select-Object Name, State
Get-Volume -DriveLetter C | Select-Object @{n='FreeGB';e={[math]::Round($_.SizeRemaining/1GB,1)}}
