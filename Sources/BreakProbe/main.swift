import Foundation
import Dispatch
// usage: BreakProbe <mode>; prints "BAD ..." for every wrong answer.
let mode = CommandLine.arguments[1]
let keep = ProcessInfo.processInfo.environment["KEEP_THREADS"] != nil // threads never exit
let out = NSLock()
func bad(_ s: String) { out.lock(); print("BAD", s); out.unlock() }
func together(_ n: Int, _ body: @escaping @Sendable (Int) -> Void) {
    let ready = DispatchSemaphore(value: 0), gate = DispatchSemaphore(value: 0), done = DispatchGroup()
    for i in 0..<n { done.enter(); Thread.detachNewThread { ready.signal(); gate.wait(); body(i); done.leave(); if keep { while true { Thread.sleep(forTimeInterval: 1000) } } } }
    for _ in 0..<n { ready.wait() }
    for _ in 0..<n { gate.signal() }
    done.wait()
}
func ownKey(_ i: Int, _ tag: String) {
    let d = UserDefaults.standard, k = "k\(i)"
    for r in 0..<20 {
        d.set(r, forKey: k); if d.object(forKey: k) as? Int != r { bad("\(tag) set/get") }
        d.removeObject(forKey: k); if d.object(forKey: k) != nil { bad("\(tag) remove/get") }
    }
}
switch mode {
case "seed":     // save a setting, as an earlier launch of an app would
    UserDefaults.standard.set("yes", forKey: "saved"); print("sync", UserDefaults.standard.synchronize())
case "saved":    // next launch: 8 threads read the saved setting first
    together(8) { _ in if UserDefaults.standard.string(forKey: "saved") != "yes" { bad("saved setting is nil") } }
case "bundle":   // first use together with the main bundle, locale and languages
    together(12) { i in
        switch i % 4 {
        case 0: ownKey(i, "bundle")
        case 1: _ = Bundle.main.bundleIdentifier; _ = Bundle.main.localizedString(forKey: "x", value: nil, table: nil); ownKey(i, "bundle")
        case 2: _ = Locale.current.identifier; _ = Locale.preferredLanguages; ownKey(i, "bundle")
        default: _ = NSLocale.current; _ = Bundle.main.preferredLocalizations; ownKey(i, "bundle")
        }
    }
case "sync":     // synchronize() runs all the time while suites are used for the first time
    for r in 0..<60 {
        let s = "break.\(ProcessInfo.processInfo.processIdentifier).\(r)"
        together(8) { i in
            let d = UserDefaults(suiteName: s)!
            if i == 0 { for _ in 0..<5 { _ = UserDefaults.standard.synchronize() }; return }
            d.set(i, forKey: "k\(i)"); if d.object(forKey: "k\(i)") as? Int != i { bad("sync set/get") }
        }
        let d = UserDefaults(suiteName: s)!
        for i in 1..<8 { if d.object(forKey: "k\(i)") as? Int != i { bad("sync late") }; d.removeObject(forKey: "k\(i)") }
    }
    _ = UserDefaults.standard.synchronize()
case "many":     // many threads, many suites at once
    together(32) { i in
        for r in 0..<150 {
            let d = UserDefaults(suiteName: "many.\(r)")!
            d.set(r, forKey: "k\(i)"); if d.object(forKey: "k\(i)") as? Int != r { bad("many set/get") }
        }
    }
    for r in 0..<150 { for i in 0..<32 where UserDefaults(suiteName: "many.\(r)")!.object(forKey: "k\(i)") as? Int != r { bad("many late") } }
case "exit":     // no first use here: the defaults are warm, the threads read once and exit
    _ = UserDefaults.standard.string(forKey: "saved")
    for _ in 0..<20 { together(8) { _ in _ = UserDefaults.standard.string(forKey: "saved") } }
case "first":    // how long the first read takes when 8 threads start together
    let c = ContinuousClock(), t0 = c.now
    together(8) { _ in _ = UserDefaults.standard.string(forKey: "saved") }
    print("TIME", (c.now - t0) / .microseconds(1))
case "wide":     // 64 threads on the same new suite, 200 times
    let c = ContinuousClock(), t0 = c.now
    for r in 0..<200 { together(64) { i in _ = UserDefaults(suiteName: "wide.\(r)")!.object(forKey: "k") } }
    print("TIME", (c.now - t0) / .microseconds(1))
default: fatalError()
}
print("END")
