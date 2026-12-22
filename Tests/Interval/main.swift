import Foundation
import AppKit

final class FeedStore {
    let queue = DispatchQueue(label: "test")
    var durations = [Double]()
    func append(address:String, sample:[String:Any], duration:Double, starts:Int) throws {
        durations.append(duration)
    }
}

let collectors = [10, 30].map { interval -> Collector in
    let collector = Collector(store:FeedStore())
    collector.start(url:URL(string:"http://127.0.0.1:18765/\(interval)")!, interval:interval)
    return collector
}
let center = NotificationCenter()
let sleeper = Collector(store:FeedStore(), notifications:center)
let url = URL(string:"http://127.0.0.1:18765/sleep")!
sleeper.start(url:url, interval:5)
let start = sessionRecord(url.absoluteString)!["start"] as! NSNumber
func waitFor(_ seconds:TimeInterval) {
    RunLoop.main.run(until: Date().addingTimeInterval(seconds))
}
waitFor(4)
center.post(name:NSWorkspace.willSleepNotification, object:nil)
waitFor(2)
center.post(name:NSWorkspace.didWakeNotification, object:nil)
center.post(name:NSWorkspace.didWakeNotification, object:nil)
waitFor(7)
precondition(sessionRecord(url.absoluteString)!["start"] as! NSNumber == start)
center.post(name:NSWorkspace.willSleepNotification, object:nil)
sleeper.stop()
center.post(name:NSWorkspace.didWakeNotification, object:nil)
waitFor(20)
let values = sleeper.store.queue.sync { sleeper.store.durations }
precondition(!sleeper.running && values.count == 3 && values[0] == 0 && values[1] == 0 && abs(values[2]-5)<2)
for (index, collector) in collectors.enumerated() {
    collector.stop()
    let durations = collector.store.queue.sync { collector.store.durations }
    print(durations)
    precondition(durations.first == 0 && durations.count == (index == 0 ? 4 : 2))
    precondition(durations.dropFirst().allSatisfy { abs($0 - (index == 0 ? 10 : 30)) < 2 })
}
