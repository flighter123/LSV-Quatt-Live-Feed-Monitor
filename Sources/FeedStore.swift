import Foundation
import SQLite3

private let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
enum StoreError: Error, LocalizedError {
    case sql(String)
    var errorDescription: String? { if case let .sql(s) = self { return s }; return "Databasefout" }
}
let numericFields = ["outside","indoor","roomSet","target","tin","tout","delta","flow","input","total","heat","cop","boilerSupply","boilerPressure","boilerIn","boilerOut","dhwFlow","dhwTemp","electricPrice","gasPrice","limitW","modeCode","maxWater","silent","limited","flame","cooling","heating","boilerCH","boilerDHW","limitActive","eebusEnabled","comfort","hpMode","limitAction"]
// Keep the original 39-column CSV prefix stable; new, nullable columns go last.
let extraFields = ["compressorStart","cicTimestampMs"]
let storedFields = numericFields + extraFields
let legacyCSVHeader = ["Tijd ISO","Duur seconden","Bedrijfsmodus","Verwarmingsstart"] + numericFields
let currentCSVHeader = legacyCSVHeader + extraFields
struct SessionSummary {
    let count:Int
    let first:Int64
    let last:Int64
    let measuredSeconds:Double
    let breaks:Int
    let gapSeconds:Double
    var dictionary:[String:Any] {["count":count,"first":first,"last":last,"measuredSeconds":measuredSeconds,"breaks":breaks,"gapSeconds":gapSeconds]}
}
let modeKeys = ["off","hp","both","gas","cool","protect","other","unknown"]

final class FeedStore {
    private var db: OpaquePointer?
    let queue = DispatchQueue(label: "nl.lsv.quattlivefeed.database")
    let url: URL
    // Auto-historie houdt reeds afgeronde aggregatievakken in geheugen.
    // Alleen het laatste vak hoeft bij elk nieuw meetpunt opnieuw berekend te worden.
    private var cacheAddress:String?, cacheFrom:Int64?, cacheBucket:Int64?
    private var cacheRows=[[String:Any]]()

    init(inMemory: Bool = false, databaseURL: URL? = nil) throws {
        let root = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("Quatt Live Feed Monitor", isDirectory: true)
        if !inMemory && databaseURL == nil { try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true) }
        url = databaseURL ?? root.appendingPathComponent("feed.sqlite")
        guard sqlite3_open_v2(inMemory ? ":memory:" : url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else { throw StoreError.sql("Database openen mislukt") }
        try execute("PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA busy_timeout=5000;")
        let columns = storedFields.map { "\"\($0)\" REAL" }.joined(separator: ",")
        try execute("CREATE TABLE IF NOT EXISTS samples (address TEXT NOT NULL, ts INTEGER NOT NULL, dur REAL NOT NULL, mode TEXT NOT NULL, starts INTEGER NOT NULL, \(columns), PRIMARY KEY(address,ts));")
        // Existing databases gain only nullable columns; no old values are rewritten.
        try migrateRegistrationColumns()
        try execute("CREATE INDEX IF NOT EXISTS samples_breaks ON samples(address,ts) WHERE dur<=0;")
    }
    deinit { sqlite3_close(db) }
    private func err() -> StoreError { StoreError.sql(String(cString: sqlite3_errmsg(db))) }
    private func execute(_ sql: String) throws { guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw err() } }
    private func statement(_ sql: String) throws -> OpaquePointer? {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { throw err() }
        return stmt
    }
    private func sampleColumns() throws -> Set<String> {
        let stmt=try statement("PRAGMA table_info(samples)")
        defer { sqlite3_finalize(stmt) }
        var columns=Set<String>()
        var rc=sqlite3_step(stmt)
        while rc == SQLITE_ROW {
            if let name=sqlite3_column_text(stmt,1){columns.insert(String(cString:name))}
            rc=sqlite3_step(stmt)
        }
        guard rc == SQLITE_DONE else {throw err()}
        return columns
    }
    private func migrateRegistrationColumns() throws {
        try execute("BEGIN IMMEDIATE TRANSACTION")
        do {
            let existing=try sampleColumns()
            for name in extraFields where !existing.contains(name) {
                try execute("ALTER TABLE samples ADD COLUMN \"\(name)\" REAL")
            }
            try execute("COMMIT")
        } catch {try? execute("ROLLBACK");throw error}
    }
    private func text(_ stmt: OpaquePointer?, _ index: Int32, _ s: String) {
        sqlite3_bind_text(stmt,index,s,-1,transient)
    }
    private func val(_ stmt: OpaquePointer?, _ index: Int32) -> Any {
        if sqlite3_column_type(stmt,index) == SQLITE_NULL { return NSNull() }
        if sqlite3_column_type(stmt,index) == SQLITE_TEXT, let p = sqlite3_column_text(stmt,index) { return String(cString:p) }
        return sqlite3_column_double(stmt,index)
    }
    func append(address: String, sample: [String:Any], duration: Double, starts: Int) throws {
        let columns = (["address","ts","dur","mode","starts"] + storedFields).map { "\"\($0)\"" }.joined(separator:",")
        let placeholders = Array(repeating:"?",count:storedFields.count+5).joined(separator:",")
        let stmt = try statement("INSERT OR REPLACE INTO samples (\(columns)) VALUES (\(placeholders))")
        defer { sqlite3_finalize(stmt) }
        text(stmt,1,address)
        sqlite3_bind_int64(stmt,2,(sample["t"] as? NSNumber)?.int64Value ?? 0)
        sqlite3_bind_double(stmt,3,duration)
        text(stmt,4,sample["mode"] as? String ?? "unknown")
        sqlite3_bind_int(stmt,5,Int32(starts))
        for (i,key) in storedFields.enumerated() {
            if let n=sample[key] as? NSNumber, n.doubleValue.isFinite { sqlite3_bind_double(stmt,Int32(i+6),n.doubleValue) } else { sqlite3_bind_null(stmt,Int32(i+6)) }
        }
        guard sqlite3_step(stmt) == SQLITE_DONE else { throw err() }
        if cacheAddress==address,let ts=(sample["t"] as? NSNumber)?.int64Value,let last=(cacheRows.last?["lastTs"] as? NSNumber)?.int64Value,ts<last {cacheRows=[]}
    }
    private func firstTimestamp(address:String) throws -> Int64? {
        let stmt=try statement("SELECT (SELECT ts-CAST(ROUND(dur*1000) AS INTEGER) FROM samples WHERE address=? ORDER BY ts LIMIT 1)")
        defer{sqlite3_finalize(stmt)}
        text(stmt,1,address)
        guard sqlite3_step(stmt)==SQLITE_ROW else{throw err()}
        return sqlite3_column_type(stmt,0)==SQLITE_NULL ? nil:sqlite3_column_int64(stmt,0)
    }
    private func previousBreak(address:String,before:Int64) throws -> Int64 {
        let stmt=try statement("SELECT ts FROM samples WHERE address=? AND dur<=0 AND ts<? ORDER BY ts DESC LIMIT 1")
        defer{sqlite3_finalize(stmt)};text(stmt,1,address);sqlite3_bind_int64(stmt,2,before)
        let rc=sqlite3_step(stmt)
        if rc==SQLITE_ROW{return sqlite3_column_int64(stmt,0)}
        if rc==SQLITE_DONE{return 0}
        throw err()
    }
    private func latestTimestamp(address:String) throws -> Int64? {
        let stmt=try statement("SELECT MAX(ts) FROM samples WHERE address=?")
        defer{sqlite3_finalize(stmt)};text(stmt,1,address)
        guard sqlite3_step(stmt)==SQLITE_ROW else{throw err()}
        return sqlite3_column_type(stmt,0)==SQLITE_NULL ? nil:sqlite3_column_int64(stmt,0)
    }
    // Called on the store queue (or before exposing a newly imported store).
    func sessionSummary(address:String) throws -> SessionSummary {
        let stmt=try statement("SELECT COUNT(*),MIN(ts),MAX(ts),COALESCE(SUM(dur),0),COALESCE(SUM(CASE WHEN dur<=0 THEN 1 ELSE 0 END),0) FROM samples WHERE address=?")
        defer {sqlite3_finalize(stmt)};text(stmt,1,address)
        guard sqlite3_step(stmt)==SQLITE_ROW else {throw err()}
        let count=Int(sqlite3_column_int64(stmt,0))
        guard count>0 else {throw StoreError.sql("De meetsessie bevat geen meetpunten.")}
        let first=sqlite3_column_int64(stmt,1),last=sqlite3_column_int64(stmt,2)
        let measured=sqlite3_column_double(stmt,3),breaks=Int(sqlite3_column_int64(stmt,4))
        let firstStmt=try statement("SELECT dur FROM samples WHERE address=? ORDER BY ts LIMIT 1")
        defer{sqlite3_finalize(firstStmt)};text(firstStmt,1,address)
        guard sqlite3_step(firstStmt)==SQLITE_ROW else {throw err()}
        let firstDuration=sqlite3_column_double(firstStmt,0)
        return SessionSummary(count:count,first:first,last:last,measuredSeconds:measured,
            breaks:max(0,breaks-(firstDuration<=0 ? 1:0)),
            gapSeconds:max(0,Double(last-first)/1000-max(0,measured-firstDuration)))
    }
    // Copy the validated in-memory database, not the possibly changed source CSV.
    // The destination is exclusively owned by this newly created continuation.
    func copyValidatedImport(to destination:FeedStore) throws {
        guard let backup=sqlite3_backup_init(destination.db,"main",db,"main") else {throw destination.err()}
        let step=sqlite3_backup_step(backup,-1)
        let finish=sqlite3_backup_finish(backup)
        guard step==SQLITE_DONE,finish==SQLITE_OK else {throw destination.err()}
    }
    private func range(address:String,hours:Int,now:Int64,running:Bool,sessionStart:Int64?,sessionEnd:Int64?) throws -> (Int64,Int64) {
        let first=try firstTimestamp(address:address), last=try latestTimestamp(address:address)
        // Stopped charts stay fixed at the actual end of recording.
        let recordedEnd=max(last ?? 0,sessionEnd ?? sessionStart ?? 0)
        let end=running || recordedEnd==0 ? now : min(now,recordedEnd)
        if hours == -1 {
            // Older versions have no explicit session record; use the last known continuous sequence.
            let fallback=try previousBreak(address:address,before:end+1)
            let from=sessionStart ?? (fallback>0 ? fallback : first ?? end)
            return (min(from,end),end)
        }
        if hours == 0 {return (min(first ?? end,end),end)}
        return (end-Int64(hours)*3_600_000,end)
    }
    func history(address: String, hours: Int, now: Int64, running:Bool,sessionStart:Int64?,sessionEnd:Int64?) throws -> [String:Any] {
        let (from,to)=try range(address:address,hours:hours,now:now,running:running,sessionStart:sessionStart,sessionEnd:sessionEnd)
        let spanHours=Double(max(0,to-from))/3_600_000
        let resolved=[1,6,24,168,720,2160,8760].first(where:{Double($0)>=spanHours}) ?? Int(ceil(spanHours))
        let bucket: Int64
        switch resolved {
        case ...1: bucket=5_000
        case ...6: bucket=30_000
        case ...24: bucket=60_000
        case ...168: bucket=300_000
        case ...720: bucket=1_800_000
        case ...2160: bucket=7_200_000
        case ...8760: bucket=21_600_000
        default: bucket=Int64(ceil(Double(resolved)/24.0/365.0))*86_400_000
        }
        var queryFrom=from
        var prefix=[[String:Any]]()
        if hours<=0,cacheAddress==address,cacheFrom==from,cacheBucket==bucket,
           let tail=(cacheRows.last?["t"] as? NSNumber)?.int64Value,tail<=to {
            queryFrom=max(from,tail)
            prefix=cacheRows.filter{(($0["t"] as? NSNumber)?.int64Value ?? 0)<tail}
        }
        let seed=try previousBreak(address:address,before:queryFrom)
        let avgFields = numericFields.map { "AVG(\"\($0)\") AS \"\($0)\"" }
        let modes = modeKeys.map { "SUM(CASE WHEN mode='\($0)' THEN dur ELSE 0 END)/3600.0 AS mode_\($0)" }
        let calculated = [
          "COUNT(*) AS count","SUM(dur) AS seconds","SUM(starts) AS starts",
          "SUM(compressorStart) AS compressorStarts","COUNT(compressorStart) AS compressorKnown",
          "SUM(CASE WHEN input>=0 AND dur>0 THEN input*dur/3600000.0 END) AS elecKwh",
          "SUM(CASE WHEN total>=0 AND dur>0 THEN total*dur/3600000.0 END) AS totalKwh",
          "SUM(CASE WHEN mode IN ('hp','both') AND heat>=0 AND dur>0 THEN heat*dur/3600000.0 WHEN mode NOT IN ('hp','both','unknown','other','protect','cool') AND dur>0 THEN 0 END) AS heatKwh",
          "SUM(CASE WHEN input>0 AND heat>0 AND mode IN ('hp','both') AND dur>0 THEN input*dur/3600000.0 END) AS activeInput",
          "SUM(CASE WHEN input>0 AND heat>0 AND mode IN ('hp','both') AND dur>0 THEN heat*dur/3600000.0 END) AS activeHeat",
          "SUM(CASE WHEN mode='off' AND input>=0 AND dur>0 THEN input*dur/3600000.0 END) AS standby",
          "SUM(CASE WHEN comfort=1 THEN dur ELSE 0 END) AS comfortable",
          "SUM(CASE WHEN comfort IS NOT NULL THEN dur ELSE 0 END) AS comfortSeconds",
          "AVG(CASE WHEN mode IN ('hp','both') AND heat>0 THEN outside END) AS activeOutside",
          "AVG(CASE WHEN mode IN ('hp','both') AND heat>0 THEN tout END) AS activeTout",
          "AVG(CASE WHEN mode IN ('hp','both') AND heat>0 THEN target END) AS activeTarget",
          "AVG(CASE WHEN mode IN ('hp','both') AND heat>0 THEN delta END) AS activeDelta",
          "AVG(CASE WHEN mode IN ('hp','both') AND heat>0 THEN flow END) AS activeFlow",
          "SUM(CASE WHEN total>=0 AND electricPrice>=0 AND dur>0 THEN total*dur*electricPrice/3600000.0 END) AS cicCost"
        ]
        // A zero-duration sample starts a new continuous sequence after each interruption.
        // Splitting even inside an aggregation bucket prevents bridging a pause.
        let fields = storedFields.map { "\"\($0)\"" }.joined(separator:",")
        let sql = "WITH clipped AS (SELECT ts, mode, starts, MIN(dur,MAX(0,(ts-\(from))/1000.0)) AS dur, \(fields) FROM samples WHERE address=? AND ts>=? AND ts<=?), segmented AS (SELECT *, MAX(CASE WHEN dur<=0 THEN ts ELSE \(seed) END) OVER (ORDER BY ts ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS seg FROM clipped) SELECT (ts/\(bucket))*\(bucket) AS t, seg AS segment, MIN(ts) AS firstTs, MAX(ts) AS lastTs, MIN(ts-dur*1000.0) AS coverageStart, " + (avgFields+calculated+modes).joined(separator:",") + " FROM segmented GROUP BY t, segment ORDER BY firstTs"
        let stmt = try statement(sql)
        defer { sqlite3_finalize(stmt) }
        text(stmt,1,address);sqlite3_bind_int64(stmt,2,queryFrom);sqlite3_bind_int64(stmt,3,to)
        var result = prefix
        var rc = sqlite3_step(stmt)
        while rc == SQLITE_ROW {
            var row = [String:Any]()
            for i in 0..<sqlite3_column_count(stmt) {
                if let name = sqlite3_column_name(stmt,i) { row[String(cString:name)] = val(stmt,i) }
            }
            result.append(row)
            rc = sqlite3_step(stmt)
        }
        guard rc == SQLITE_DONE else { throw err() }
        if hours<=0{cacheAddress=address;cacheFrom=from;cacheBucket=bucket;cacheRows=result}
        var output: [String:Any] = ["rows":result,"hours":resolved,"bucket":bucket,"from":from,"to":to]
        if address == "csv-import" {
            let names = ["ts","mode"] + storedFields
            let latest = try statement("SELECT "+names.map{"\"\($0)\""}.joined(separator:",")+" FROM samples WHERE address=? AND ts>=? AND ts<=? ORDER BY ts DESC LIMIT 1")
            defer { sqlite3_finalize(latest) }
            text(latest,1,address); sqlite3_bind_int64(latest,2,from); sqlite3_bind_int64(latest,3,to)
            if sqlite3_step(latest) == SQLITE_ROW {
                var sample:[String:Any] = [:]
                for (i,key) in names.enumerated() { sample[key == "ts" ? "t" : key] = val(latest,Int32(i)) }
                output["latest"] = sample
            }
        }
        return output
    }
    func export(address: String,hours: Int,now: Int64,sessionStart:Int64?,sessionEnd:Int64?,to dest: URL) throws {
        let names=["ts","dur","mode","starts"]+storedFields
        let (from,to)=try range(address:address,hours:hours,now:now,running:false,sessionStart:sessionStart,sessionEnd:sessionEnd)
        let sql="SELECT "+names.map{$0 == "dur" ? "MIN(dur,MAX(0,(ts-\(from))/1000.0))" : "\"\($0)\""}.joined(separator:",")+" FROM samples WHERE address=? AND ts>=? AND ts<=? ORDER BY ts"
        let stmt=try statement(sql);defer{sqlite3_finalize(stmt)}
        text(stmt,1,address);sqlite3_bind_int64(stmt,2,from);sqlite3_bind_int64(stmt,3,to)
        let temp=dest.deletingLastPathComponent().appendingPathComponent(".quatt-export-"+UUID().uuidString)
        guard FileManager.default.createFile(atPath:temp.path,contents:nil) else { throw StoreError.sql("CSV-bestand maken mislukt.") }
        defer { try? FileManager.default.removeItem(at:temp) }
        let f=try FileHandle(forWritingTo:temp);defer{try? f.close()}
        try f.write(contentsOf:Data(("\u{FEFF}"+currentCSVHeader.joined(separator:";")+"\r\n").utf8))
        let iso=ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        func field(_ v:Any)->String {
            if v is NSNull{return ""}
            if let n=v as? Double{return String(format:"%.3f",n).replacingOccurrences(of:".",with:",")}
            return String(describing:v).replacingOccurrences(of:";",with:",")
        }
        var batch="";var n=0;var rc=sqlite3_step(stmt)
        while rc==SQLITE_ROW {
            let time=Date(timeIntervalSince1970:sqlite3_column_double(stmt,0)/1000)
            var row=[iso.string(from:time)]
            for i in 1..<sqlite3_column_count(stmt){
                // Preserve the full integer source timestamp, without rounding or a decimal comma.
                if names[Int(i)] == "cicTimestampMs",sqlite3_column_type(stmt,i) != SQLITE_NULL {
                    row.append(String(sqlite3_column_int64(stmt,i)))
                } else {row.append(field(val(stmt,i)))}
            }
            batch+=row.joined(separator:";")+"\r\n";n+=1
            if n%500==0{try f.write(contentsOf:Data(batch.utf8));batch=""}
            rc=sqlite3_step(stmt)
        }
        guard rc==SQLITE_DONE else {throw err()}
        if !batch.isEmpty {try f.write(contentsOf:Data(batch.utf8))}
        try f.close()
        if FileManager.default.fileExists(atPath:dest.path){_ = try FileManager.default.replaceItemAt(dest,withItemAt:temp)}
        else{try FileManager.default.moveItem(at:temp,to:dest)}
    }

    // Only the isolated, in-memory store is used for imports; no live table is modified.
    // The exported format uses semicolons, decimal commas and ISO 8601 timestamps.
    func importCSV(from source: URL, address: String) throws -> Int {
        let size = try source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size > 0, size <= 100 * 1024 * 1024 else { throw StoreError.sql("CSV is leeg of groter dan 100 MB.") }
        var contents = try String(contentsOf: source, encoding: .utf8)
        if contents.hasPrefix("\u{FEFF}") { contents.removeFirst() }
        let lines = contents.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
        let expected = lines.first?.components(separatedBy: ";") ?? []
        guard expected == legacyCSVHeader || expected == currentCSVHeader else {
            throw StoreError.sql("Geen ondersteund Quatt-CSV-bestand. Gebruik een ongewijzigde CSV-export van de monitor (4.2 t/m 4.5.0).")
        }
        let importedFields = expected == legacyCSVHeader ? numericFields : storedFields
        let iso = ISO8601DateFormatter()
        let precise = ISO8601DateFormatter(); precise.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var count = 0, previous: Int64? = nil
        try execute("BEGIN IMMEDIATE TRANSACTION")
        do {
            for (index,line) in lines.dropFirst().enumerated() {
                if line.isEmpty { continue }
                let fields = line.components(separatedBy: ";")
                let invalid = StoreError.sql("Ongeldige CSV-waarde op regel \(index+2).")
                guard fields.count == expected.count,
                      let date = precise.date(from: fields[0]) ?? iso.date(from: fields[0]),
                      date.timeIntervalSince1970 > 0, date <= Date(),
                      let duration = Double(fields[1].replacingOccurrences(of: ",", with: ".")), duration.isFinite, (0...3615).contains(duration),
                      modeKeys.contains(fields[2]),
                      let starts = Double(fields[3].replacingOccurrences(of: ",", with: ".")), starts == 0 || starts == 1
                else { throw invalid }
                let ts = Int64((date.timeIntervalSince1970 * 1000).rounded())
                if let before = previous, ts <= before { throw StoreError.sql("Tijdstempels moeten uniek en oplopend zijn (regel \(index+2)).") }
                var row: [String:Any] = ["t":ts,"mode":fields[2]]
                for (i,key) in importedFields.enumerated() {
                    let raw = fields[i+4]
                    if raw.isEmpty { continue }
                    guard let n = Double(raw.replacingOccurrences(of: ",", with: ".")), n.isFinite else { throw invalid }
                    if key == "cicTimestampMs" {
                        guard validCiCTimestamp(n) else {throw invalid}
                    } else if key == "compressorStart" {
                        guard n == 0 || n == 1 else {throw invalid}
                    } else {
                        guard abs(n) <= 1e12 else {throw invalid}
                    }
                    row[key] = n
                }
                // Durations from the original CSV encode continuity, also for long intervals.
                // Old exports rounded timestamps to seconds; allow a small rounding difference.
                let gap = previous.map { duration > 0 && abs(Double(ts - $0)/1000 - duration) > 1.1 } ?? false
                if gap {row.removeValue(forKey:"compressorStart")}
                try append(address:address, sample:row, duration:gap ? 0 : duration, starts:gap ? 0 : Int(starts))
                previous = ts; count += 1
            }
            guard count > 0 else { throw StoreError.sql("De CSV bevat geen meetpunten.") }
            try execute("COMMIT")
            return count
        } catch { try? execute("ROLLBACK"); throw error }
    }
    func deleteAll() throws {
        try execute("DELETE FROM samples;")
        cacheRows=[];cacheAddress=nil;cacheFrom=nil;cacheBucket=nil
    }
}

