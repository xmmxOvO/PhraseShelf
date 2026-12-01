import AppKit
import Carbon

@MainActor
final class ShelfDelegate: NSObject, NSApplicationDelegate {
  private var phraseHotKey: EventHotKeyRef?
  private var status: NSStatusItem!
  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let applicationItem = NSMenuItem()
    menu.addItem(applicationItem)
    let application = NSMenu()
    application.addItem(withTitle: "退出常用话术", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    applicationItem.submenu = application
    let editItem = NSMenuItem()
    menu.addItem(editItem)
    let edit = NSMenu(title: "编辑")
    for (label, action, key) in [("撤销","undo:","z"),("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")] {
      edit.addItem(withTitle: label, action: Selector(action), keyEquivalent: key)
    }
    editItem.submenu = edit
    NSApp.mainMenu = menu
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    if let button = status.button {
      if let symbol = NSImage(systemSymbolName: "text.bubble", accessibilityDescription: "常用话术") {
        symbol.isTemplate = true
        button.image = symbol
        button.imagePosition = .imageLeading
      }
      button.title = " 话术"
      button.target = self
      button.action = #selector(show)
    }
    var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let handler = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
      guard let event else { return OSStatus(eventNotHandledErr) }
      var id = EventHotKeyID()
      guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
            id.signature == 0x50485253, id.id == 1 else { return OSStatus(eventNotHandledErr) }
      Task { @MainActor in PhraseWindow.shared.show() }
      return noErr
    }, 1, &spec, nil, nil)
    let result = RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(controlKey | cmdKey),
                                     EventHotKeyID(signature: 0x50485253, id: 1),
                                     GetApplicationEventTarget(), 0, &phraseHotKey)
    if handler != noErr || result != noErr {
      let alert = NSAlert()
      alert.messageText = "未能注册 ⌃⌘P 快捷键"
      alert.informativeText = "仍可从菜单栏的「话术」打开。"
      alert.runModal()
    }
    show()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { show(); return true }
  @objc func show() { PhraseWindow.shared.show() }
}

let app = NSApplication.shared
let owner = ShelfDelegate()
app.delegate = owner
app.setActivationPolicy(.regular)
app.run()
