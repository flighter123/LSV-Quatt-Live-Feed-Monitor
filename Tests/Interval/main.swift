import Foundation

final class FeedStore {
    let queue = DispatchQueue(label: "test")
    var durations = [Double]()
    func append(address:String, sample:[String:Any], duration:Double, starts:Int) throws {
        durations.append(duration)
    }
}

let collectors = [10, 16].map { interval -> Collector in
    let collector = Collector(store:FeedStore())
    collector.start(url:URL(string:"http://127.0.0.1:18765/\(interval)")!, interval:interval)
    return collector
}
RunLoop.main.run(until: Date().addingTimeInterval(23))
for (index, collector) in collectors.enumerated() {
    collector.stop()
    let durations = collector.store.queue.sync { collector.store.durations }
    print(durations)
    precondition(durations.first == 0 && durations.count == (index == 0 ? 3 : 2))
    precondition(durations.dropFirst().allSatisfy { abs($0 - (index == 0 ? 10 : 16)) < 2 })
}
