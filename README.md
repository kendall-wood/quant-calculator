# Quant Calculator

A small, always-on-top practice replica of the GRE on-screen calculator, for Mac and Windows. Same layout, colors, and rules as the one on test day: order of operations, an 8-digit display, `ERROR` above 99,999,999, a single memory slot (MR / MC / M+), and Transfer Display (copies the number to your clipboard).

Not affiliated with or endorsed by ETS. GRE is a registered trademark of ETS.

## Download

Get the latest from the [Releases](../../releases/latest) page.

**Mac** — open `Quant-Calculator-Mac.zip` from Downloads. The app moves itself into Applications and opens.

**Windows** — run `Quant-Calculator-Windows.exe` and click Install. If Windows shows "Windows protected your PC", click **More info → Run anyway**.

## Use

| | Mac | Windows |
|---|---|---|
| Show / hide from anywhere | ⌃⌥G | Ctrl+Alt+G |
| Open from the Dock / taskbar | click the icon | click the pinned icon |
| Hide | X, Esc, ⌘W | X, Esc |
| Quit | ⌘Q | tray icon → Quit |

The shortcut shows the calculator without taking the keyboard from the app you're in. Click the calculator to type into it (a blue outline means it's selected). Drag it by the gray strip at the top.

## Build

- Mac: `./mac/build.sh` installs your own copy; `./mac/build.sh dist` makes the signed, notarized universal zip in `dist/`.
- Windows: `cd windows && npm ci && npx tauri build` (on Windows).
- Release: `./release.sh 1.0.1` builds + notarizes the Mac zip, tags, pushes, and uploads it. GitHub Actions builds the Windows installer from the tag.
- Site: `site/` is the download page (one button, picks Mac or Windows).

`calc.html` is the calculator itself and is shared by both apps.
