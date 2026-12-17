param([string]$Metric)
$ErrorActionPreference = 'SilentlyContinue'
$sysSerial = $null; $sysTokens = @(); $winHealth = $null; $diskObj = $null
if ($Metric -eq 'disk') {
    try {
        $part = Get-Partition -DriveLetter C -ErrorAction Stop
        $diskObj = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
        $winHealth = $diskObj.HealthStatus
        if ($diskObj.SerialNumber) { $sysSerial = $diskObj.SerialNumber.Trim() }
        $sysTokens = ($diskObj.FriendlyName -replace 'NVMe|SCSI|Disk|Device|ATA', '' -split '\s+') | Where-Object { $_.Length -ge 3 }
    } catch {}
}
function Get-HealthFromHw($hwItem) {
    $hwItem.Update(); $sp = $null
    foreach ($s in $hwItem.Sensors) {
        if ($s.SensorType -eq 'Level') {
            if ($s.Name -eq 'Percentage Used' -and $s.Value -ge 0) { return [math]::Round(100 - $s.Value, 0) }
            if ($s.Name -match 'Remaining Life|Health|Wear' -and $s.Value -ge 0) { return [math]::Round($s.Value, 0) }
            if ($s.Name -eq 'Available Spare' -and $s.Value -ge 0 -and $sp -eq $null) { $sp = [math]::Round($s.Value, 0) }
        }
    }
    return $sp
}
$val = $null; $fallbackTemp = $null; $fallbackDisk = $null
try {
    Add-Type -Path "$PSScriptRoot\LibreHardwareMonitorLib.dll" -ErrorAction Stop
    $comp = New-Object LibreHardwareMonitor.Hardware.Computer
    if ($Metric -eq 'disk') { $comp.IsStorageEnabled = $true }
    if ($Metric -eq 'temp') { $comp.IsCpuEnabled = $true; $comp.IsMotherboardEnabled = $true }
    $comp.Open()
    foreach ($hw in $comp.Hardware) {
        if ($Metric -eq 'temp') {
            $hw.Update()
            foreach ($sub in $hw.SubHardware) { $sub.Update() }
            $all = @($hw.Sensors) + @($hw.SubHardware | ForEach-Object { $_.Sensors })
            foreach ($s in $all) {
                if ($s.SensorType -eq 'Temperature' -and $s.Value -gt 0 -and $s.Value -lt 130) {
                    if ($s.Name -match 'Package|Tctl|Tdie|Core Average|CPU') { $val = [math]::Round($s.Value, 1); break }
                    if ($fallbackTemp -eq $null) { $fallbackTemp = [math]::Round($s.Value, 1) }
                }
            }
            if ($val -ne $null) { break }
        }
        if ($Metric -eq 'disk') {
            $hVal = Get-HealthFromHw $hw
            if ($hVal -ne $null) {
                if ($fallbackDisk -eq $null) { $fallbackDisk = $hVal }
                $isMatch = $false
                if ($sysSerial -and ($hw.Identifier.ToString() -match [regex]::Escape($sysSerial) -or ($hw | Get-Member -Name SerialNumber -ErrorAction SilentlyContinue) -and $hw.SerialNumber -like "*$sysSerial*")) { $isMatch = $true }
                if (-not $isMatch -and $sysTokens.Count -gt 0) {
                    if (($sysTokens | Where-Object { $hw.Name -like "*$_*" }).Count -ge 1) { $isMatch = $true }
                }
                if ($isMatch) { $val = $hVal; break }
            }
        }
    }
    $comp.Close()
} catch {}
if ($val -eq $null -and $Metric -eq 'temp') { $val = $fallbackTemp }
if ($val -eq $null -and $Metric -eq 'temp') {
    try {
        $wmiTemps = Get-CimInstance -Namespace root/WMI -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop | ForEach-Object { [math]::Round(($_.CurrentTemperature - 2732) / 10, 1) } | Where-Object { $_ -gt 20 -and $_ -lt 125 }
        if ($wmiTemps) { $val = ($wmiTemps | Measure-Object -Maximum).Maximum }
    } catch {}
}
if ($val -eq $null -and $Metric -eq 'disk') { $val = $fallbackDisk }
if ($val -eq $null -and $Metric -eq 'disk' -and $diskObj) {
    try {
        $rel = $diskObj | Get-StorageReliabilityCounter -ErrorAction Stop
        if ($rel.Wear -ne $null -and $rel.Wear -ge 0 -and $rel.Wear -le 100) { $val = [math]::Round(100 - $rel.Wear, 0) }
    } catch {}
}
if ($val -eq $null -and $Metric -eq 'disk' -and $winHealth) { if ($winHealth -eq 'Healthy') { $val = 101 } else { $val = 102 } }
if ($val -ne $null) { $val.ToString([System.Globalization.CultureInfo]::InvariantCulture) } else { "-1" }