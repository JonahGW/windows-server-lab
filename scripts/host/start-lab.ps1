<#
.SYNOPSIS  Starts the lab: server first, a wait, then the client.
.NOTES
    Why the wait: a freshly started or restored server takes its full memory first; starting
    the client at the same moment failed with an out-of-memory error (0x8007000E) on the
    8 GB lab laptop. Shut down Docker, WSL and MySQL before starting the VMs.
    Run on the Hyper-V host. Source: Lesson 25 of the author's learning log.
#>
param([int]$WaitSeconds = 180)
Start-VM WS-DC01
Start-Sleep -Seconds $WaitSeconds
Start-VM WIN11-C01
Get-VM WS-DC01, WIN11-C01 | Select-Object Name, State, @{n='AssignedMB';e={[math]::Round($_.MemoryAssigned/1MB)}}
