import Foundation
import Dispatch

let mode = CommandLine.arguments[1]
if mode == "warm" { _ = UserDefaults.standard.string(forKey: "warmup") }
let gate = DispatchSemaphore(value: 0)
let ready = DispatchSemaphore(value: 0)
let done = DispatchGroup()
for i in 0..<4 {
  done.enter()
  DispatchQueue.global().async {
    let d = UserDefaults.standard
    let key = "probe-\(i)"
    ready.signal()
    gate.wait()
    d.removeObject(forKey: key)
    d.set("blob", forKey: key)
    if d.string(forKey:key) != "blob" { print("miss",i) }
    done.leave()
  }
}
for _ in 0..<4 { ready.wait() }
for _ in 0..<4 { gate.signal() }
done.wait()
for i in 0..<4 {
  let key = "probe-\(i)"
  if UserDefaults.standard.string(forKey:key) != "blob" { print("late-miss",i) }
  UserDefaults.standard.removeObject(forKey:key)
}
