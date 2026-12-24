import Foundation
import SQLite3

func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    precondition(condition(), message)
}

check(comfortFlag(indoor:19.2,setpoint:19.5) == 1, "Lower comfort boundary")
check(comfortFlag(indoor:19.8,setpoint:19.5) == 1, "Upper comfort boundary")
check(comfortFlag(indoor:19.199,setpoint:19.5) == 0, "Outside lower boundary")
check(comfortFlag(indoor:19.801,setpoint:19.5) == 0, "Outside upper boundary")
check(normalized([:],ts:1)["comfort"] == nil, "Missing comfort inputs")
check(compressorStartFlag(previous:0,current:2,duration:10) == 1, "Observed start")
check(compressorStartFlag(previous:2,current:2,duration:10) == 0, "Continuous operation")
check(compressorStartFlag(previous:2,current:0,duration:10) == 0, "Observed stop")
check(compressorStartFlag(previous:0,current:0,duration:10) == 0, "Idle")
check(compressorStartFlag(previous:0,current:2,duration:0) == nil, "Gap")
check(compressorStartFlag(previous:nil,current:2,duration:10) == nil, "Missing predecessor")
check(compressorStartFlag(previous:3,current:2,duration:10) == nil, "Unknown transition")
let source = 1_700_000_000_462.0
check(normalized(["time":["ts":source]],ts:1)["cicTimestampMs"] as? Double == source, "Source timestamp retained")
check(normalized(["time":["ts":NSNull()]],ts:1)["cicTimestampMs"] == nil, "Missing source timestamp")
check(!validCiCTimestamp(source + 0.5), "Fractional source timestamp")
check(!validCiCTimestamp(0), "Zero source timestamp")

let temp=FileManager.default.temporaryDirectory.appendingPathComponent("quatt-registration-"+UUID().uuidString)
try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:true)
defer {try? FileManager.default.removeItem(at:temp)}
let dbURL=temp.appendingPathComponent("old.sqlite")
let address="fixture"
let t:Int64=1_700_000_000_000
var oldDB:OpaquePointer?
check(sqlite3_open(dbURL.path,&oldDB)==SQLITE_OK,"Open old database")
let columns=numericFields.map { "\"\($0)\" REAL" }.joined(separator:",")
let create="CREATE TABLE samples (address TEXT NOT NULL, ts INTEGER NOT NULL, dur REAL NOT NULL, mode TEXT NOT NULL, starts INTEGER NOT NULL, \(columns), PRIMARY KEY(address,ts));"
check(sqlite3_exec(oldDB,create,nil,nil,nil)==SQLITE_OK,"Legacy schema")
check(sqlite3_exec(oldDB,"INSERT INTO samples(address,ts,dur,mode,starts,comfort,hpMode) VALUES ('fixture',\(t),0,'off',0,0,0)",nil,nil,nil)==SQLITE_OK,"Legacy row")
sqlite3_close(oldDB)

let db=try FeedStore(databaseURL:dbURL)
try db.append(address:address,sample:["t":t+10_000,"mode":"hp","comfort":1.0,"hpMode":2.0,"compressorStart":1.0,"cicTimestampMs":source],duration:10,starts:1)
try db.append(address:address,sample:["t":t+20_000,"mode":"hp","comfort":1.0,"hpMode":2.0,"compressorStart":0.0],duration:10,starts:0)
let csv=temp.appendingPathComponent("current.csv")
try db.export(address:address,hours:0,now:t+30_000,sessionStart:nil,sessionEnd:nil,to:csv)
let data=try String(contentsOf:csv,encoding:.utf8)
let rows=data.replacingOccurrences(of:"\u{FEFF}",with:"").components(separatedBy:"\r\n").filter{!$0.isEmpty}.map{$0.components(separatedBy:";")}
check(rows.count==4,"Export row count")
check(rows[0]==currentCSVHeader && rows[0].count==41,"Stable header with 41 columns")
check(rows[1][39]=="" && rows[1][40]=="","Old row has unknown new values")
check(rows[1][legacyCSVHeader.firstIndex(of:"comfort")!] == "0,000","Old comfort unchanged")
check(rows[2][39]=="1,000" && rows[2][40]=="1700000000462","Start and exact source timestamp")
check(rows[3][39]=="0,000" && rows[3][40]=="","Missing timestamp stays empty")

let legacy=temp.appendingPathComponent("legacy.csv")
try rows.map{$0.prefix(39).joined(separator:";")}.joined(separator:"\n").write(to:legacy,atomically:true,encoding:.utf8)
let oldImport=try FeedStore(inMemory:true)
let oldCount=try oldImport.importCSV(from:legacy,address:"csv-import")
check(oldCount==3,"Import 39-column CSV")
let oldAgain=temp.appendingPathComponent("legacy-reexport.csv")
try oldImport.export(address:"csv-import",hours:0,now:t+30_000,sessionStart:nil,sessionEnd:nil,to:oldAgain)
let oldText=try String(contentsOf:oldAgain,encoding:.utf8)
check(oldText.contains("compressorStart;cicTimestampMs"),"Legacy reexport adds header")
check(!oldText.contains("1700000000462"),"No fabricated source timestamp")
let newImport=try FeedStore(inMemory:true)
let newCount=try newImport.importCSV(from:csv,address:"csv-import")
check(newCount==3,"Import 41-column CSV")
let roundtrip=temp.appendingPathComponent("roundtrip.csv")
try newImport.export(address:"csv-import",hours:0,now:t+30_000,sessionStart:nil,sessionEnd:nil,to:roundtrip)
let roundtripText=try String(contentsOf:roundtrip,encoding:.utf8)
check(roundtripText==data,"New CSV roundtrip")
let reopened=try FeedStore(databaseURL:dbURL)
let history=try reopened.history(address:address,hours:0,now:t+30_000,running:false,sessionStart:nil,sessionEnd:nil)
let buckets=history["rows"] as! [[String:Any]]
let starts=buckets.compactMap{$0["compressorStarts"] as? Double}.reduce(0,+)
let known=buckets.compactMap{$0["compressorKnown"] as? Double}.reduce(0,+)
check(starts==1 && known==2,"Reopen migration and aggregate observed starts")
print("Registration, migration and CSV regression tests passed.")
