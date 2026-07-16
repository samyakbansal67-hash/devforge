# PC Health Scanner (v1)

Scans your whole Windows PC **100% locally** — no internet needed, no API
keys, no cost — and creates an HTML report with a health score, every problem
found, and **step-by-step instructions to fix each one**.

## What it checks

- System info (Windows version, CPU, RAM usage, uptime)
- Drive health (SMART status) and free space on every drive
- Corrupted / deleted **system files** (SFC + DISM, via `-DeepScan`)
- Windows Updates — pending and recently installed
- Broken or missing **drivers** (devices with error codes)
- Critical errors and **disk errors** in the Event Log (last 7 days)
- Blue-screen (BSOD) crash history
- Windows Defender / antivirus status
- Startup programs slowing down boot
- Temp/junk file size
- Battery health (laptops)

## How to run (on your Windows PC)

1. Download this `pc-scanner` folder to your PC.
2. Right-click **`Run-Scanner.bat`** → **Run as administrator**.
3. Wait 1–2 minutes. The report **`PC-Health-Report.html`** opens automatically
   (it's saved on your Desktop).

### Deep scan (checks for deleted/corrupted system files)

Takes 10–30 minutes because it runs Windows' own SFC scan:

```powershell
# in an ADMIN PowerShell, inside the pc-scanner folder:
.\PCScanner.ps1 -DeepScan
```

## Safe by design

- v1 only **reads** information — it never changes, deletes, or repairs
  anything by itself. All fixes are instructions you perform yourself.
- Nothing is sent over the internet. The report stays on your Desktop.

## Next step (v2)

Wrap this engine in a real desktop app (Tauri or C# WinUI) with one-click fix
buttons — see [PLAN.md](PLAN.md) for the roadmap and full feature list.
