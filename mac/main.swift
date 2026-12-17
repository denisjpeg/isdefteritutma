import Cocoa
import WebKit
import UniformTypeIdentifiers

class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var window: NSWindow!
    var webView: WKWebView!

    private var dataDirURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("IsDefteri", isDirectory: true)
    }

    private var dataFileURL: URL {
        dataDirURL.appendingPathComponent("veriler.json")
    }

    private var backupDirURL: URL {
        dataDirURL.appendingPathComponent("Yedekler", isDirectory: true)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenus()
        setupWindow()
        loadUI()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    private func setupMenus() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "İş Defteri Hakkında", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Gizle", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Çıkış", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "Düzenle")
        editMenu.addItem(withTitle: "Geri Al", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Yinele", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Kes", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Kopyala", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Yapıştır", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Tümünü Seç", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu

        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "Pencere")
        windowMenu.addItem(withTitle: "Simge Durumuna Küçült", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Kapat", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenuItem.submenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    private func setupWindow() {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width = min(1360, screenFrame.width * 0.92)
        let height = min(880, screenFrame.height * 0.90)
        let x = screenFrame.origin.x + (screenFrame.width - width) / 2
        let y = screenFrame.origin.y + (screenFrame.height - height) / 2

        window = NSWindow(
            contentRect: NSRect(x: x, y: y, width: width, height: height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "İş Defteri"
        window.minSize = NSSize(width: 900, height: 620)

        let config = WKWebViewConfiguration()
        config.userContentController.add(self, name: "nativeApp")
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        webView = WKWebView(frame: window.contentView!.bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self

        window.contentView?.addSubview(webView)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func loadUI() {
        guard let resourceURL = Bundle.main.resourceURL else { return }
        let webDir = resourceURL.appendingPathComponent("web", isDirectory: true)
        let htmlURL = webDir.appendingPathComponent("index.html")
        webView.loadFileURL(htmlURL, allowingReadAccessTo: webDir)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let dict = message.body as? [String: Any],
              let id = dict["id"] as? String,
              let action = dict["action"] as? String else {
            return
        }

        switch action {
        case "loadData":
            handleLoadData(id: id)
        case "saveData":
            let json = dict["payload"] as? String ?? "[]"
            handleSaveData(id: id, jsonText: json)
        case "saveExcel":
            let payload = dict["payload"] as? [String: Any] ?? [:]
            let filename = payload["filename"] as? String ?? "Is_Defteri.xlsx"
            let base64 = payload["base64"] as? String ?? ""
            handleSaveExcel(id: id, filename: filename, base64: base64)
        case "openExcel":
            handleOpenExcel(id: id)
        case "printPage":
            handlePrintPage(id: id)
        default:
            sendResponse(id: id, ok: false, data: nil, error: "Bilinmeyen işlem")
        }
    }

    private func sendResponse(id: String, ok: Bool, data: Any?, error: String?) {
        var jsonDataLiteral = "null"
        if let str = data as? String,
           let encoded = try? JSONSerialization.data(withJSONObject: [str]),
           let arrStr = String(data: encoded, encoding: .utf8),
           arrStr.count >= 2 {
            jsonDataLiteral = String(arrStr.dropFirst().dropLast())
        }
        var errLiteral = "null"
        if let err = error,
           let encoded = try? JSONSerialization.data(withJSONObject: [err]),
           let arrStr = String(data: encoded, encoding: .utf8),
           arrStr.count >= 2 {
            errLiteral = String(arrStr.dropFirst().dropLast())
        }
        let js = "window.__onNativeResponse('\(id)', \(ok ? "true" : "false"), \(jsonDataLiteral), \(errLiteral));"
        DispatchQueue.main.async {
            self.webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func ensureDataDirs() throws {
        try FileManager.default.createDirectory(at: dataDirURL, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: backupDirURL, withIntermediateDirectories: true)
    }

    private func handleLoadData(id: String) {
        do {
            try ensureDataDirs()
            if FileManager.default.fileExists(atPath: dataFileURL.path) {
                let text = try String(contentsOf: dataFileURL, encoding: .utf8)
                sendResponse(id: id, ok: true, data: text, error: nil)
            } else {
                sendResponse(id: id, ok: true, data: "[]", error: nil)
            }
        } catch {
            sendResponse(id: id, ok: false, data: nil, error: error.localizedDescription)
        }
    }

    private func handleSaveData(id: String, jsonText: String) {
        do {
            try ensureDataDirs()
            try jsonText.write(to: dataFileURL, atomically: true, encoding: .utf8)

            let fmt = DateFormatter()
            fmt.dateFormat = "yyyy-MM-dd"
            let backupFile = backupDirURL.appendingPathComponent("yedek_\(fmt.string(from: Date())).json")
            try? jsonText.write(to: backupFile, atomically: true, encoding: .utf8)

            sendResponse(id: id, ok: true, data: "ok", error: nil)
        } catch {
            sendResponse(id: id, ok: false, data: nil, error: error.localizedDescription)
        }
    }

    private func handleSaveExcel(id: String, filename: String, base64: String) {
        guard let bytes = Data(base64Encoded: base64) else {
            sendResponse(id: id, ok: false, data: nil, error: "Geçersiz Excel verisi")
            return
        }

        let panel = NSSavePanel()
        panel.title = "Excel Dosyasını Kaydet"
        panel.prompt = "Kaydet"
        panel.nameFieldStringValue = filename
        panel.directoryURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
        if #available(macOS 12.0, *) {
            if let xlsxType = UTType(filenameExtension: "xlsx") {
                panel.allowedContentTypes = [xlsxType]
            }
        } else {
            panel.allowedFileTypes = ["xlsx"]
        }

        panel.beginSheetModal(for: window) { response in
            if response == .OK, let url = panel.url {
                do {
                    try bytes.write(to: url, options: .atomic)
                    self.sendResponse(id: id, ok: true, data: url.path, error: nil)
                } catch {
                    self.sendResponse(id: id, ok: false, data: nil, error: error.localizedDescription)
                }
            } else {
                self.sendResponse(id: id, ok: true, data: nil, error: nil)
            }
        }
    }

    private func handleOpenExcel(id: String) {
        let panel = NSOpenPanel()
        panel.title = "Excel Dosyası Seçin"
        panel.prompt = "Yükle"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if #available(macOS 12.0, *) {
            var types: [UTType] = []
            if let t1 = UTType(filenameExtension: "xlsx") { types.append(t1) }
            if let t2 = UTType(filenameExtension: "xls") { types.append(t2) }
            if !types.isEmpty { panel.allowedContentTypes = types }
        } else {
            panel.allowedFileTypes = ["xlsx", "xls"]
        }

        panel.beginSheetModal(for: window) { response in
            if response == .OK, let url = panel.url {
                do {
                    let data = try Data(contentsOf: url)
                    self.sendResponse(id: id, ok: true, data: data.base64EncodedString(), error: nil)
                } catch {
                    self.sendResponse(id: id, ok: false, data: nil, error: error.localizedDescription)
                }
            } else {
                self.sendResponse(id: id, ok: true, data: nil, error: nil)
            }
        }
    }

    private func handlePrintPage(id: String) {
        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo
        printInfo.orientation = .landscape
        printInfo.isHorizontallyCentered = true
        printInfo.topMargin = 24
        printInfo.bottomMargin = 24
        printInfo.leftMargin = 24
        printInfo.rightMargin = 24
        let op = webView.printOperation(with: printInfo)
        op.showsPrintPanel = true
        op.showsProgressPanel = true
        op.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        sendResponse(id: id, ok: true, data: "ok", error: nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
