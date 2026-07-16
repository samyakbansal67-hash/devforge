# PC Health Scanner — Plan & Research

A Windows app that scans the whole PC (system files, drives, updates, drivers,
errors, startup, security) and gives step-by-step fix instructions for every
problem it finds. **100% local — no API keys, no cloud, no cost.**

---

## 1. Similar apps that already exist (market research)

| App | What it does | Free? | Gap we can fill |
|---|---|---|---|
| **CCleaner Health Check** | Junk cleanup, startup, updates | Freemium | Doesn't check system file corruption or drivers; pushes paid upgrade |
| **HWiNFO** | Deep hardware sensors/specs | Free | Info only — no "here's how to fix it" steps |
| **Speccy** | System spec overview | Free | No problem detection at all |
| **Glary Utilities** | 20+ maintenance tools | Freemium | Overwhelming for beginners, lots of upsell |
| **Windows PC Health Check** (Microsoft) | Win11 readiness, basic health | Free | Very shallow, no repair guidance |
| **DISMTools** (open source) | GUI for DISM image repair | Free | Power-user tool, not a full PC scan |
| **WinRepairTool / WindowsRepairScript** (open source) | Run SFC/DISM/CHKDSK | Free | Just runs commands, no report or explanations |

**The gap:** nothing free combines *full scan → plain-English report → guided
step-by-step fixes* without ads/upsells. That's our app.

## 2. Why no API key is needed

Everything the app needs is already built into Windows:

- **WMI/CIM** (`Get-CimInstance`) — hardware, OS, drivers, startup, battery
- **SFC** (`sfc /scannow`) — finds & repairs corrupted/deleted system files
- **DISM** (`DISM /Online /Cleanup-Image /RestoreHealth`) — repairs the Windows image itself
- **CHKDSK** — disk error scan/repair
- **Storage cmdlets** (`Get-PhysicalDisk`, `Get-Volume`) — SMART health, free space
- **Windows Update COM API** (`Microsoft.Update.Session`) — pending updates, no key
- **Event Log** (`Get-WinEvent`) — crashes, disk errors, BSOD history
- **Defender cmdlets** (`Get-MpComputerStatus`) — antivirus status

No AI/LLM is required for the scan itself. The "fix steps" come from a
built-in knowledge base (each check ships with its own fix instructions).

## 3. Architecture (two phases)

### Phase 1 — v1 (in this folder, done)
PowerShell scan engine + HTML report. Zero install, runs on any Windows 10/11
PC. Double-click `Run-Scanner.bat` → get `PC-Health-Report.html`.

### Phase 2 — real Windows GUI app
Wrap the same engine in a desktop shell. Recommended: **Tauri v2**
(HTML/CSS/JS UI + tiny ~5 MB installer, uses Windows' built-in WebView2) or
**C# WinUI 3** if you prefer native Microsoft tooling. Electron works too but
ships ~150 MB. The GUI calls the same PowerShell/WMI checks and renders the
report live, with "Fix it" buttons that run the repair commands (with UAC
elevation prompts).

## 4. Full feature list (what to add over time)

**Scanning**
- [x] OS / hardware inventory (CPU, RAM, motherboard, GPU)
- [x] Drive health (SMART status) + free-space warnings
- [x] Corrupted/deleted system file detection (SFC + DISM, opt-in deep scan)
- [x] Pending Windows Updates + recently installed updates
- [x] Broken / missing drivers (devices with error codes)
- [x] Critical errors & disk errors from Event Log (last 7 days)
- [x] BSOD / crash-dump history (minidumps)
- [x] Startup program list (boot slowdown)
- [x] Temp-file / junk size estimate
- [x] Windows Defender / antivirus status
- [x] Battery health (laptops)
- [ ] CPU/GPU temperature monitoring (needs LibreHardwareMonitor lib — still local & free)
- [ ] Network speed / DNS health test
- [ ] Installed-software inventory + versions with known-vulnerable flag
- [ ] Registry issue scan (orphaned entries)
- [ ] Duplicate / large-file finder (WinDirStat-style treemap)

**Fixing**
- [x] Step-by-step fix instructions per issue in the report
- [ ] One-click "Fix" buttons (run SFC/DISM/cleanmgr with elevation)
- [ ] Restore-point creation before any fix (safety)
- [ ] Scheduled weekly scan + desktop notification
- [ ] Before/after health score comparison

**Experience**
- [x] Health score 0–100
- [ ] Scan history / trends over time
- [ ] Dark/light theme GUI
- [ ] Export report as PDF
- [ ] Portable .exe (no install)

## 5. Roadmap

1. **Week 1–2:** Use v1 script, refine checks and fix-steps wording.
2. **Week 3–4:** Learn Tauri basics; build shell that runs the engine and shows the HTML report in-app.
3. **Week 5+:** Add one-click fixes with elevation + restore points, scheduling, history.
