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
    private var catalog:ContinuationCatalog!
    private var continuation:ContinuationRecord?
    private func switchCollector(to database:FeedStore,continued:Bool) {
        if let previous=collector {previous.callback=nil;previous.store.queue.sync{}}
        collector=Collector(store:database,storageAddress:continued ? importedAddress:nil)
        collector.callback = { [weak self] value in self?.sendLive(value) }
    }
    private func selectImport(_ database:FeedStore,name:String,record:ContinuationRecord?) {
        importedStore=database;importedName=name;continuation=record
        catalog.select(record?.id)
            switchCollector(to:record == nil ? store!:database,continued:record != nil)
    }
    private func closeImport() {
        importedStore=nil;importedName="";continuation=nil;catalog.select(nil)
        switchCollector(to:store,continued:false)
    }
    private func importInfo(_ summary:SessionSummary)->[String:Any] {
        var info:[String:Any]=["name":importedName,"count":summary.count,"continued":continuation != nil,"summary":summary.dictionary]
        if let record=continuation {
            info["importedCount"]=record.importedCount
            info["newCount"]=max(0,summary.count-record.importedCount)
            if let endpoint=record.endpoint{info["endpoint"]=endpoint}
            if let lastResume=record.lastResume{info["lastResume"]=lastResume}
            if let path=importedStore?.url.path{info["databasePath"]=path}
        }
        return info
    }
    private func dateLabel(_ stamp:Int64)->String {
        let formatter=DateFormatter();formatter.dateStyle = .medium;formatter.timeStyle = .medium
        return formatter.string(from:Date(timeIntervalSince1970:Double(stamp)/1000))
    }
    private func durationLabel(_ seconds:Double)->String {
        let f=DateComponentsFormatter();f.allowedUnits=[.day,.hour,.minute,.second];f.unitsStyle = .abbreviated;f.maximumUnitCount=3
        return f.string(from:max(0,seconds)) ?? "—"
    }
    private func recordingInterval() -> Int {
        let n = (UserDefaults.standard.dictionary(forKey:"dashboardPreferences")?["interval"] as? NSNumber)?.intValue ?? 10
        return (5...3600).contains(n) ? n : 10
    }
    private func hours(_ body:[String:Any])->Int { let n=(body["hours"] as? NSNumber)?.intValue ?? 0; return [-1,0,1,6,24,168,720,2160,8760].contains(n) ? n:-1 }
    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            store=try FeedStore()
            catalog=ContinuationCatalog(root:store.url.deletingLastPathComponent().appendingPathComponent("resumed-sessions",isDirectory:true))
            switchCollector(to:store,continued:false)
            if let record=catalog.selected() {
                do { let database=try catalog.open(record);selectImport(database,name:record.name,record:record) }
                catch {catalog.select(nil);let alert=NSAlert();alert.messageText="Hervatte sessie kon niet worden geopend";alert.informativeText=error.localizedDescription;alert.runModal()}
            }
        }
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
            if let database=importedStore,let summary=try? database.queue.sync(execute:{try database.sessionSummary(address:importedAddress)}){prefs["importInfo"]=importInfo(summary)}
            reply(id,value:prefs)
        case "start":
            guard !collector.running, !importing, !deletingData else{reply(id,error:"Stop eerst de meting of wacht tot de gegevensbewerking klaar is.");return}
            guard let raw=body["url"] as? String,let url=validatedQuattURL(raw)else{reply(id,error:"Gebruik een geldig lokaal IPv4-adres van de Quatt.");return}
            if var record=continuation,let database=importedStore {
                do {
                    let summary=try database.queue.sync{try database.sessionSummary(address:importedAddress)}
                    guard summary.last<nowMs() else {reply(id,error:"De laatste registratie ligt niet vóór de huidige tijd. Controleer de Mac-klok.");return}
                    if record.endpoint != url.absoluteString {
                        let alert=NSAlert();alert.alertStyle = .warning;alert.messageText="Dezelfde Quatt-installatie?"
                        alert.informativeText="Bevestig dat de geïmporteerde metingen en dit CiC-adres bij dezelfde installatie horen. Het CSV-bestand bevat geen verifieerbare installatie-ID. De eerste nieuwe meting telt voor nul seconden."
                        alert.addButton(withTitle:"Bevestig en start");alert.addButton(withTitle:"Annuleer")
                        guard alert.runModal() == .alertFirstButtonReturn else{reply(id,value:["cancelled":true]);return}
                    }
                    record.endpoint=url.absoluteString;record.lastResume=nowMs()
                    try catalog.save(record);continuation=record
                    collector.start(url:url,interval:recordingInterval(),minimumTimestamp:summary.last)
                    reply(id,value:collector.snapshot())
                } catch {reply(id,error:error.localizedDescription)}
                return
            }
            if importedStore != nil {
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = "Geïmporteerde meetdata eerst wissen?"
                alert.informativeText = "Je bekijkt een CSV-bestand. Om live te starten moet de geïmporteerde weergave worden gewist. Het bronbestand en eerdere live-metingen blijven behouden. Er begint een nieuwe meetsessie."
                alert.addButton(withTitle:"Annuleer")
                alert.addButton(withTitle:"Wis CSV en start")
                guard alert.runModal() == .alertSecondButtonReturn else { reply(id,value:["cancelled":true]); return }
                closeImport()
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
                        _ = try database.importCSV(from:source,address:self.importedAddress)
                        let summary=try database.sessionSummary(address:self.importedAddress)
                        DispatchQueue.main.async {
                            let age=max(0,Double(nowMs()-summary.last)/1000)
                            let recency=ImportRecency.classify(seconds:age)
                            let alert=NSAlert();alert.messageText="Hoe wil je de meetsessie importeren?"
                            alert.informativeText="\(source.lastPathComponent)\n\(summary.count) meetpunten\nEerste: \(self.dateLabel(summary.first))\nLaatste: \(self.dateLabel(summary.last))\nMeetperiode: \(self.durationLabel(Double(summary.last-summary.first)/1000))\nSinds laatste meting: \(self.durationLabel(age))\n\n\(recency.advice)\n\nVoortzetten bewaart een afzonderlijke sessie; het bronbestand en oorspronkelijke live-historie blijven ongewijzigd."
                            alert.addButton(withTitle:recency.analysisPreferred ? "Alleen analyseren":"Meetsessie voortzetten")
                            alert.addButton(withTitle:recency.analysisPreferred ? "Meetsessie voortzetten":"Alleen analyseren")
                            alert.addButton(withTitle:"Annuleer")
                            let choice=alert.runModal()
                            guard choice == .alertFirstButtonReturn || choice == .alertSecondButtonReturn else{self.importing=false;self.reply(id,value:false);return}
                            let resume=recency.analysisPreferred ? choice == .alertSecondButtonReturn:choice == .alertFirstButtonReturn
                            if !resume {
                                self.selectImport(database,name:source.lastPathComponent,record:nil);self.importing=false
                                self.reply(id,value:self.importInfo(summary));return
                            }
                            let record=ContinuationRecord(name:source.lastPathComponent,summary:summary)
                            DispatchQueue.global(qos:.userInitiated).async {
                                do {
                                    let persistent=try self.catalog.create(record,from:database)
                                    DispatchQueue.main.async {
                                        self.selectImport(persistent,name:record.name,record:record);self.importing=false
                                        self.reply(id,value:self.importInfo(summary))
                                    }
                                }catch{DispatchQueue.main.async{self.importing=false;self.reply(id,error:error.localizedDescription)}}
                            }
                        }
                    } catch { DispatchQueue.main.async { self.importing=false; self.reply(id,error:error.localizedDescription) } }
                }
            }
        case "openContinuations":
            guard !collector.running,!importing,!deletingData else{reply(id,error:"Stop eerst de meting.");return}
            let records=catalog.records()
            guard !records.isEmpty else{reply(id,error:"Er zijn nog geen hervatte meetsessies.");return}
            let alert=NSAlert();alert.messageText="Open een hervatte meetsessie"
            alert.informativeText="Elke sessie staat lokaal in een afzonderlijke database."
            let picker=NSPopUpButton(frame:NSRect(x:0,y:0,width:440,height:26),pullsDown:false)
            picker.addItems(withTitles:records.map{"\($0.name) · \(dateLabel($0.importedLast))"})
            alert.accessoryView=picker;alert.addButton(withTitle:"Open");alert.addButton(withTitle:"Annuleer")
            guard alert.runModal() == .alertFirstButtonReturn,records.indices.contains(picker.indexOfSelectedItem) else{reply(id,value:false);return}
            let record=records[picker.indexOfSelectedItem]
            do {
                let database=try catalog.open(record)
                let summary=try database.sessionSummary(address:importedAddress)
                selectImport(database,name:record.name,record:record)
                reply(id,value:importInfo(summary))
            }catch{reply(id,error:error.localizedDescription)}
        case "stop":
            guard importedStore == nil || continuation != nil else { reply(id,error:"CSV-weergave is geen live-meting."); return }
            collector.stop();reply(id,value:collector.snapshot())
        case "history":
            if let database = importedStore {
                let h = hours(body), address = importedAddress
                let running=continuation != nil && collector.running
                let record=continuation
                database.queue.async {
                    do {
                        var rows = try database.history(address:address,hours:h == -1 ? 0 : h,now:nowMs(),running:running,sessionStart:nil,sessionEnd:nil)
                        if let record=record {
                            let summary=try database.sessionSummary(address:address)
                            var info=summary.dictionary;info["importedCount"]=record.importedCount;info["newCount"]=max(0,summary.count-record.importedCount)
                            if let lastResume=record.lastResume{info["lastResume"]=lastResume}
                            rows["continuationSummary"]=info
                        }
                        let response=rows
                        DispatchQueue.main.async { self.reply(id,value:response) }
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
                if continuation != nil {
                    closeImport();reply(id,value:true);return
                }
                let alert=NSAlert(); alert.messageText="Geïmporteerde meetdata wissen?"
                alert.informativeText="Alleen de CSV-weergave wordt gewist. Het CSV-bestand en eerdere live-metingen blijven intact."
                alert.addButton(withTitle:"Annuleer"); alert.addButton(withTitle:"Wis CSV")
                if alert.runModal() == .alertSecondButtonReturn { closeImport();reply(id,value:true) }
                else { reply(id,value:false) }
                return
            }
            deletingData=true
            let alert=NSAlert();alert.alertStyle = .warning;alert.messageText="Alle meetdata definitief wissen?"
            alert.informativeText="Alle opgeslagen meetpunten van ALLE Quatt-adressen in de normale live-database worden verwijderd. Dit kan niet ongedaan worden gemaakt. Afzonderlijke hervatte sessies, adres, tarieven, instellingen en eerder geëxporteerde CSV-bestanden blijven behouden."
            alert.addButton(withTitle:"Annuleer");alert.addButton(withTitle:"Wis alle data")
            guard alert.runModal() == .alertSecondButtonReturn else{deletingData=false;reply(id,value:false);return}
            let database=store!
            database.queue.async{
                do{try database.deleteAll();DispatchQueue.main.async{
                    defaults.removeObject(forKey:"quattSessionRecords");self.collector.clearStoppedState();self.deletingData=false;self.reply(id,value:true)
                }}catch{DispatchQueue.main.async{self.deletingData=false;self.reply(id,error:error.localizedDescription)}}
            }
        case "export":
            guard !collector.running else{reply(id,error:"Stop eerst de meting voordat je CSV exporteert.");return}
            if let database = importedStore {
                let h=hours(body), address=importedAddress
                let panel=NSSavePanel(); panel.title=continuation != nil ? "Hervatte meetgegevens exporteren":"Geïmporteerde meetgegevens exporteren"; panel.nameFieldStringValue=continuation != nil ? "Quatt-Live-Feed-hervatte-sessie.csv":"Quatt-CSV-selectie.csv"; panel.allowedFileTypes=["csv"]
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

