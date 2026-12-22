import AppKit
import WebKit
import Foundation

// The native bridge may only read the documented Quatt feed on a private IPv4 address.
func validatedQuattURL(_ raw: String) -> URL? {
    guard raw.count <= 400, var c = URLComponents(string: raw),
          let scheme = c.scheme?.lowercased(), ["http", "https"].contains(scheme),
          c.user == nil, c.password == nil, c.query == nil, c.fragment == nil,
          c.path == "/beta/feed/data.json", let host = c.host else { return nil }
    if let port = c.port, !(1...65535).contains(port) { return nil }
    if c.port == nil { c.port = 8080 }
    let parts = host.split(separator: ".", omittingEmptySubsequences: false)
    let n = parts.compactMap { Int($0) }
    guard parts.count == 4, n.count == 4, n.allSatisfy({ (0...255).contains($0) }),
          n[0] == 10 || (n[0] == 172 && (16...31).contains(n[1])) || (n[0] == 192 && n[1] == 168)
    else { return nil }
    c.scheme = scheme
    c.host = n.map { String($0) }.joined(separator: ".")
    return c.url
}

final class MonitorController: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, NSWindowDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!
    private var allowClose = false
    private var deletingData = false
    private var store: FeedStore!
    private var importedStore: FeedStore?
    private var importing = false
    private let importedAddress = "csv-import"
    private var importedName = ""
    private var collector: Collector!
    private func recordingInterval() -> Int {
        let n = (UserDefaults.standard.dictionary(forKey:"dashboardPreferences")?["interval"] as? NSNumber)?.intValue ?? 10
        return (5...3600).contains(n) ? n : 10
    }
    private func hours(_ body:[String:Any])->Int { let n=(body["hours"] as? NSNumber)?.intValue ?? 0; return [-1,0,1,6,24,168,720,2160,8760].contains(n) ? n:-1 }
    func applicationDidFinishLaunching(_ notification: Notification) {
        do { store=try FeedStore();collector=Collector(store:store) }
        catch { let alert=NSAlert();alert.messageText="Lokale database kan niet worden geopend";alert.informativeText=error.localizedDescription;alert.runModal();NSApp.terminate(nil);return }
        collector.callback = { [weak self] value in self?.sendLive(value) }
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(self, name: "quattNative")
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = self
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1360, height: 900),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Quatt Hybride Live Feed Monitor"
        window.minSize = NSSize(width: 760, height: 540)
        window.delegate = self
        window.contentView = webView
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        installMenu()
        guard let html = Bundle.main.url(forResource: "Quatt-live-monitor", withExtension: "html") else {
            let alert = NSAlert()
            alert.messageText = "Het dashboard ontbreekt."
            alert.informativeText = "Bouw de app opnieuw vanuit de volledige map."
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        webView.loadFileURL(html, allowingReadAccessTo: html.deletingLastPathComponent())
    }

    private func installMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu(title: "Quatt Hybride Live Feed Monitor")
        appItem.submenu = appMenu
        appMenu.addItem(withTitle: "Over Quatt Hybride Live Feed Monitor", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Verberg Quatt Hybride Live Feed Monitor", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Stop Quatt Hybride Live Feed Monitor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let editItem = NSMenuItem()
        main.addItem(editItem)
        let edit = NSMenu(title: "Wijzig")
        editItem.submenu = edit
        edit.addItem(withTitle: "Ongedaan maken", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Knip", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Kopieer", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Plak", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Selecteer alles", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        NSApp.mainMenu = main
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // Never allow a website to load into the privileged native-bridge web view.
        let url = navigationAction.request.url
        let expected = Bundle.main.url(forResource: "Quatt-live-monitor", withExtension: "html")
        decisionHandler(url?.isFileURL == true && url?.standardizedFileURL == expected?.standardizedFileURL ? .allow : .cancel)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "quattNative", message.frameInfo.isMainFrame,
              let body = message.body as? [String: Any],
              let id = (body["id"] as? NSNumber)?.intValue,
              let action = body["action"] as? String else { return }
        let defaults=UserDefaults.standard
        switch action {
        case "preferences":
            var prefs:[String:Any]=["networkSeen":defaults.bool(forKey:"quattReadSucceeded"),"snapshot":collector.snapshot(),"databasePath":store.url.path]
            if let address=defaults.string(forKey:"lastVerifiedQuattAddress"){prefs["address"]=address}
            if let settings=defaults.dictionary(forKey:"dashboardPreferences"){prefs["settings"]=settings}
            reply(id,value:prefs)
        case "start":
            guard !collector.running, !importing, !deletingData else{reply(id,error:"Stop eerst de meting of wacht tot de gegevensbewerking klaar is.");return}
            guard let raw=body["url"] as? String,let url=validatedQuattURL(raw)else{reply(id,error:"Gebruik een geldig lokaal IPv4-adres van de Quatt.");return}
            if importedStore != nil {
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = "Geïmporteerde meetdata eerst wissen?"
                alert.informativeText = "Je bekijkt een CSV-bestand. Om live te starten moet de geïmporteerde weergave worden gewist. Het bronbestand en eerdere live-metingen blijven behouden. Er begint een nieuwe meetsessie."
                alert.addButton(withTitle:"Annuleer")
                alert.addButton(withTitle:"Wis CSV en start")
                guard alert.runModal() == .alertSecondButtonReturn else { reply(id,value:["cancelled":true]); return }
                importedStore = nil; importedName = ""
            }
            collector.start(url:url,interval:recordingInterval());reply(id,value:collector.snapshot())
        case "importCSV":
            guard !collector.running, !importing, !deletingData else { reply(id,error:"Stop eerst de meting."); return }
            importing = true
            let panel = NSOpenPanel()
            panel.title = "Quatt meetgegevens importeren"
            panel.allowedFileTypes = ["csv"]; panel.allowsMultipleSelection = false; panel.canChooseDirectories = false
            panel.beginSheetModal(for:window) { response in
                guard response == .OK, let source = panel.url else { self.importing=false; self.reply(id,value:false); return }
                DispatchQueue.global(qos:.userInitiated).async {
                    do {
                        let database = try FeedStore(inMemory:true)
                        let count = try database.importCSV(from:source,address:self.importedAddress)
                        DispatchQueue.main.async {
                            self.importedStore=database; self.importedName=source.lastPathComponent; self.importing=false
                            self.reply(id,value:["name":self.importedName,"count":count])
                        }
                    } catch { DispatchQueue.main.async { self.importing=false; self.reply(id,error:error.localizedDescription) } }
                }
            }
        case "stop":
            guard importedStore == nil else { reply(id,error:"CSV-weergave is geen live-meting."); return }
            collector.stop();reply(id,value:collector.snapshot())
        case "history":
            if let database = importedStore {
                let h = hours(body), address = importedAddress
                database.queue.async {
                    do {
                        let rows = try database.history(address:address,hours:h == -1 ? 0 : h,now:nowMs(),running:false,sessionStart:nil,sessionEnd:nil)
                        DispatchQueue.main.async { self.reply(id,value:rows) }
                    } catch { DispatchQueue.main.async { self.reply(id,error:error.localizedDescription) } }
                }
                return
            }
            guard let raw=body["url"] as? String,let url=validatedQuattURL(raw)else{reply(id,value:["rows":[] as [[String:Any]],"hours":1,"bucket":10000,"from":nowMs()-3_600_000,"to":nowMs()]);return}
            let h=hours(body), now=nowMs(), active=collector.running && collector.address==baseAddress(url)
            let record=sessionRecord(url.absoluteString)
            let start=(record?["start"] as? NSNumber)?.int64Value,end=(record?["end"] as? NSNumber)?.int64Value
            let database=store!
            database.queue.async{do{let rows=try database.history(address:url.absoluteString,hours:h,now:now,running:active,sessionStart:start,sessionEnd:end);DispatchQueue.main.async{self.reply(id,value:rows)}}catch{DispatchQueue.main.async{self.reply(id,error:error.localizedDescription)}}}
        case "settings":
            guard let price=body["elec"] as? NSNumber,let gas=body["gas"] as? NSNumber,let boiler=body["boiler"] as? NSNumber,let interval=body["interval"] as? NSNumber,
                  interval.doubleValue.isFinite, interval.doubleValue == Double(interval.intValue), (5...3600).contains(interval.intValue),
                  (price.doubleValue == -1 || (0...3).contains(price.doubleValue)),(gas.doubleValue == -1 || (0...10).contains(gas.doubleValue)),(0.5...1).contains(boiler.doubleValue)else{reply(id,error:"Ongeldige instellingen.");return}
            guard !collector.running || interval.intValue == recordingInterval() else { reply(id,error:"Stop eerst de meting om het meetinterval te wijzigen.");return }
            let prefs:[String:Any]=["elec":price,"gas":gas,"boiler":boiler,"interval":interval.intValue]
            defaults.set(prefs,forKey:"dashboardPreferences");reply(id,value:true)
        case "resetSettings":
            guard !collector.running, importedStore == nil, !importing else{reply(id,error:"Sluit eerst de CSV-weergave of stop de meting.");return}
            let alert=NSAlert();alert.messageText="Instellingen resetten?";alert.informativeText="Het onthouden adres en de tarieven worden gewist. Het meetinterval wordt weer 10 seconden. De opgeslagen historie blijft behouden."
            alert.addButton(withTitle:"Reset instellingen");alert.addButton(withTitle:"Annuleer")
            if alert.runModal() == .alertFirstButtonReturn{defaults.removeObject(forKey:"lastVerifiedQuattAddress");defaults.removeObject(forKey:"dashboardPreferences");reply(id,value:true)}else{reply(id,value:false)}
        case "deleteAllData":
            guard !collector.running,!deletingData,!importing else{reply(id,error:"Stop eerst de meting.");return}
            if importedStore != nil {
                let alert=NSAlert(); alert.messageText="Geïmporteerde meetdata wissen?"
                alert.informativeText="Alleen de CSV-weergave wordt gewist. Het CSV-bestand en eerdere live-metingen blijven intact."
                alert.addButton(withTitle:"Annuleer"); alert.addButton(withTitle:"Wis CSV")
                if alert.runModal() == .alertSecondButtonReturn { importedStore=nil; importedName=""; reply(id,value:true) }
                else { reply(id,value:false) }
                return
            }
            deletingData=true
            let alert=NSAlert();alert.alertStyle = .warning;alert.messageText="Alle meetdata definitief wissen?"
            alert.informativeText="Alle opgeslagen meetpunten van ALLE Quatt-adressen worden verwijderd. Dit kan niet ongedaan worden gemaakt. Je adres, tarieven, instellingen en eerder geëxporteerde CSV-bestanden blijven behouden."
            alert.addButton(withTitle:"Annuleer");alert.addButton(withTitle:"Wis alle data")
            guard alert.runModal() == .alertSecondButtonReturn else{deletingData=false;reply(id,value:false);return}
            let database=store!
            database.queue.async{
                do{try database.deleteAll();DispatchQueue.main.async{
                    defaults.removeObject(forKey:"quattSessionRecords");self.collector.clearStoppedState();self.deletingData=false;self.reply(id,value:true)
                }}catch{DispatchQueue.main.async{self.deletingData=false;self.reply(id,error:error.localizedDescription)}}
            }
        case "export":
            if let database = importedStore {
                let h=hours(body), address=importedAddress
                let panel=NSSavePanel(); panel.title="Geïmporteerde meetgegevens exporteren"; panel.nameFieldStringValue="Quatt-CSV-selectie.csv"; panel.allowedFileTypes=["csv"]
                panel.beginSheetModal(for:window) { response in
                    guard response == .OK,let dest=panel.url else { self.reply(id,value:false); return }
                    database.queue.async {
                        do { try database.export(address:address,hours:h == -1 ? 0 : h,now:nowMs(),sessionStart:nil,sessionEnd:nil,to:dest)
                            DispatchQueue.main.async { self.reply(id,value:true) }
                        } catch { DispatchQueue.main.async { self.reply(id,error:error.localizedDescription) } }
                    }
                }
                return
            }
            guard !collector.running else{reply(id,error:"Stop eerst de meting voordat je CSV exporteert.");return}
            guard let raw=body["url"] as? String,let url=validatedQuattURL(raw)else{reply(id,error:"Kies eerst het Quatt-adres.");return}
            let h=hours(body),now=nowMs(),database=store!
            let record=sessionRecord(url.absoluteString)
            let start=(record?["start"] as? NSNumber)?.int64Value,end=(record?["end"] as? NSNumber)?.int64Value
            let panel=NSSavePanel();panel.title="Echte meetgegevens exporteren";panel.nameFieldStringValue=h==0 ? "Quatt-Live-Feed-alle-metingen.csv":h == -1 ? "Quatt-Live-Feed-meetsessie.csv":"Quatt-Live-Feed-\(h)uur.csv";panel.allowedFileTypes=["csv"];panel.canCreateDirectories=true
            panel.beginSheetModal(for:window){response in
                guard response == .OK,let dest=panel.url else{self.reply(id,value:false);return}
                database.queue.async{do{try database.export(address:url.absoluteString,hours:h,now:now,sessionStart:start,sessionEnd:end,to:dest);DispatchQueue.main.async{self.reply(id,value:true)}}catch{DispatchQueue.main.async{self.reply(id,error:error.localizedDescription)}}}
            }
        default:reply(id,error:"Onbekende opdracht.")
        }
    }

    private func sendLive(_ value:[String:Any]){
        guard let data=try? JSONSerialization.data(withJSONObject:value),let encoded=String(data:data,encoding:.utf8)else{return}
        DispatchQueue.main.async{[weak self] in self?.webView.evaluateJavaScript("window.__quattLiveUpdate && window.__quattLiveUpdate("+encoded+")")}
    }
    private func reply(_ id: Int, value: Any? = nil, error: String? = nil) {
        var obj: [String: Any] = ["id": id, "ok": error == nil]
        if let error = error { obj["error"] = error } else { obj["value"] = value ?? NSNull() }
        guard let bytes = try? JSONSerialization.data(withJSONObject: obj),
              let encoded = String(data: bytes, encoding: .utf8) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.webView.evaluateJavaScript("window.__quattNativeReply && window.__quattNativeReply(" + encoded + ")")
        }
    }

    private func confirmDiscard(_ completion: @escaping (Bool) -> Void) {
        guard collector?.running == true else{completion(true);return}
        let alert=NSAlert();alert.messageText="Meetregistratie stoppen?"
        alert.informativeText="De opgeslagen metingen blijven bewaard. Nieuwe meetpunten worden pas toegevoegd als de app opnieuw meet."
        alert.addButton(withTitle:"Stop en sluit");alert.addButton(withTitle:"Annuleer")
        let ok=alert.runModal() == .alertFirstButtonReturn
        if ok{collector.stop()}
        completion(ok)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if allowClose { return true }
        confirmDiscard { [weak self] ok in
            guard let self = self, ok else { return }
            self.allowClose = true
            sender.performClose(nil)
        }
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if allowClose || webView == nil { return .terminateNow }
        confirmDiscard { [weak self] ok in
            if ok { self?.allowClose = true }
            sender.reply(toApplicationShouldTerminate: ok)
        }
        return .terminateLater
    }
}

let app = NSApplication.shared
let controller = MonitorController()
app.setActivationPolicy(.regular)
app.delegate = controller
app.run()
