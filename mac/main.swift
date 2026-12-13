import Cocoa
import WebKit
import Carbon.HIToolbox

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Transparent strip over the calculator's top bar so it can be dragged like the real one.
final class DragStrip: NSView {
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with e: NSEvent) { window?.performDrag(with: e) }
}

final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var panel: Panel!
    var web: WKWebView!
    var drag: DragStrip!
    var hotKeyRef: EventHotKeyRef?

    /// Opened from Downloads or the disk image? Quietly move into Applications and reopen from there,
    /// so people never have to drag anything.
    func moveToApplicationsIfNeeded() -> Bool {
        let here = Bundle.main.bundleURL
        let path = here.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/") { return false }
        guard path.hasPrefix("/Volumes/") || path.contains("/Downloads/") || path.contains("/Desktop/") else { return false }
        let fm = FileManager.default
        for dir in ["/Applications", home + "/Applications"] {
            let dest = URL(fileURLWithPath: dir).appendingPathComponent(here.lastPathComponent)
            try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? fm.removeItem(at: dest)
            if (try? fm.copyItem(at: here, to: dest)) != nil {
                if !path.hasPrefix("/Volumes/") { try? fm.trashItem(at: here, resultingItemURL: nil) }
                let cfg = NSWorkspace.OpenConfiguration()
                cfg.createsNewApplicationInstance = true
                NSWorkspace.shared.openApplication(at: dest, configuration: cfg) { _, _ in
                    DispatchQueue.main.async { NSApp.terminate(nil) }
                }
                return true
            }
        }
        return false
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        if moveToApplicationsIfNeeded() { return }
        let size = NSSize(width: 234, height: 340)
        panel = Panel(contentRect: NSRect(origin: .zero, size: size),
                      styleMask: [.borderless, .nonactivatingPanel],
                      backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.center()
        panel.setFrameAutosaveName("GRECalcPanel")

        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(self, name: "native")
        web = WKWebView(frame: NSRect(origin: .zero, size: size), configuration: cfg)
        web.setValue(false, forKey: "drawsBackground")
        web.autoresizingMask = [.width, .height]
        web.navigationDelegate = self
        panel.contentView!.addSubview(web)

        drag = DragStrip(frame: .zero)
        panel.contentView!.addSubview(drag)

        let html = Bundle.main.url(forResource: "calc", withExtension: "html")!
        web.loadFileURL(html, allowingReadAccessTo: html.deletingLastPathComponent())

        let main = NSMenu(), appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Hide Calculator", action: #selector(hidePanel), keyEquivalent: "w")
        appMenu.addItem(withTitle: "Quit \(Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Calculator")", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        NSApp.mainMenu = main

        registerHotKey()
    }

    // Size the window to the rendered calculator, then show it.
    func webView(_ w: WKWebView, didFinish nav: WKNavigation!) {
        w.evaluateJavaScript("[document.body.scrollWidth, document.body.scrollHeight]") { r, _ in
            if let a = r as? [NSNumber] {
                let f = self.panel.frame
                let h = CGFloat(a[1].doubleValue), wd = CGFloat(a[0].doubleValue)
                self.panel.setFrame(NSRect(x: f.minX, y: f.maxY - h, width: wd, height: h), display: true)
                // top bar: body pad 6 + border 1 + pad 6 + 24 bar; leave the X button clear
                self.drag.frame = NSRect(x: 6, y: h - 37, width: wd - 44, height: 31)
            }
            self.showPanel(focus: true)
        }
    }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let s = m.body as? String else { return }
        if s == "hide" { panel.orderOut(nil) }
        else if s.hasPrefix("copy:") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(String(s.dropFirst(5)), forType: .string)
        }
    }

    func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, ctx in
            let me = Unmanaged<AppDelegate>.fromOpaque(ctx!).takeUnretainedValue()
            DispatchQueue.main.async { me.toggle() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        let id = EventHotKeyID(signature: OSType(0x47524543), id: 1) // "GREC"
        let err = RegisterEventHotKey(UInt32(kVK_ANSI_G), UInt32(controlKey | optionKey), id,
                                      GetApplicationEventTarget(), 0, &hotKeyRef)
        if err != noErr { NSLog("GRECalc: ⌃⌥G is taken by another app (\(err))") }
    }

    /// focus: false (the hotkey) shows it without taking the keyboard from Chrome/Zoom;
    /// clicking the calculator selects it, like on the test.
    func showPanel(focus: Bool) {
        panel.orderFrontRegardless()
        if focus { panel.makeKey(); panel.makeFirstResponder(web) }
    }

    @objc func hidePanel() { panel.orderOut(nil) }

    @objc func toggle() {
        if panel.isVisible { panel.orderOut(nil) } else { showPanel(focus: false) }
    }

    // Clicking the Dock icon toggles the calculator.
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard panel != nil else { return false }
        if panel.isVisible { panel.orderOut(nil) } else { showPanel(focus: true) }
        return false
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
