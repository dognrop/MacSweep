import Foundation

// Only touch a disposable fixture, never the user's Desktop or Trash.
let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let desktop = root.appendingPathComponent("Desktop")
let downloads = root.appendingPathComponent("Downloads")
try fm.createDirectory(at: desktop, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: root) }
try fm.createDirectory(at: downloads, withIntermediateDirectories: true)
let shot = desktop.appendingPathComponent("Screenshot 2026-10-01 at 12.30.01.png")
try Data("screenshot".utf8).write(to: shot)
try fm.createSymbolicLink(at: desktop.appendingPathComponent("alias.zip"), withDestinationURL: shot)
for name in ["one.zip", "two.zip", "实验报告.zip", ".hidden.zip"] {
  try Data((name.hasPrefix("实验") ? "report" : "duplicate").utf8).write(
    to: downloads.appendingPathComponent(name))
}
let shots = scan(root, true)
precondition(shots.errors.isEmpty && shots.files.count == 1)
let entry = shots.files[0]
precondition(entry.url.resolvingSymlinksInPath().path == shot.resolvingSymlinksInPath().path && valid(entry))
let report = scan(root, false)
precondition(report.errors.isEmpty && report.files.count == 4)
precondition(report.files.filter { $0.protected && $0.kind.hasPrefix("重复") }.count == 2)
precondition(report.files.filter { $0.protected }.count == 3)
try Data("changed".utf8).write(to: shot)
precondition(!valid(entry))
print("Scanner checks passed")
