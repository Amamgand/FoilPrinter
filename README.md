# Foil Print — one-click screen-printing film output for Canon iX6850

High-density, banding-free black prints on inkjet transparency / screen-printing
film, with zero per-job driver fiddling. Install one extra printer queue named
**Foil Print** on the same Canon `iX6800 series` driver and network port, give it
its own "foil" default settings once, and then just pick **Foil Print** in any
app and hit Print.

Target printer: Canon PIXMA iX6850 (5-ink: PGBK pigment + photo black + CMY),
tested over its Canon BJ network port. The same approach applies to the iX6820.

## Why a second queue

The stock driver's plain-paper default prints fast, lays down little ink and
banded on film (light/dark horizontal stripes), and is too transparent for
exposure. A second printer queue with its **own default DEVMODE** (photo media,
High quality, grayscale-only) makes every job print slow + dense + black with no
per-print settings. The normal iX6850 queue keeps its everyday behavior.

## Files

| File | Purpose |
|---|---|
| `foil-print-menu.cmd` | Admin menu: 1=create queue, 2=apply foil settings, 3=remove queue |
| `set-foil-settings.ps1` | Captures the Canon driver's Printing Preferences dialog via `DocumentProperties` (`DM_IN_PROMPT`), diffs the DEVMODE byte-for-byte, writes it back to the queue via `SetPrinter` (PRINTER_INFO_2). Needs admin for the write-back (else win32 error 5). |
| `dump-devmode.ps1` | Diagnostic: prints the standard DEVMODE header + byte diff between two queues. |
| `foil-print.cmd` | Drag-and-drop launcher: prints a PDF/PNG/TIFF silently to the Foil Print queue via the `PrintTo` verb. Note: `PrintTo` only works for file types with a registered print handler — on this machine PDFs had none, so print PDFs from your viewer and pick "Foil Print". |
| `foil-settings.devmode` | Reference capture of the working queue DEVMODE (binary, machine/queue-specific — informational, not directly importable). |

## Setup

1. Run `foil-print-menu.cmd` (self-elevates via UAC).
2. Choose **1** to create the queue (driver `Canon iX6800 series`, port
   `CNBJNP_...` — same network port as the normal iX6850).
3. Choose **2** to open the Canon Printing Preferences dialog and apply the foil
   settings (the script captures the result and verifies it).

### The foil settings (set once)

| Setting | Value |
|---|---|
| Media Type | **Photo Paper Pro** (or Glossy Photo Paper) — the highest-ink option |
| Print Quality | **High** (or Custom, slider at the slowest/highest end — this is the real speed control) |
| Grayscale Printing | **ON** (black only) |
| ICM / color matching | **OFF** (keep pure black pure) |
| Scaling / mirror | **100%**, mirror OFF (mirror in the artwork app, not the driver) |

## If stripes persist

1. Nozzle Check, then Cleaning (Maintenance tab) — banding on solids is often
   a clogged head.
2. Print Head Alignment (Maintenance tab) — includes a horizontal-stripe test
   pattern that matches this exact symptom.
3. Driver Custom Settings → **Prevent paper abrasion** ON if the head drags on
   thin film.

## The density ceiling

The stock Canon driver caps ink at roughly 100%, which is often *good but not
exposure-black* on this printer. Test: hold the printed film against a bright
lamp — if light glows through the black, UV undercuts the dots. The community-
proven fix for the iX6820/6850 specifically is **PrintFab Pro XL** (paid RIP,
free trial): its Screen Printing mode + **Multi Black** + ink saturation
~220% pushes past 100% ink, often paired with black ink in all five cartridges.

## Notes

- Creating the queue worked without admin on a fresh driver; `SetPrinter`
  (settings write-back) does require elevation.
- `foil-settings.devmode` is a raw DEVMODE capture (3540 bytes here, ~3320 of
  Canon private data). Treat it as a reference for diffing/debugging, not as a
  portable settings file.
