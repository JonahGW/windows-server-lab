# 01 - Hyper-V and the Windows Server 2025 VM

**Goal:** a Windows Server 2025 evaluation VM (`WS-DC01`) on a Windows 11 Pro laptop, ready to become a domain controller.
**Scope:** lab VM, 8 GB host, evaluation licence (180 days). Not a production build.

## Steps

1. **Get the right ISO.** Use the *Evaluation* download (file name contains `SERVER_EVAL`). Two earlier downloads named `...LOF_PACKAGES_OEM.iso` were Languages and Optional Features packs. Check any ISO before using it:
   ```powershell
   $m = Mount-DiskImage -ImagePath C:\WANJRU\ISO\<file>.iso -PassThru
   $drive = ($m | Get-Volume).DriveLetter
   Test-Path "${drive}:\sources\install.wim"      # must be True
   Dismount-DiskImage -ImagePath C:\WANJRU\ISO\<file>.iso | Out-Null
   ```
2. **Enable Hyper-V** (restart afterwards):
   ```powershell
   Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart
   ```
3. **Create the VM** - see [`scripts/host/01-create-lab-vms.ps1`](../scripts/host/01-create-lab-vms.ps1). Generation 2, 2 CPUs, 50 GB dynamic disk, Dynamic Memory.
   ![New-VM](img/g01-new-vm.png)
4. **Install** Windows Server 2025 Standard Evaluation (Desktop Experience) from the ISO.
   ![Server desktop with the evaluation watermark](img/g01-server-desktop.png)
5. **Name and time zone** (inside the VM):
   ```powershell
   Set-TimeZone -Id 'E. Africa Standard Time'
   Rename-Computer -NewName WS-DC01 -Restart
   ```
6. **Checkpoint** (on the *host*, not in the VM):
   ```powershell
   Checkpoint-VM -Name WS-DC01 -SnapshotName 'W1-clean-install'
   ```
   ![Checkpoints](img/g01-checkpoints.png)

## Problems met
- `Start-VM` failed with `0x8007000E` (not enough memory) when Chrome and background services held the RAM. Fixed with Dynamic Memory and by stopping MySQL80 and WSL. See [RCA-02](../troubleshooting-logs/RCA-02-vm-paused-critical-host-disk-full.md) for a later, related problem.
- Pasting into the VM window is unreliable; use the window's *Clipboard > Type clipboard text* or PowerShell Direct (`Invoke-Command -VMName`).
