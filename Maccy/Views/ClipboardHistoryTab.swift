import AppKit
import SQLite3
import SwiftUI

private struct ClipboardRow: Identifiable, Equatable {
  let id: Int64
  let title: String
  let pinned: Bool
}

// Maccy remains the writer. Fetch only labels for browsing and load the
// original pasteboard representations on demand when someone presses Copy.
private enum MaccyHistoryReader {
  private static var database: URL {
    let relative = "Maccy/Storage.sqlite"
    let own = URL.applicationSupportDirectory.appending(path: relative)
    if FileManager.default.fileExists(atPath: own.path) { return own }
    return FileManager.default.homeDirectoryForCurrentUser
      .appending(path: "Library/Containers/org.p0deje.Maccy/Data/Library/Application Support")
      .appending(path: relative)
  }

  private static func query(_ sql: String, id: Int64? = nil, row: (OpaquePointer) -> Void) throws {
    var db: OpaquePointer?
    let opened = sqlite3_open_v2(database.path, &db, SQLITE_OPEN_READONLY, nil)
    defer { sqlite3_close(db) }
    guard opened == SQLITE_OK else { throw CocoaError(.fileReadNoPermission) }
    sqlite3_busy_timeout(db, 300)
    var statement: OpaquePointer?
    defer { sqlite3_finalize(statement) }
    guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
      throw CocoaError(.fileReadUnknown)
    }
    if let id { sqlite3_bind_int64(statement, 1, id) }
    var status = sqlite3_step(statement)
    while status == SQLITE_ROW { row(statement); status = sqlite3_step(statement) }
    guard status == SQLITE_DONE else { throw CocoaError(.fileReadUnknown) }
  }

  static func rows() throws -> [ClipboardRow] {
    var result: [ClipboardRow] = []
    try query("SELECT Z_PK, ZTITLE, ZPIN FROM ZHISTORYITEM ORDER BY ZLASTCOPIEDAT DESC, Z_PK DESC") { s in
      let title = sqlite3_column_text(s, 1).map { String(cString: $0) } ?? ""
      result.append(ClipboardRow(id: sqlite3_column_int64(s, 0), title: title.isEmpty ? "剪贴板项目" : title,
                                 pinned: sqlite3_column_type(s, 2) != SQLITE_NULL))
    }
    return result
  }

  @MainActor static func copy(_ id: Int64) throws {
    var files: [NSPasteboardItem] = []
    let rich = NSPasteboardItem()
    try query("SELECT ZTYPE, ZVALUE FROM ZHISTORYITEMCONTENT WHERE ZITEM = ? AND ZVALUE IS NOT NULL", id: id) { s in
      guard let type = sqlite3_column_text(s, 0) else { return }
      let kind = NSPasteboard.PasteboardType(String(cString: type))
      let data = sqlite3_column_blob(s, 1).map { Data(bytes: $0, count: Int(sqlite3_column_bytes(s, 1))) } ?? Data()
      if kind == .fileURL {
        let file = NSPasteboardItem()
        file.setData(data, forType: kind)
        files.append(file)
      } else { rich.setData(data, forType: kind) }
    }
    let items = files.isEmpty ? (rich.types.isEmpty ? [] : [rich]) : files
    guard !items.isEmpty else { throw CocoaError(.fileNoSuchFile) }
    let board = NSPasteboard.general
    board.clearContents()
    guard board.writeObjects(items) else { throw CocoaError(.fileWriteUnknown) }
  }
}

private struct ClipboardItemRow: View {
  let item: ClipboardRow
  let isSelected: Bool
  let isJustCopied: Bool
  let onCopy: () -> Void
  @State private var isHovered = false

  var body: some View {
    HStack(alignment: .center, spacing: 10) {
      if item.pinned {
        Image(systemName: "pin.fill")
          .font(.system(size: 11, weight: .semibold))
          .foregroundStyle(.orange)
          .frame(width: 22, height: 22)
          .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
      } else {
        Image(systemName: "doc.text")
          .font(.system(size: 11.5))
          .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
          .frame(width: 22, height: 22)
          .background(
            (isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.05)),
            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
          )
      }

      Text(item.title)
        .font(.system(size: 13))
        .foregroundStyle(.primary.opacity(0.9))
        .lineSpacing(3)
        .lineLimit(3)
        .frame(maxWidth: .infinity, alignment: .leading)

      Button(action: onCopy) {
        Image(systemName: isJustCopied ? "checkmark" : "doc.on.doc")
          .font(.system(size: 11.5, weight: .semibold))
          .foregroundStyle(isJustCopied ? Color.white : (isHovered || isSelected ? Color.white : Color.secondary))
          .frame(width: 26, height: 26)
          .background(
            Circle()
              .fill(
                isJustCopied
                  ? Color.green
                  : (isHovered || isSelected ? Color.accentColor : Color.primary.opacity(0.06))
              )
          )
      }
      .buttonStyle(.plain)
      .help(isJustCopied ? "已复制" : "复制 (选中后也可按 ⌘C)")
      .opacity(isHovered || isSelected || isJustCopied ? 1 : 0.7)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .background(
      RoundedRectangle(cornerRadius: 9, style: .continuous)
        .fill(
          isSelected
            ? Color.accentColor.opacity(0.12)
            : (isHovered ? Color.primary.opacity(0.04) : Color.clear)
        )
    )
    .overlay(
      RoundedRectangle(cornerRadius: 9, style: .continuous)
        .strokeBorder(
          isSelected ? Color.accentColor.opacity(0.32) : Color.clear,
          lineWidth: 1
        )
    )
    .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.12)) {
        isHovered = hovering
      }
    }
  }
}

struct ClipboardHistoryTab: View {
  let copied: () -> Void
  let returnToPreviousApp: () -> Void
  @State private var rows: [ClipboardRow] = []
  @State private var search = ""
  @State private var message: String?
  @State private var copyError: String?

  @State private var selected: Int64?
  @State private var copiedRowID: Int64?
  @State private var keyMonitor: Any?
  @FocusState private var listFocused: Bool

  private var visible: [ClipboardRow] {
    search.isEmpty ? rows : rows.filter { $0.title.localizedCaseInsensitiveContains(search) }
  }

  private func copy(_ id: Int64, then completion: () -> Void) {
    do {
      try MaccyHistoryReader.copy(id)
      copiedRowID = id
      completion()
    } catch {
      copyError = "复制失败，请刷新后重试。"
    }
  }

  var body: some View {
    VStack(spacing: 0) {
      // Spotlight-style Search Bar
      HStack(spacing: 10) {
        HStack(spacing: 8) {
          Image(systemName: "magnifyingglass")
            .font(.system(size: 13.5, weight: .medium))
            .foregroundStyle(.secondary)

          TextField("搜索剪贴板历史…", text: $search)
            .textFieldStyle(.plain)
            .font(.system(size: 13.5))
            .onSubmit { if let selected { copy(selected, then: returnToPreviousApp) } }
            .onMoveCommand { direction in
              if direction == .down { listFocused = true }
            }

          if !search.isEmpty {
            Button {
              search = ""
            } label: {
              Image(systemName: "xmark.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
          }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.09), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 2, x: 0, y: 1)

        if !rows.isEmpty {
          Text("\(visible.count) 条")
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.primary.opacity(0.05), in: Capsule())
        }
      }
      .padding(.horizontal, 18)
      .padding(.vertical, 14)

      Divider().opacity(0.6)

      if let message {
        VStack(spacing: 10) {
          Image(systemName: "exclamationmark.triangle")
            .font(.system(size: 30, weight: .light))
            .foregroundStyle(.tertiary)
          Text(message)
            .font(.system(size: 13.5))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
      } else if visible.isEmpty {
        VStack(spacing: 10) {
          Image(systemName: search.isEmpty ? "doc.on.clipboard" : "magnifyingglass")
            .font(.system(size: 32, weight: .light))
            .foregroundStyle(.tertiary)
          Text(search.isEmpty ? "暂无剪贴板记录" : "没有匹配的记录")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.primary.opacity(0.8))
          Text(search.isEmpty ? "复制的内容会自动出现在这里。" : "试试换一个关键词搜索。")
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
      } else {
        ScrollViewReader { proxy in
          List(visible, selection: $selected) { item in
            ClipboardItemRow(
              item: item,
              isSelected: selected == item.id,
              isJustCopied: copiedRowID == item.id,
              onCopy: { copy(item.id, then: copied) }
            )
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 3, leading: 12, bottom: 3, trailing: 12))
            .listRowBackground(Color.clear)
            .tag(item.id)
          }
          .listStyle(.plain)
          .scrollContentBackground(.hidden)
          .padding(.vertical, 6)
          .focused($listFocused)
          .onAppear { listFocused = true }
          .onKeyPress(.return) {
            guard let selected else { return .ignored }
            copy(selected, then: returnToPreviousApp)
            return .handled
          }
          .onChange(of: visible, initial: true) {
            if !visible.contains(where: { $0.id == selected }) { selected = visible.first?.id }
          }
          .onChange(of: selected) { if let selected { proxy.scrollTo(selected) } }
        }
      }
    }
    .background(Color(nsColor: .windowBackgroundColor))
    .task(id: copiedRowID) {
      guard copiedRowID != nil else { return }
      do {
        try await Task.sleep(for: .seconds(1.5))
        copiedRowID = nil
      } catch {}
    }
    .task {
      while !Task.isCancelled {
        do {
          let latest = try MaccyHistoryReader.rows()
          if latest != rows { rows = latest }
          message = nil
        } catch { message = "无法读取 Maccy 历史，请确认 Maccy 已安装并运行。" }
        do { try await Task.sleep(for: .seconds(1)) } catch { return }
      }
    }
    .alert("剪贴板历史", isPresented: Binding(get: { copyError != nil }, set: { if !$0 { copyError = nil } })) {
      Button("好") { copyError = nil }
    } message: { Text(copyError ?? "") }
    .onAppear {
      guard keyMonitor == nil else { return }
      keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let key = event.charactersIgnoringModifiers?.lowercased()
        let handled = MainActor.assumeIsolated {
          guard flags == .command,
                key == "c",
                NSApp.keyWindow?.attachedSheet == nil,
                !(NSApp.keyWindow?.firstResponder is NSTextView),
                let id = selected
          else {
            return false
          }
          copy(id, then: copied)
          return true
        }
        return handled ? nil : event
      }
    }
    .onDisappear {
      if let monitor = keyMonitor {
        NSEvent.removeMonitor(monitor)
        keyMonitor = nil
      }
    }
  }
}
