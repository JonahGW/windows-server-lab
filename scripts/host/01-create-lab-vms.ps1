<#
.SYNOPSIS
    Creates the LabNet switch and the two lab VMs on the Hyper-V host.

.DESCRIPTION
    Run on the Windows 11 Pro laptop (the Hyper-V host) in an elevated PowerShell.
    WS-DC01: generation 2, 2 CPUs, 50 GB dynamic disk, Dynamic Memory
             (start 1 GB, minimum 768 MB, maximum 1,792 MB), Default Switch + LabNet.
    WIN11-C01: generation 2, 2 CPUs, 50 GB dynamic disk, virtual TPM, Dynamic Memory
             (start 1 GB, minimum 512 MB, maximum 2 GB), LabNet only.

.NOTES
    Lab use only (8 GB host). Source: Lessons 20, 21, 25 of the author's learning log.
    The commands were run in the lab; this file was assembled afterwards with AI assistance
    (Claude) and has not yet been re-run end to end as a file.
    Use the EVALUATION ISOs: the Server file name contains SERVER_EVAL and the client file
    name contains CLIENTENTERPRISEEVAL. (Two downloads called ...LOF_PACKAGES... were
    Languages and Optional Features packs, not installers.) Check an ISO by mounting it and
    looking for sources\install.wim.
    Windows 11 on 1-2 GB RAM needs the LabConfig bypass (Shift+F10 at setup, set
    HKLM\SYSTEM\Setup\LabConfig BypassRAMCheck, BypassTPMCheck, BypassSecureBootCheck to 1).
    Lab only; never do this on a real machine.
    Keep drive C: above 10 GB free: checkpoints grow and a full disk pauses the VMs.
#>
param(
    [Parameter(Mandatory)][string]$ServerIso,
    [Parameter(Mandatory)][string]$ClientIso,
    [string]$VmPath  = 'C:\WANJRU\VMs',
    [string]$DiskDir = 'C:\WANJRU\VMs\Disks'
)

# Internal switch for the lab network (no gateway, no internet)
if (-not (Get-VMSwitch -Name LabNet -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name LabNet -SwitchType Internal | Out-Null
}

# --- Domain controller
New-VM -Name WS-DC01 -Generation 2 -MemoryStartupBytes 1GB `
    -NewVHDPath "$DiskDir\WS-DC01.vhdx" -NewVHDSizeBytes 50GB -SwitchName 'Default Switch' -Path $VmPath
Set-VM -Name WS-DC01 -ProcessorCount 2
Set-VMMemory -VMName WS-DC01 -DynamicMemoryEnabled $true -StartupBytes 1GB -MinimumBytes 768MB -MaximumBytes 1792MB
Add-VMNetworkAdapter -VMName WS-DC01 -Name LabNic -SwitchName LabNet
Add-VMDvdDrive -VMName WS-DC01 -Path $ServerIso
Set-VMFirmware -VMName WS-DC01 -FirstBootDevice (Get-VMDvdDrive -VMName WS-DC01)

# --- Windows 11 client (LabNet only)
New-VM -Name WIN11-C01 -Generation 2 -MemoryStartupBytes 1GB `
    -NewVHDPath "$DiskDir\WIN11-C01.vhdx" -NewVHDSizeBytes 50GB -SwitchName LabNet -Path $VmPath
Set-VM -Name WIN11-C01 -ProcessorCount 2
Set-VMMemory -VMName WIN11-C01 -DynamicMemoryEnabled $true -StartupBytes 1GB -MinimumBytes 512MB -MaximumBytes 2GB
Set-VMKeyProtector -VMName WIN11-C01 -NewLocalKeyProtector
Enable-VMTPM -VMName WIN11-C01
Add-VMDvdDrive -VMName WIN11-C01 -Path $ClientIso
Set-VMFirmware -VMName WIN11-C01 -FirstBootDevice (Get-VMDvdDrive -VMName WIN11-C01)

Get-VM | Select-Object Name, State, MemoryStartup, ProcessorCount
