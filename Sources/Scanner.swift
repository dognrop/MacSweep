import Cocoa
import CryptoKit

let fm = FileManager.default
let home = fm.homeDirectoryForCurrentUser
struct Entry: Codable {
  let path: String, kind: String, size: Int, date: Date, id: Int, protected: Bool
  var url: URL { URL(fileURLWithPath: path) }
}
struct Report: Codable {
  var files = [Entry]()
  var errors = [String]()
}
func info(_ u: URL) -> Entry? {
  guard let a = try? fm.attributesOfItem(atPath: u.path),
    a[.type] as? FileAttributeType == .typeRegular,
    let s = a[.size] as? Int, let d = a[.modificationDate] as? Date,
    let i = a[.systemFileNumber] as? Int,
    let r = try? u.resourceValues(forKeys: [
      .isAliasFileKey, .isUserImmutableKey, .tagNamesKey, .isUbiquitousItemKey,
      .ubiquitousItemDownloadingStatusKey,
    ]),
    r.isAliasFile != true, r.isUserImmutable != true, (r.tagNames ?? []).isEmpty,
    r.isUbiquitousItem != true || r.ubiquitousItemDownloadingStatus == .current,
    a[.referenceCount] as? Int == 1
  else { return nil }
  let name = u.lastPathComponent
  let ext = u.pathExtension.lowercased()
  let shot =
    name.range(
      of:
        #"^(截屏\s*|屏幕快照\s*|Screenshot\s+|Screen Shot\s+)\d{4}-\d{2}-\d{2}( at | )\d{1,2}[.:]\d{2}[.:]\d{2}(\s?[AP]M)?( \(\d+\))?\.(png|jpe?g|heic|webp)$"#,
      options: [.regularExpression, .caseInsensitive]) != nil
    && u.deletingLastPathComponent().lastPathComponent == "Desktop"
  let old = d.timeIntervalSinceNow < -30 * 86400
  let installer = ["zip", "pkg", "dmg", "mpkg"].contains(ext)
  let kind =
    shot
    ? "截图"
    : installer
      ? "安装包 / 压缩包"
      : ext == "tmp" && old
        ? "旧临时文件"
        : s >= 100_000_000
          ? "大文件"
          : old && u.deletingLastPathComponent().lastPathComponent == "Downloads" ? "旧下载" : ""
  let protect =
    (!shot && !installer && ext != "tmp")
    || name.range(
      of: "课程|实验|笔记|作业|报告|复习|期末|考试|论文|照片|大创|课堂|教材|项目|课件|lab.report",
      options: [.regularExpression, .caseInsensitive]) != nil
  return Entry(path: u.path, kind: kind, size: s, date: d, id: i, protected: protect)
}
func scan(_ root: URL, _ shots: Bool) -> Report {
  var report = Report()
  var all = [Entry]()
  for folder in shots ? ["Desktop"] : ["Desktop", "Downloads"] {
    let dir = root.appendingPathComponent(folder)
    do {
      guard try dir.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink == false else {
        report.errors.append(folder)
        continue
      }
      for u in try fm.contentsOfDirectory(
        at: dir, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
      {
        if let e = info(u), !shots || e.kind == "截图" { all.append(e) }
      }
    } catch { report.errors.append(folder + " · " + error.localizedDescription) }
  }
  var dup = Set<String>()
  if !shots {
    for group in Dictionary(
      grouping: all.filter { $0.size > 0 && $0.size <= 500_000_000 }, by: { $0.size }
    ).values where group.count > 1 {
      var hashes = [String: [String]]()
      for e in group {
        guard let f = try? FileHandle(forReadingFrom: e.url) else { continue }
        defer { try? f.close() }
        do {
          var h = SHA256()
          while let data = try f.read(upToCount: 1_048_576), !data.isEmpty { h.update(data: data) }
          hashes[h.finalize().description, default: []].append(e.path)
        } catch {}
      }
      for g in hashes.values where g.count > 1 { dup.formUnion(g) }
    }
  }
  for e in all {
    if dup.contains(e.path) {
      report.files.append(
        Entry(
          path: e.path, kind: "重复 · " + (e.kind.isEmpty ? "文件" : e.kind), size: e.size,
          date: e.date, id: e.id, protected: true))
    } else if !e.kind.isEmpty {
      report.files.append(e)
    }
  }
  report.files.sort { $0.date > $1.date }
  return report
}
func valid(_ e: Entry) -> Bool {
  let parent = e.url.deletingLastPathComponent()
  guard (try? parent.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == false,
    !e.protected, let a = info(e.url), !a.protected, a.kind == e.kind, a.id == e.id,
    a.size == e.size, a.date == e.date
  else { return false }
  return true
}
func trash(_ entries: [Entry]) -> Int {
  var n = 0
  for e in entries where valid(e) {
    do {
      try fm.trashItem(at: e.url, resultingItemURL: nil)
      n += 1
    } catch {}
  }
  return n
}
func size(_ n: Int) -> String {
  ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file)
}
