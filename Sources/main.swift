import Cocoa
import SwiftUI

func ask(_ title: String, _ message: String, _ action: String) -> Bool {
  let a = NSAlert()
  a.messageText = title
  a.informativeText = message
  a.addButton(withTitle: "取消")
  a.addButton(withTitle: action)
  return a.runModal() == .alertSecondButtonReturn
}
class Model: ObservableObject {
  @Published var report = Report()
  @Published var chosen = Set<String>()
  @Published var shots = true
  @Published var busy = false
  @Published var msg = ""
  var selected: [Entry] { report.files.filter { chosen.contains($0.path) && !$0.protected } }
  func refresh(_ only: Bool, _ note: String = "") {
    guard !busy else { return }
    busy = true
    shots = only
    chosen = []
    msg = note
    report = Report()
    DispatchQueue.global(qos: .userInitiated).async {
      let r = scan(home, only)
      DispatchQueue.main.async {
        self.report = r
        self.busy = false
      }
    }
  }
  func clean() {
    let list = selected
    guard
      !busy && !list.isEmpty
        && ask("将所选的 \(list.count) 项移入废纸篓？", "请核对选中的文件。可在废纸篓中右键选择「放回」。", "移入废纸篓")
    else { return }
    let n = trash(list)
    refresh(shots, "已移入废纸篓 \(n) 项，跳过 \(list.count-n) 项")
  }

}
struct Panel: View {
  @ObservedObject var m: Model
  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Image(systemName: "sparkles").font(.largeTitle).foregroundStyle(.teal)
        VStack(alignment: .leading) {
          Text("MacSweep").font(.title.bold())
          Text("仅扫描桌面和下载文件夹顶层 · 保留已加标签的文件").foregroundStyle(.secondary)
        }
        Spacer()
      }
      HStack {
        Button("桌面截图") { m.refresh(true) }.tint(m.shots ? .teal : .gray).buttonStyle(
          .borderedProminent)
        Button("扫描文件") { m.refresh(false) }.tint(!m.shots ? .teal : .gray).buttonStyle(
          .borderedProminent)
        Spacer()
      }.disabled(m.busy)
      Text(m.shots ? "按文件名识别桌面截图，请核对后手动勾选。" : "重复项及普通文档仅供查看。大文件 ≥ 100 MB，旧文件超过 30 天。")
        .foregroundStyle(.secondary)
      if !m.report.errors.isEmpty {
        Text("未能读取 · " + m.report.errors.joined(separator: "，")).foregroundStyle(.orange)
      }
      List(m.report.files, id: \.path) { e in
        HStack(spacing: 12) {
          Toggle(
            "",
            isOn: Binding(
              get: { m.chosen.contains(e.path) },
              set: { v in if v { m.chosen.insert(e.path) } else { m.chosen.remove(e.path) } })
          ).labelsHidden().disabled(e.protected)
          Image(nsImage: NSWorkspace.shared.icon(forFile: e.path)).resizable().frame(
            width: 30, height: 30)
          VStack(alignment: .leading, spacing: 4) {
            Text(e.url.lastPathComponent).lineLimit(1).truncationMode(.middle)
            Text(
              e.url.deletingLastPathComponent().lastPathComponent + "  ·  " + e.kind + "  ·  "
                + e.date.formatted(date: .numeric, time: .shortened)
            ).font(.caption).foregroundStyle(.secondary)
          }
          Spacer()
          if e.protected { Image(systemName: "lock").help("仅查看，可在访达中定位") }
          Text(size(e.size)).monospacedDigit()
          Button(action: { NSWorkspace.shared.activateFileViewerSelecting([e.url]) }) {
            Image(systemName: "magnifyingglass")
          }.buttonStyle(.borderless).help("在访达中显示")
        }.padding(.vertical, 4).help(e.path)
      }.overlay {
        if m.busy {
          ProgressView()
        } else if m.report.files.isEmpty {
          Text("没有找到符合条件的文件").foregroundStyle(.secondary)
        }
      }
      if !m.msg.isEmpty { Text(m.msg).foregroundStyle(.teal).lineLimit(2) }
      HStack {
        Text(
          "已选 \(m.selected.count) / \(m.report.files.count) 项 · "
            + size(m.selected.reduce(0) { $0 + $1.size })
        ).font(.headline)
        Spacer()
        Button("刷新") { m.refresh(m.shots) }.disabled(m.busy)
        Button("移入废纸篓") { m.clean() }.buttonStyle(.borderedProminent).tint(.teal).disabled(
          m.selected.isEmpty || m.busy)
      }
    }.padding(22).frame(minWidth: 710, minHeight: 470)
  }
}
class Delegate: NSObject, NSApplicationDelegate {
  let model = Model()
  var window: NSWindow!
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  func applicationDidFinishLaunching(_ n: Notification) {
    let menu = NSMenu()
    menu.addItem(withTitle: "桌面截图", action: #selector(show), keyEquivalent: "").target = self
    menu.addItem(withTitle: "扫描文件", action: #selector(full), keyEquivalent: "").target = self
    menu.addItem(.separator())
    menu.addItem(
      withTitle: "退出MacSweep", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    item.button?.image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "MacSweep")
    item.menu = menu
    let bar = NSMenu()
    let root = NSMenuItem()
    bar.addItem(root)
    root.submenu = menu.copy() as? NSMenu
    NSApp.mainMenu = bar
    window = NSWindow(contentViewController: NSHostingController(rootView: Panel(m: model)))
    window.title = "MacSweep"
    window.styleMask = [.titled, .closable, .resizable, .miniaturizable]
    window.isReleasedWhenClosed = false
    window.setContentSize(NSSize(width: 790, height: 560))
    window.center()
    show()
  }
  @objc func show() { present(true) }
  @objc func full() { present(false) }
  func present(_ only: Bool) {
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    model.refresh(only)
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    if !flag { show() }
    return true
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
