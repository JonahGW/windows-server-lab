# RCA-02 - Client VM in `PausedCritical`: the host disk was full

| | |
|---|---|
| **Environment** | Hyper-V on a Windows 11 Pro laptop, drive C: 237.7 GB, VMs `WS-DC01` and `WIN11-C01` with several checkpoints |
| **Detected** | VM window showed no pointer and no desktop; `Get-VM` showed the state |
| **Impact** | Client unusable for part of a morning; server kept running; no data loss seen |
| **Status** | Fixed; one question open (below) |

## Symptom
`Get-VM WIN11-C01` -> **State `PausedCritical`**, heartbeat `Unknown`.
![PausedCritical](img/rca2-pausedcritical.png)

## Investigation
`Get-Volume -DriveLetter C` showed **0 GB free of 237.7 GB**.
![Disk full](img/rca2-disk-full.png)
The largest files were VM disks: client checkpoint disks **17.1 GB** and **14.9 GB**; server base disk **15.7 GB** plus checkpoint disks **9.5, 8.2 and 7.4 GB**. Two lab ISOs added **15.25 GB**. Downloads held only small files.

## Root cause
The host volume ran out of space. Hyper-V pauses a VM (`PausedCritical`) when it cannot write to its disk. The space was consumed mainly by **checkpoint (differencing) disks that keep growing**, plus the two installer ISOs left on the drive.

## Fix
1. Detached the ISOs from both VMs (`Set-VMDvdDrive -Path $null`) and deleted them: **15.3 GB free**.
2. `Resume-VM WIN11-C01` brought the client back. Free space then settled at 14.43 GB.
![After clean-up](img/rca2-after-cleanup.png)

## Open question
The client's newest checkpoint disk reached 17.1 GB although the VM had been idle for hours. I did **not** find out what wrote that much; I did not inspect the guest disk.

## Prevention
- Keep drive C: above 10 GB free; check with `Get-Volume` (it is in `stop-lab.ps1`).
- Delete installer ISOs after the install.
- Take fewer checkpoints and **merge old ones with the VMs off** (not done yet: merging needs free space itself).
- Do not leave personal media on the VM drive.

## Evidence
Lesson 25 of the learning log, Figures 25.13 to 25.15.
