import Foundation

func check(_ value: @autoclosure ()->Bool,_ message:String) {precondition(value(),message)}
check(ImportRecency.classify(seconds:899) == .fresh,"15-minute threshold")
check(ImportRecency.classify(seconds:900) == .recent,"Recent")
check(ImportRecency.classify(seconds:3600) == .delayed,"One-hour threshold")
check(ImportRecency.classify(seconds:86400) == .delayed,"24-hour boundary")
check(ImportRecency.classify(seconds:86401) == .historical,"Historical")

let root=FileManager.default.temporaryDirectory.appendingPathComponent("quatt-continue-test-"+UUID().uuidString)
try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
defer{try? FileManager.default.removeItem(at:root)}
let suite="quatt.continuation.test."+UUID().uuidString
let defaults=UserDefaults(suiteName:suite)!
defer{defaults.removePersistentDomain(forName:suite)}
let catalog=ContinuationCatalog(root:root.appendingPathComponent("sessions"),defaults:defaults)
let address="csv-import",t:Int64=1_700_000_000_000
let normal=try FeedStore(databaseURL:root.appendingPathComponent("normal.sqlite"))
try normal.append(address:address,sample:["t":t,"mode":"off"],duration:0,starts:0)
let csv=root.appendingPathComponent("legacy.csv")
let iso=ISO8601DateFormatter()
func legacyRow(_ stamp:Int64,_ dur:String)->String {
    ([iso.string(from:Date(timeIntervalSince1970:Double(stamp)/1000)),dur,"hp","0"]+Array(repeating:"",count:numericFields.count)).joined(separator:";")
}
let original=legacyCSVHeader.joined(separator:";")+"\n"+legacyRow(t,"0")+"\n"+legacyRow(t+10_000,"10")+"\n"
try original.write(to:csv,atomically:true,encoding:.utf8)
let temporary=try FeedStore(inMemory:true)
let imported=try temporary.importCSV(from:csv,address:address)
check(imported==2,"Legacy import")
let summary=try temporary.sessionSummary(address:address)
check(summary.count==2 && summary.breaks==0 && summary.measuredSeconds==10,"Import summary")
var record=ContinuationRecord(name:"legacy.csv",summary:summary)
let persisted=try catalog.create(record,from:temporary)
catalog.select(record.id)
record.endpoint="http://192.168.1.1:8080/beta/feed/data.json";record.lastResume=t+610_000
try catalog.save(record)
let copied=try persisted.sessionSummary(address:address)
check(copied.count==2 && copied.last==summary.last,"Validated data copied")
// Resume after 10 minutes: the first new row carries no elapsed duration or false start.
try persisted.append(address:address,sample:["t":t+610_000,"mode":"hp","hpMode":2.0],duration:0,starts:0)
try persisted.append(address:address,sample:["t":t+620_000,"mode":"hp","hpMode":2.0,"compressorStart":0.0],duration:10,starts:0)
let combined=try persisted.sessionSummary(address:address)
check(combined.count==4 && combined.breaks==1 && combined.gapSeconds==600 && combined.measuredSeconds==20,"Gap not counted as measured time")
let restoredCatalog=ContinuationCatalog(root:root.appendingPathComponent("sessions"),defaults:defaults)
check(restoredCatalog.selected()?.id==record.id && restoredCatalog.selected()?.endpoint==record.endpoint,"Selection survives reopening")
let reopened=try restoredCatalog.open(record)
let restored=try reopened.sessionSummary(address:address)
check(restored.count==4 && restored.breaks==1,"Session survives reopening")
let exported=root.appendingPathComponent("combined.csv")
try reopened.export(address:address,hours:0,now:t+630_000,sessionStart:nil,sessionEnd:nil,to:exported)
let restoredCSV=try FeedStore(inMemory:true)
let exportedCount=try restoredCSV.importCSV(from:exported,address:address)
let roundtrip=try restoredCSV.sessionSummary(address:address)
check(exportedCount==4 && roundtrip.gapSeconds==600,"Combined export/import preserves gap")
let normalSummary=try normal.sessionSummary(address:address)
check(normalSummary.count==1,"Normal live store untouched")
let source=try String(contentsOf:csv,encoding:.utf8)
check(source==original,"Source CSV untouched")
restoredCatalog.select(nil)
check(restoredCatalog.selected()==nil && restoredCatalog.records().count==1,"Closing does not delete session")
print("Continuation, isolation, gap, reopen and CSV roundtrip tests passed.")
