import Foundation
import AppKit
import CoreFoundation
// Per-feed session boundaries survive a normal app restart.
func sessionRecord(_ address:String)->[String:Any]? {
    (UserDefaults.standard.dictionary(forKey:"quattSessionRecords")?[address] as? [String:Any])
}
func saveSessionRecord(_ address:String,start:Int64,end:Int64?=nil) {
    var all=UserDefaults.standard.dictionary(forKey:"quattSessionRecords") ?? [:]
    var entry:[String:Any]=["start":start]
    if let end=end{entry["end"]=end}
    all[address]=entry
    UserDefaults.standard.set(all,forKey:"quattSessionRecords")
}
func nowMs()->Int64 { Int64(Date().timeIntervalSince1970*1000) }
func baseAddress(_ url:URL)->String { var c=URLComponents(url:url,resolvingAgainstBaseURL:false)!;c.path="/";return c.string ?? url.absoluteString }
func valueAt(_ data:[String:Any],_ path:String)->Any? {
    if let v=data[path]{return v}
    var v:Any=data
    for part in path.split(separator:"."){guard let child=(v as? [String:Any])?[String(part)] else{return nil};v=child}
    return v
}
func number(_ data:[String:Any],_ key:String)->Double? {
    if let n=valueAt(data,key) as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite{return n.doubleValue}
    if let s=valueAt(data,key) as? String,let n=Double(s),n.isFinite{return n}
    return nil
}
func boolean(_ data:[String:Any],_ key:String)->Double? {
    if let n=valueAt(data,key) as? NSNumber,CFGetTypeID(n)==CFBooleanGetTypeID(){return n.boolValue ? 1:0}
    return nil
}
func normalized(_ data:[String:Any],ts:Int64)->[String:Any] {
    var row:[String:Any]=["t":ts]
    let map=["outside":"hp1.temperatureOutside","indoor":"thermostat.otFtRoomTemperature","roomSet":"thermostat.otFtRoomSetpoint","target":"thermostat.otFtControlSetpoint","tin":"hp1.temperatureWaterIn","tout":"hp1.temperatureWaterOut","flow":"qc.flowRateFiltered","input":"hp1.powerInput","total":"qc.installationElectricalPower","heat":"hp1.power","boilerSupply":"flowMeter.waterSupplyTemperature","boilerPressure":"boiler.otFbWaterPressure","boilerIn":"boiler.otFbSupplyInletTemperature","boilerOut":"boiler.otFbSupplyOutletTemperature","dhwFlow":"boiler.otFbDhwFlowRate","dhwTemp":"boiler.otFbDhwTemperature","electricPrice":"qc.electricityPriceUsed","gasPrice":"qc.gasPriceUsed","limitW":"eebus.powerLimit.limitW","modeCode":"qc.supervisoryControlMode","maxWater":"system.chMaxWaterTemperature","hpMode":"hp1.getMainWorkingMode","limitAction":"qc.eebusLimitAction"]
    for(k,p) in map{if let n=number(data,p){row[k]=n}}
    let flags=["silent":"hp1.silentModeStatus","limited":"hp1.limitedByCop","flame":"boiler.otFbFlameOn","cooling":"thermostat.otFtCoolingEnabled","heating":"thermostat.otFtChEnabled","boilerCH":"boiler.otFbChModeActive","boilerDHW":"boiler.otFbDhwActive","limitActive":"eebus.powerLimit.active","eebusEnabled":"eebus.settings.enabled"]
    for(k,p) in flags{if let n=boolean(data,p){row[k]=n}}
    if let tin=row["tin"] as? Double,let tout=row["tout"] as? Double{row["delta"]=tout-tin}
    let mode:String
    if let code=row["modeCode"] as? Double {
        switch code {case 0,1:mode="off";case 2:mode="hp";case 3:mode="both";case 4:mode="gas";case 5,6:mode="cool";case 95,96,97,98:mode="protect";default:mode="other"}
    } else {mode="unknown"}
    row["mode"]=mode
    if (mode=="hp" || mode=="both"),let p=row["input"] as? Double,p>0,let q=row["heat"] as? Double,q>0{row["cop"]=q/p}
    if let r=row["indoor"] as? Double,let s=row["roomSet"] as? Double{row["comfort"]=abs(r-s)<=0.3 ? 1.0:0.0}
    return row
}

final class RedirectBlocker:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,newRequest request:URLRequest,completionHandler:@escaping(URLRequest?)->Void){completionHandler(nil)}
}
final class Collector: NSObject {
    let store:FeedStore
    var callback:(([String:Any])->Void)?
    private let blocker=RedirectBlocker()
    private lazy var session:URLSession={
        let c=URLSessionConfiguration.ephemeral;c.timeoutIntervalForRequest=4;c.timeoutIntervalForResource=5;c.requestCachePolicy = .reloadIgnoringLocalCacheData;c.httpShouldSetCookies=false;c.httpCookieStorage=nil;c.urlCache=nil;c.connectionProxyDictionary=[:]
        return URLSession(configuration:c,delegate:blocker,delegateQueue:nil)
    }()
    private var timer:Timer?, task:URLSessionDataTask?, target:URL?
    private var generation=0
    private var intervalSeconds = 10
    private var lastRecord:Int64?, lastSourceTimestamp:Double?, lastSourceChange:Int64?, lastMode:String?
    private var continuityBroken=true
    private var storageIssue:String?
    private(set) var running=false
    private(set) var latest:[String:Any]?
    private(set) var lastStored:Int64?
    private(set) var status="idle"
    private(set) var detail=""
    var address:String?{target.map(baseAddress)}
    private var suspended = false
    init(store:FeedStore, notifications:NotificationCenter = NSWorkspace.shared.notificationCenter){
        self.store = store
        super.init()
        notifications.addObserver(self, selector:#selector(willSleep(_:)), name:NSWorkspace.willSleepNotification, object:nil)
        notifications.addObserver(self, selector:#selector(didWake(_:)), name:NSWorkspace.didWakeNotification, object:nil)
    }

    private func cancelPolling() {
        generation += 1
        timer?.invalidate()
        timer = nil
        task?.cancel()
        task = nil
        continuityBroken = true
        latest = nil
    }

    @objc private func willSleep(_ notification:Notification) {
        guard running, !suspended else { return }
        suspended = true
        cancelPolling()
        status = "connecting"
        detail = "Meting gepauzeerd tijdens slaapstand"
        publish()
    }

    @objc private func didWake(_ notification:Notification) {
        guard running, suspended else { return }
        suspended = false
        lastRecord = nil
        lastMode = nil
        lastSourceTimestamp = nil
        lastSourceChange = nil
        detail = "Opnieuw verbinden met Quatt…"
        publish()
        beginPolling()
    }
    func snapshot()->[String:Any] {
        var d:[String:Any]=["running":running,"status":status,"detail":detail]
        if let address=address{d["address"]=address}
        if let latest=latest{d["latest"]=latest}
        if let lastStored=lastStored{d["lastStored"]=lastStored}
        return d
    }
    func publish(){callback?(snapshot())}
    func start(url:URL, interval:Int){
        stop(publish:false);intervalSeconds=min(3600,max(5,interval));target=url;saveSessionRecord(url.absoluteString,start:nowMs());latest=nil;lastStored=nil;lastRecord=nil;lastMode=nil;lastSourceTimestamp=nil;lastSourceChange=nil;continuityBroken=true;storageIssue=nil;running=true;status="connecting";detail="Verbinding maken…";publish()
        beginPolling()
    }
    private func beginPolling() {
        let interval = TimeInterval(intervalSeconds)
        let t = Timer(fire:Date().addingTimeInterval(interval), interval:interval, repeats:true) { [weak self] _ in self?.poll() }
        timer=t;RunLoop.main.add(t,forMode:.common);poll()
    }
    func stop(publish notify:Bool=true){
        if running,let url=target,let start=(sessionRecord(url.absoluteString)?["start"] as? NSNumber)?.int64Value {
            saveSessionRecord(url.absoluteString,start:start,end:nowMs())
        }
        running=false;suspended=false;cancelPolling();status="idle";detail="Meting gestopt";latest=nil
        if notify{publish()}
    }
    func clearStoppedState(){
        guard !running else{return}
        latest=nil;lastStored=nil;lastRecord=nil;target=nil;status="idle";detail="Meetdata gewist"
        publish()
    }
    private func failure(_ text:String){
        continuityBroken=true;latest=nil;status="error";detail=text;publish()
    }
    private func poll(){
        guard running,!suspended,let url=target else{return}
        guard task==nil else{continuityBroken=true;return}
        let gen=generation
        var req=URLRequest(url:url,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:4);req.httpMethod="GET";req.setValue("application/json",forHTTPHeaderField:"Accept");req.setValue("no-cache",forHTTPHeaderField:"Cache-Control")
        let task=session.dataTask(with:req){[weak self] data,response,error in
            DispatchQueue.main.async{
                guard let self=self,self.running,self.generation==gen else{return};self.task=nil
                if let error=error{self.failure(error.localizedDescription);return}
                guard let http=response as? HTTPURLResponse,(200...299).contains(http.statusCode)else{self.failure("HTTP "+String((response as? HTTPURLResponse)?.statusCode ?? 0));return}
                guard let data=data,data.count<=2*1024*1024,let obj=try? JSONSerialization.jsonObject(with:data),let dict=obj as? [String:Any]else{self.failure("Geen geldige Quatt JSON-data.");return}
                let now=nowMs()
                if let stamp=number(dict,"time.ts"){
                    if stamp != self.lastSourceTimestamp{self.lastSourceTimestamp=stamp;self.lastSourceChange=now}
                    else if now-(self.lastSourceChange ?? now)>5000{self.failure("De tijdstempel van de Quatt verandert niet.");return}
                }
                let row=normalized(dict,ts:now)
                guard row["tin"] != nil,row["tout"] != nil else{self.failure("Geldige Quatt watertemperaturen ontbreken.");return}
                self.latest=row;self.status=self.storageIssue==nil ? "live":"storageError";self.detail=self.storageIssue ?? "Verbonden met Quatt"
                UserDefaults.standard.set(true,forKey:"quattReadSucceeded")
                UserDefaults.standard.set(baseAddress(url),forKey:"lastVerifiedQuattAddress")
                // Each successful scheduled request produces one sample.
                // Allow for response latency, but never bridge a missed interval.
                let elapsed=Double(now-(self.lastRecord ?? now))/1000
                let dur=(!self.continuityBroken && elapsed>0 && elapsed<=Double(self.intervalSeconds)+min(5,Double(self.intervalSeconds)/2)) ? elapsed:0
                let mode=row["mode"] as? String ?? "unknown"
                let prev=self.lastMode ?? "unknown"
                let start=(dur>0 && ["off","gas"].contains(prev) && ["hp","both"].contains(mode)) ? 1:0
                self.lastRecord=now;self.lastMode=mode;self.continuityBroken=false
                let addr=url.absoluteString
                self.store.queue.async{
                    do{try self.store.append(address:addr,sample:row,duration:dur,starts:start)
                        DispatchQueue.main.async{if self.generation==gen{self.lastStored=now;self.storageIssue=nil;self.status="live";self.detail="Verbonden met Quatt";self.publish()}}
                    }catch{DispatchQueue.main.async{if self.generation==gen{self.continuityBroken=true;self.storageIssue="Opslag mislukt: "+error.localizedDescription;self.detail=self.storageIssue ?? "Opslag mislukt";self.status="storageError";self.publish()}}}
                }
                self.publish()
            }
        }
        self.task=task;task.resume()
    }
}
