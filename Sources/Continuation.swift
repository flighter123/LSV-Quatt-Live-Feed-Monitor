import Foundation

struct ContinuationRecord:Codable {
    let id:UUID
    let name:String
    let importedCount:Int
    let importedFirst:Int64
    let importedLast:Int64
    var endpoint:String?
    var lastResume:Int64?
    init(name:String,summary:SessionSummary) {
        id=UUID();self.name=name;importedCount=summary.count;importedFirst=summary.first;importedLast=summary.last
    }
}

enum ImportRecency:Equatable {
    case fresh, recent, delayed, historical
    static func classify(seconds:Double)->ImportRecency {
        if seconds<900{return .fresh}
        if seconds<3600{return .recent}
        if seconds<=86400{return .delayed}
        return .historical
    }
    var advice:String {
        switch self {
        case .fresh:return "Voortzetten aanbevolen: de laatste meting is minder dan 15 minuten geleden."
        case .recent:return "Voortzetten mogelijk: de laatste meting is 15–60 minuten geleden."
        case .delayed:return "Let op: er is een onderbreking van minimaal één uur. Voortzetten blijft mogelijk."
        case .historical:return "Alleen analyseren aanbevolen: de laatste meting is meer dan 24 uur geleden. Voortzetten kan ook."
        }
    }
    var analysisPreferred:Bool {self == .delayed || self == .historical}
}

// Each continued session has its own file; the normal feed.sqlite stays separate.
final class ContinuationCatalog {
    private let defaults:UserDefaults
    private let root:URL
    private let recordsKey="quattContinuedSessions450"
    private let selectedKey="quattSelectedContinuation450"
    init(root:URL,defaults:UserDefaults = .standard) {self.root=root;self.defaults=defaults}
    func records()->[ContinuationRecord] {
        guard let data=defaults.data(forKey:recordsKey),
              let records=try? JSONDecoder().decode([ContinuationRecord].self,from:data) else{return []}
        return records
    }
    func save(_ record:ContinuationRecord) throws {
        var all=records()
        if let index=all.firstIndex(where:{$0.id==record.id}){all[index]=record}else{all.insert(record,at:0)}
        defaults.set(try JSONEncoder().encode(all),forKey:recordsKey)
    }
    func select(_ id:UUID?) {
        if let id=id{defaults.set(id.uuidString,forKey:selectedKey)}else{defaults.removeObject(forKey:selectedKey)}
    }
    func selected()->ContinuationRecord? {
        guard let raw=defaults.string(forKey:selectedKey),let id=UUID(uuidString:raw) else{return nil}
        return records().first(where:{$0.id==id})
    }
    func databaseURL(_ id:UUID)->URL {root.appendingPathComponent(id.uuidString,isDirectory:true).appendingPathComponent("feed.sqlite")}
    func create(_ record:ContinuationRecord,from imported:FeedStore) throws -> FeedStore {
        let url=databaseURL(record.id)
        try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        guard !FileManager.default.fileExists(atPath:url.path) else{throw StoreError.sql("Deze hervatte sessie bestaat al.")}
        let destination=try FeedStore(databaseURL:url)
        try imported.copyValidatedImport(to:destination)
        try save(record)
        return destination
    }
    func open(_ record:ContinuationRecord) throws -> FeedStore {
        let url=databaseURL(record.id)
        guard FileManager.default.fileExists(atPath:url.path)else{throw StoreError.sql("De database van deze hervatte sessie ontbreekt.")}
        return try FeedStore(databaseURL:url)
    }
}
