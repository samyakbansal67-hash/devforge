<#
.SYNOPSIS
    PC Health Scanner - full local system scan with fix instructions.
    100% offline. No API keys. Uses only built-in Windows tools.

.USAGE
    Right-click Run-Scanner.bat -> Run as administrator   (recommended)
    or in PowerShell:  .\PCScanner.ps1
    Deep scan (also runs SFC + DISM, takes 10-30 min):
        .\PCScanner.ps1 -DeepScan

.OUTPUT
    PC-Health-Report.html on your Desktop + summary in the console.
#>
param(
    [switch]$DeepScan,
    [string]$OutputPath = [Environment]::GetFolderPath('Desktop')
)

$ErrorActionPreference = 'SilentlyContinue'
$script:Issues = New-Object System.Collections.Generic.List[object]
$script:Sections = New-Object System.Collections.Generic.List[object]
$script:Score = 100

function Add-Issue {
    param(
        [ValidateSet('Critical','Warning','Info')] [string]$Severity,
        [string]$Area,
        [string]$Problem,
        [string[]]$FixSteps,
        [int]$Penalty = 0
    )
    $script:Issues.Add([pscustomobject]@{
        Severity = $Severity; Area = $Area; Problem = $Problem; FixSteps = $FixSteps
    })
    $script:Score = [Math]::Max(0, $script:Score - $Penalty)
}

function Add-Section {
    param([string]$Title, [object]$Rows)   # Rows = array of pscustomobject (Name/Value)
    $script:Sections.Add([pscustomobject]@{ Title = $Title; Rows = $Rows })
}

function Step { param([string]$Msg) Write-Host ("  [*] " + $Msg) -ForegroundColor Cyan }

$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host "        PC HEALTH SCANNER  v1.0" -ForegroundColor Green
Write-Host "   local scan - no internet - no API keys" -ForegroundColor DarkGray
Write-Host "==========================================" -ForegroundColor Green
if (-not $IsAdmin) {
    Write-Host "  NOTE: not running as Administrator - some checks (SFC, disk" -ForegroundColor Yellow
    Write-Host "  events, Defender) will be limited. Re-run as admin for full scan." -ForegroundColor Yellow
    Add-Issue -Severity Info -Area 'Scanner' -Problem 'Scan ran without administrator rights, so some checks were skipped or limited.' `
        -FixSteps @('Right-click Run-Scanner.bat and choose "Run as administrator", then scan again.')
}

# ---------------------------------------------------------------- 1. System
Step "Collecting system information..."
$os  = Get-CimInstance Win32_OperatingSystem
$cs  = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$uptimeDays = 0
if ($os) {
    $uptime = (Get-Date) - $os.LastBootUpTime
    $uptimeDays = [Math]::Round($uptime.TotalDays, 1)
    $ramTotal = [Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $ramFree  = [Math]::Round($os.FreePhysicalMemory / 1MB, 1)
    $ramUsedPct = if ($ramTotal -gt 0) { [Math]::Round((($ramTotal - $ramFree) / $ramTotal) * 100) } else { 0 }

    Add-Section 'System' @(
        [pscustomobject]@{ Name = 'Computer';    Value = "$($cs.Manufacturer) $($cs.Model)" }
        [pscustomobject]@{ Name = 'Windows';     Value = "$($os.Caption) (build $($os.BuildNumber))" }
        [pscustomobject]@{ Name = 'CPU';         Value = $cpu.Name }
        [pscustomobject]@{ Name = 'RAM';         Value = "$ramTotal GB total, $ramFree GB free ($ramUsedPct% used)" }
        [pscustomobject]@{ Name = 'Last reboot'; Value = "$($os.LastBootUpTime)  (up $uptimeDays days)" }
    )

    if ($uptimeDays -gt 14) {
        Add-Issue -Severity Warning -Area 'System' -Penalty 3 `
            -Problem "PC has not been restarted for $uptimeDays days. Long uptimes cause slowdowns and block updates." `
            -FixSteps @('Save your work.', 'Click Start > Power > Restart (not Shut down - Fast Startup makes Shut down skip a real reset).')
    }
    if ($ramUsedPct -ge 90) {
        Add-Issue -Severity Warning -Area 'Memory' -Penalty 5 `
            -Problem "RAM usage is very high ($ramUsedPct%). The PC will feel slow and may freeze." `
            -FixSteps @('Press Ctrl+Shift+Esc to open Task Manager.', 'Sort by the Memory column and close programs you do not need.',
                        'If this is constant, consider adding more RAM.')
    }
}

# ---------------------------------------------------------------- 2. Drives
Step "Checking drives (health + free space)..."
$diskRows = @()
foreach ($pd in (Get-PhysicalDisk)) {
    $diskRows += [pscustomobject]@{ Name = "Disk: $($pd.FriendlyName)"; Value = "$($pd.MediaType), $([Math]::Round($pd.Size/1GB)) GB - Health: $($pd.HealthStatus)" }
    if ($pd.HealthStatus -and $pd.HealthStatus -ne 'Healthy') {
        Add-Issue -Severity Critical -Area 'Drive health' -Penalty 25 `
            -Problem "Drive '$($pd.FriendlyName)' reports SMART health '$($pd.HealthStatus)'. It may be failing - risk of data loss." `
            -FixSteps @('BACK UP your important files to another drive or cloud NOW.',
                        'Open PowerShell as admin and run:  Get-PhysicalDisk | Get-StorageReliabilityCounter  to see error counters.',
                        'Plan to replace the drive; a drive that leaves "Healthy" rarely recovers.')
    }
}
foreach ($vol in (Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' })) {
    $freePct = if ($vol.Size -gt 0) { [Math]::Round(($vol.SizeRemaining / $vol.Size) * 100) } else { 100 }
    $diskRows += [pscustomobject]@{ Name = "Volume $($vol.DriveLetter):"; Value = "$([Math]::Round($vol.SizeRemaining/1GB,1)) GB free of $([Math]::Round($vol.Size/1GB,1)) GB ($freePct% free)" }
    if ($freePct -lt 10) {
        $sev = if ($freePct -lt 5) { 'Critical' } else { 'Warning' }
        Add-Issue -Severity $sev -Area 'Disk space' -Penalty $(if ($freePct -lt 5) { 12 } else { 6 }) `
            -Problem "Drive $($vol.DriveLetter): is almost full (only $freePct% free). Windows needs ~15% free to run well and install updates." `
            -FixSteps @('Open Settings > System > Storage and turn on Storage Sense.',
                        'Run Disk Cleanup: press Win+R, type  cleanmgr  , pick the drive, tick all boxes, click OK.',
                        'Uninstall unused apps: Settings > Apps > Installed apps.',
                        'Move large files (videos, downloads) to another drive or external disk.')
    }
}
if ($diskRows.Count -gt 0) { Add-Section 'Drives' $diskRows }

# ---------------------------------------------------------------- 3. System files (SFC / DISM)
Step "Checking system file integrity..."
if ($DeepScan -and $IsAdmin) {
    Write-Host "      Running SFC /scannow (this can take 10-20 minutes)..." -ForegroundColor DarkGray
    $sfcOut = (& "$env:windir\System32\sfc.exe" /scannow) -join "`n"
    if ($sfcOut -match 'found corrupt files and successfully repaired') {
        Add-Issue -Severity Info -Area 'System files' `
            -Problem 'SFC found corrupted/missing system files and repaired them automatically.' `
            -FixSteps @('Restart the PC to finish the repair.')
    } elseif ($sfcOut -match 'found corrupt files but was unable to fix') {
        Add-Issue -Severity Critical -Area 'System files' -Penalty 20 `
            -Problem 'SFC found corrupted system files it could NOT repair.' `
            -FixSteps @('Open PowerShell as admin and run:  DISM /Online /Cleanup-Image /RestoreHealth',
                        'When it finishes, run  sfc /scannow  again.',
                        'Restart the PC. If it still fails, details are in C:\Windows\Logs\CBS\CBS.log.')
    }
    Add-Section 'System file scan (SFC)' @([pscustomobject]@{ Name = 'Result'; Value = ($sfcOut -split "`n" | Where-Object { $_ -match 'violation|corrupt|repair' } | Select-Object -First 2) -join ' ' })
} else {
    Add-Issue -Severity Info -Area 'System files' `
        -Problem 'Deep system-file scan (SFC/DISM) was skipped - it is opt-in because it takes 10-30 minutes.' `
        -FixSteps @('To check for deleted/corrupted system files, run:  .\PCScanner.ps1 -DeepScan  as administrator,',
                    'or run manually in an admin PowerShell:  sfc /scannow   then if needed   DISM /Online /Cleanup-Image /RestoreHealth')
}

# ---------------------------------------------------------------- 4. Windows Update
Step "Checking Windows Update (local COM API)..."
$lastFix = Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 1
$updRows = @()
if ($lastFix) { $updRows += [pscustomobject]@{ Name = 'Last update installed'; Value = "$($lastFix.HotFixID) on $($lastFix.InstalledOn)" } }
try {
    $searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $pending = $searcher.Search("IsInstalled=0 and IsHidden=0").Updates
    $updRows += [pscustomobject]@{ Name = 'Pending updates'; Value = $pending.Count }
    if ($pending.Count -gt 0) {
        $names = @(); foreach ($u in $pending) { $names += $u.Title }
        Add-Issue -Severity Warning -Area 'Windows Update' -Penalty ([Math]::Min(10, $pending.Count * 2)) `
            -Problem "$($pending.Count) update(s) waiting to be installed: $(($names | Select-Object -First 3) -join '; ')..." `
            -FixSteps @('Open Settings > Windows Update.', 'Click "Install all" / "Download & install".', 'Restart when asked - updates only finish after a restart.')
    }
} catch {
    $updRows += [pscustomobject]@{ Name = 'Pending updates'; Value = 'Could not query (Windows Update service may be stopped)' }
}
if ($lastFix -and $lastFix.InstalledOn -lt (Get-Date).AddDays(-45)) {
    Add-Issue -Severity Warning -Area 'Windows Update' -Penalty 8 `
        -Problem "No update installed since $($lastFix.InstalledOn.ToShortDateString()) (over 45 days). Missing security patches." `
        -FixSteps @('Open Settings > Windows Update and click "Check for updates".',
                    'If it errors, run the troubleshooter: Settings > System > Troubleshoot > Other troubleshooters > Windows Update.')
}
if ($updRows.Count -gt 0) { Add-Section 'Windows Update' $updRows }

# ---------------------------------------------------------------- 5. Drivers / devices
Step "Checking for broken or missing drivers..."
$badDevices = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 -and $null -ne $_.ConfigManagerErrorCode }
if ($badDevices) {
    foreach ($d in ($badDevices | Select-Object -First 10)) {
        Add-Issue -Severity Warning -Area 'Drivers' -Penalty 4 `
            -Problem "Device '$($d.Name)' has a problem (error code $($d.ConfigManagerErrorCode)) - its driver is missing, broken, or disabled." `
            -FixSteps @('Press Win+X and open Device Manager.', "Find '$($d.Name)' (it will have a yellow warning icon).",
                        'Right-click it > Update driver > Search automatically.',
                        'If that fails, right-click > Uninstall device, then restart - Windows reinstalls it.',
                        "Still broken? Download the driver from the PC/motherboard maker's website.")
    }
}
Add-Section 'Drivers' @([pscustomobject]@{ Name = 'Devices with driver problems'; Value = (@($badDevices).Count) })

# ---------------------------------------------------------------- 6. Event log errors & BSOD
Step "Scanning event logs for critical errors (last 7 days)..."
$since = (Get-Date).AddDays(-7)
$sysErrors = Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1,2; StartTime = $since } -MaxEvents 500
$diskErrors = @($sysErrors | Where-Object { $_.ProviderName -match 'disk|ntfs|volmgr|storahci' })
$evRows = @([pscustomobject]@{ Name = 'Critical/Error events (7 days)'; Value = @($sysErrors).Count })
if (@($sysErrors).Count -gt 0) {
    $topProviders = $sysErrors | Group-Object ProviderName | Sort-Object Count -Descending | Select-Object -First 3
    $evRows += [pscustomobject]@{ Name = 'Most frequent sources'; Value = (($topProviders | ForEach-Object { "$($_.Name) ($($_.Count)x)" }) -join ', ') }
}
if (@($sysErrors).Count -gt 50) {
    Add-Issue -Severity Warning -Area 'Stability' -Penalty 6 `
        -Problem "$(@($sysErrors).Count) critical/error events in the System log this week - something is repeatedly failing." `
        -FixSteps @('Press Win+R, type  eventvwr  , open Windows Logs > System.',
                    'Filter by Critical + Error and look at the most repeated source.',
                    'Search the exact Event ID + source name online for the specific fix.')
}
if ($diskErrors.Count -gt 0) {
    Add-Issue -Severity Critical -Area 'Disk errors' -Penalty 15 `
        -Problem "$($diskErrors.Count) disk/NTFS error events found - possible file-system corruption or a failing drive." `
        -FixSteps @('Back up important files first.',
                    'Open Command Prompt as admin and run:  chkdsk C: /f /r',
                    'Type Y when asked to schedule at restart, then restart the PC (scan can take over an hour).')
}
$dumps = Get-ChildItem "$env:windir\Minidump" -Filter *.dmp | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-30) }
$evRows += [pscustomobject]@{ Name = 'Blue-screen crashes (30 days)'; Value = @($dumps).Count }
if (@($dumps).Count -gt 0) {
    Add-Issue -Severity Critical -Area 'Stability' -Penalty 12 `
        -Problem "$(@($dumps).Count) blue-screen (BSOD) crash dump(s) in the last 30 days." `
        -FixSteps @('Download the free tool "BlueScreenView" (NirSoft) or "WinDbg" (Microsoft Store) and open C:\Windows\Minidump.',
                    'Note the driver/module named in the crash.',
                    'Update or reinstall that driver; if crashes started recently, uninstall the last thing you installed.',
                    'Also test RAM: press Win+R, type  mdsched  , restart and let it test.')
}
Add-Section 'Stability (event logs)' $evRows

# ---------------------------------------------------------------- 7. Security (Defender)
Step "Checking security status..."
$mp = Get-MpComputerStatus
if ($mp) {
    Add-Section 'Security' @(
        [pscustomobject]@{ Name = 'Real-time protection'; Value = $mp.RealTimeProtectionEnabled }
        [pscustomobject]@{ Name = 'Antivirus signatures age'; Value = "$($mp.AntivirusSignatureAge) day(s)" }
        [pscustomobject]@{ Name = 'Last quick scan'; Value = $mp.QuickScanEndTime }
    )
    if (-not $mp.RealTimeProtectionEnabled) {
        Add-Issue -Severity Critical -Area 'Security' -Penalty 20 `
            -Problem 'Real-time antivirus protection is OFF. The PC is exposed to malware.' `
            -FixSteps @('Open Settings > Privacy & security > Windows Security > Virus & threat protection.',
                        'Click "Manage settings" and turn Real-time protection ON.',
                        'If another antivirus disabled it, make sure that antivirus is actually running and updated.')
    }
    if ($mp.AntivirusSignatureAge -gt 7) {
        Add-Issue -Severity Warning -Area 'Security' -Penalty 8 `
            -Problem "Antivirus definitions are $($mp.AntivirusSignatureAge) days old." `
            -FixSteps @('Open Windows Security > Virus & threat protection > Protection updates > Check for updates.')
    }
}

# ---------------------------------------------------------------- 8. Startup programs
Step "Listing startup programs..."
$startup = @(Get-CimInstance Win32_StartupCommand)
Add-Section 'Startup programs' @(
    [pscustomobject]@{ Name = 'Programs starting with Windows'; Value = $startup.Count }
    [pscustomobject]@{ Name = 'List'; Value = (($startup | Select-Object -First 15 | ForEach-Object { $_.Name }) -join ', ') }
)
if ($startup.Count -gt 10) {
    Add-Issue -Severity Warning -Area 'Performance' -Penalty 4 `
        -Problem "$($startup.Count) programs launch at startup - this slows down boot noticeably." `
        -FixSteps @('Press Ctrl+Shift+Esc > Startup apps tab.',
                    'Right-click and Disable anything you do not need immediately at boot (updaters, chat apps, launchers).',
                    'Do NOT disable your antivirus or audio/graphics drivers.')
}

# ---------------------------------------------------------------- 9. Junk / temp files
Step "Measuring temp/junk files..."
$tempBytes = 0
foreach ($p in @($env:TEMP, "$env:windir\Temp")) {
    $tempBytes += (Get-ChildItem $p -Recurse -Force | Measure-Object Length -Sum).Sum
}
$tempGB = [Math]::Round($tempBytes / 1GB, 2)
Add-Section 'Junk files' @([pscustomobject]@{ Name = 'Temp folders size'; Value = "$tempGB GB" })
if ($tempGB -gt 2) {
    Add-Issue -Severity Info -Area 'Junk files' -Penalty 2 `
        -Problem "$tempGB GB of temporary files can be safely removed." `
        -FixSteps @('Press Win+R, type  cleanmgr  , select drive C:, tick all boxes, OK.',
                    'Or Settings > System > Storage > Temporary files > Remove files.')
}

# ---------------------------------------------------------------- 10. Battery (laptops)
$battery = Get-CimInstance Win32_Battery
if ($battery) {
    Step "Checking battery health..."
    Add-Section 'Battery' @([pscustomobject]@{ Name = 'Status'; Value = "$($battery.Status), charge $($battery.EstimatedChargeRemaining)%" })
    Add-Issue -Severity Info -Area 'Battery' `
        -Problem 'For a full battery wear report (design vs current capacity), Windows can generate one locally.' `
        -FixSteps @('Open Command Prompt as admin and run:  powercfg /batteryreport',
                    'Open the HTML file it creates and compare "Design capacity" vs "Full charge capacity" - below ~60% means the battery is worn out.')
}

# ---------------------------------------------------------------- Report
Step "Generating HTML report..."
Add-Type -AssemblyName System.Web
$sevColor = @{ Critical = '#e5484d'; Warning = '#f5a623'; Info = '#4f8ff7' }
$sevOrder = @{ Critical = 0; Warning = 1; Info = 2 }
$sorted = $script:Issues | Sort-Object { $sevOrder[$_.Severity] }
$scoreColor = if ($script:Score -ge 80) { '#2fbf71' } elseif ($script:Score -ge 60) { '#f5a623' } else { '#e5484d' }

$issueHtml = ""
foreach ($i in $sorted) {
    $steps = ($i.FixSteps | ForEach-Object { "<li>$([System.Web.HttpUtility]::HtmlEncode($_))</li>" }) -join ""
    $issueHtml += @"
<div class="issue">
  <div class="issue-head"><span class="badge" style="background:$($sevColor[$i.Severity])">$($i.Severity)</span>
  <b>$([System.Web.HttpUtility]::HtmlEncode($i.Area))</b></div>
  <p>$([System.Web.HttpUtility]::HtmlEncode($i.Problem))</p>
  <details><summary>How to fix (step by step)</summary><ol>$steps</ol></details>
</div>
"@
}
if (-not $issueHtml) { $issueHtml = "<p style='color:#2fbf71;font-size:18px'>No problems found. Your PC looks healthy!</p>" }

$sectionHtml = ""
foreach ($s in $script:Sections) {
    $rows = ($s.Rows | ForEach-Object { "<tr><td>$([System.Web.HttpUtility]::HtmlEncode([string]$_.Name))</td><td>$([System.Web.HttpUtility]::HtmlEncode([string]$_.Value))</td></tr>" }) -join ""
    $sectionHtml += "<h3>$($s.Title)</h3><table>$rows</table>"
}

$html = @"
<!DOCTYPE html><html><head><meta charset="utf-8"><title>PC Health Report</title><style>
body{font-family:Segoe UI,Arial,sans-serif;background:#0f1115;color:#e6e6e6;max-width:900px;margin:30px auto;padding:0 16px}
h1{margin-bottom:0}.sub{color:#9aa0a6}table{border-collapse:collapse;width:100%;margin:8px 0 20px}
td{border-bottom:1px solid #2a2e37;padding:6px 10px;vertical-align:top}td:first-child{color:#9aa0a6;width:260px}
.score{font-size:64px;font-weight:700;color:$scoreColor}.issue{background:#171a21;border:1px solid #2a2e37;border-radius:10px;padding:12px 16px;margin:12px 0}
.badge{color:#fff;border-radius:6px;padding:2px 10px;font-size:12px;margin-right:8px}
details{margin-top:6px}summary{cursor:pointer;color:#4f8ff7}ol{margin:8px 0}li{margin:4px 0}
h2{border-bottom:1px solid #2a2e37;padding-bottom:6px;margin-top:34px}h3{color:#c8cdd4;margin-bottom:2px}
</style></head><body>
<h1>PC Health Report</h1>
<p class="sub">Generated $(Get-Date) on $($env:COMPUTERNAME) - scanned 100% locally, nothing was sent anywhere.</p>
<div><span class="score">$($script:Score)</span><span class="sub"> / 100 health score</span></div>
<h2>Problems found ($(@($sorted).Count))</h2>
$issueHtml
<h2>Full system details</h2>
$sectionHtml
</body></html>
"@

$reportFile = Join-Path $OutputPath 'PC-Health-Report.html'
$html | Out-File -FilePath $reportFile -Encoding UTF8

# ---------------------------------------------------------------- Console summary
Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host ("  HEALTH SCORE: {0}/100" -f $script:Score) -ForegroundColor $(if ($script:Score -ge 80) { 'Green' } elseif ($script:Score -ge 60) { 'Yellow' } else { 'Red' })
Write-Host ("  Problems found: {0}  (Critical: {1}, Warning: {2}, Info: {3})" -f @($sorted).Count,
    @($sorted | Where-Object Severity -eq 'Critical').Count,
    @($sorted | Where-Object Severity -eq 'Warning').Count,
    @($sorted | Where-Object Severity -eq 'Info').Count)
Write-Host "  Full report with fix steps: $reportFile" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Green
Start-Process $reportFile
