import SwiftUI
import AppKit

struct SavedPhrase: Codable, Identifiable {
  var id = UUID()
  var title: String
  var text: String
}

struct PhraseGroup: Codable, Identifiable {
  var id = UUID()
  var name: String
  var phrases: [SavedPhrase] = []
}

@MainActor
final class PhraseStore: ObservableObject {
  @Published private(set) var groups: [PhraseGroup] = []
  @Published var error: String?
  private var readable = true
  private let file: URL

  init(directory: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("MaccyPhraseLibrary")) {
    file = directory.appendingPathComponent("phrases.json")
    do {
      if FileManager.default.fileExists(atPath: file.path) {
        groups = try JSONDecoder().decode([PhraseGroup].self, from: Data(contentsOf: file))
      } else {
        groups = [PhraseGroup(name: "社群")]
      }
    } catch {
      readable = false
      self.error = "无法读取话术库：\(error.localizedDescription)"
    }
  }

  @discardableResult
  func save(_ next: [PhraseGroup]) -> Bool {
    guard readable else { error = "请先恢复话术库文件再保存。"; return false }
    do {
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(next).write(to: file, options: .atomic)
      groups = next
      return true
    } catch {
      self.error = "未能保存：\(error.localizedDescription)"
      return false
    }
  }
}

private struct PhraseEdit: Identifiable {
  let id = UUID()
  let groupID: UUID
  let phraseID: UUID?
  let category: Bool
  var name: String
  var text: String
}

// MARK: - Native macOS Vibrancy Helper

struct VisualEffectBackdrop: NSViewRepresentable {
  var material: NSVisualEffectView.Material
  var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

  func makeNSView(context: Context) -> NSVisualEffectView {
    let view = NSVisualEffectView()
    view.material = material
    view.blendingMode = blendingMode
    view.state = .followsWindowActiveState
    return view
  }

  func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
    nsView.material = material
    nsView.blendingMode = blendingMode
  }
}

// MARK: - Reusable Apple-Style Components

struct ShortcutBadge: View {
  let text: String
  var body: some View {
    Text(text)
      .font(.system(size: 10.5, weight: .medium, design: .rounded))
      .foregroundStyle(.secondary)
      .padding(.horizontal, 5)
      .padding(.vertical, 2)
      .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
  }
}

private struct SidebarCategoryRow: View {
  let name: String
  let count: Int
  let isSelected: Bool
  let action: () -> Void
  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      HStack(spacing: 8) {
        Image(systemName: isSelected ? "folder.fill" : "folder")
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
          .frame(width: 18)

        Text(name)
          .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
          .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.85))
          .lineLimit(1)

        Spacer(minLength: 4)

        Text("\(count)")
          .font(.system(size: 11, weight: .medium, design: .rounded))
          .monospacedDigit()
          .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
          .padding(.horizontal, 6)
          .padding(.vertical, 1.5)
          .background(
            isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06),
            in: Capsule()
          )
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 7)
      .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
    .buttonStyle(.plain)
    .background(
      RoundedRectangle(cornerRadius: 8, style: .continuous)
        .fill(
          isSelected
            ? Color.accentColor.opacity(0.14)
            : (isHovered ? Color.primary.opacity(0.05) : Color.clear)
        )
    )
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.12)) {
        isHovered = hovering
      }
    }
  }
}

private struct PhraseCard: View {
  let phrase: SavedPhrase
  let isSelected: Bool
  let isJustCopied: Bool
  let onSelect: () -> Void
  let onCopy: () -> Void
  let onEdit: () -> Void
  let onDelete: () -> Void

  @State private var isHovered = false
  @State private var isExpanded = false

  private var isLongText: Bool {
    phrase.text.count > 130 || phrase.text.components(separatedBy: .newlines).count > 4
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .center, spacing: 8) {
        if !phrase.title.isEmpty {
          Text(phrase.title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.primary)
            .lineLimit(1)
        } else {
          Text("未命名话术")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.tertiary)
        }

        Spacer(minLength: 8)

        Button(action: onCopy) {
          Image(systemName: isJustCopied ? "checkmark" : "doc.on.doc")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isJustCopied ? Color.white : (isHovered || isSelected ? Color.white : Color.secondary))
            .frame(width: 28, height: 28)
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
        .help(isJustCopied ? "已复制" : "复制话术 (选中后也可按 ⌘C)")
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isJustCopied)

        Menu {
          Button {
            onEdit()
          } label: {
            Label("编辑", systemImage: "pencil")
          }
          Divider()
          Button(role: .destructive) {
            onDelete()
          } label: {
            Label("删除", systemImage: "trash")
          }
        } label: {
          Image(systemName: "ellipsis")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: 26, height: 26)
            .background(
              Circle()
                .fill(isHovered ? Color.primary.opacity(0.06) : Color.clear)
            )
            .contentShape(Circle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
      }

      Text(phrase.text)
        .font(.system(size: 13))
        .foregroundStyle(.primary.opacity(0.82))
        .lineSpacing(4)
        .lineLimit(isExpanded ? nil : 4)
        .frame(maxWidth: .infinity, alignment: .leading)

      if isLongText {
        HStack {
          Button {
            withAnimation(.easeInOut(duration: 0.2)) {
              isExpanded.toggle()
            }
          } label: {
            HStack(spacing: 3) {
              Text(isExpanded ? "收起" : "展开全文")
              Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                .font(.system(size: 9, weight: .semibold))
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(Color.accentColor.opacity(0.85))
          }
          .buttonStyle(.plain)

          Spacer()

          Text("\(phrase.text.count) 字")
            .font(.system(size: 11, design: .rounded))
            .foregroundStyle(.tertiary)
        }
        .padding(.top, 2)
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
    .background(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .fill(Color(nsColor: .controlBackgroundColor))
    )
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .fill(isSelected ? Color.accentColor.opacity(0.04) : Color.clear)
        .allowsHitTesting(false)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(
          isJustCopied
            ? Color.green.opacity(0.55)
            : (isSelected ? Color.accentColor.opacity(0.55) : Color.primary.opacity(isHovered ? 0.14 : 0.07)),
          lineWidth: isSelected || isJustCopied ? 1.5 : 1
        )
    )
    .shadow(
      color: Color.black.opacity(isHovered || isSelected ? 0.08 : 0.035),
      radius: isHovered || isSelected ? 8 : 3,
      x: 0,
      y: isHovered || isSelected ? 3 : 1
    )
    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    .onTapGesture {
      onSelect()
    }
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.15)) {
        isHovered = hovering
      }
    }
  }
}

// MARK: - Main Phrase Library View

struct PhraseLibrary: View {
  @ObservedObject var store: PhraseStore
  var copied: () -> Void
  var isActive: Bool = true
  @State private var selection: UUID?
  @State private var selectedPhraseID: UUID?
  @State private var edit: PhraseEdit?
  @State private var remove: SavedPhrase?
  @State private var searchText = ""
  @State private var copiedPhraseID: UUID?
  @State private var addCategoryHovered = false
  @State private var keyMonitor: Any?
  @State private var activeTab = true
  @FocusState private var searchFocused: Bool

  private var group: PhraseGroup? { store.groups.first { $0.id == selection } ?? store.groups.first }

  private var filteredPhrases: [SavedPhrase] {
    guard let group else { return [] }
    let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    if query.isEmpty { return group.phrases }
    return group.phrases.filter {
      $0.title.localizedCaseInsensitiveContains(query) || $0.text.localizedCaseInsensitiveContains(query)
    }
  }

  private func copyPhrase(_ phrase: SavedPhrase) {
    let board = NSPasteboard.general
    board.clearContents()
    if board.setString(phrase.text, forType: .string) {
      selectedPhraseID = phrase.id
      copiedPhraseID = phrase.id
      copied()
    } else {
      store.error = "未能写入剪贴板，请重试。"
    }
  }

  var body: some View {
    HStack(spacing: 0) {
      // Translucent Native Sidebar
      VStack(alignment: .leading, spacing: 0) {
        HStack {
          Text("分类")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
          Spacer()
          Text("\(store.groups.count)")
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 8)

        ScrollView {
          VStack(alignment: .leading, spacing: 3) {
            ForEach(store.groups) { item in
              SidebarCategoryRow(
                name: item.name,
                count: item.phrases.count,
                isSelected: group?.id == item.id
              ) {
                selection = item.id
                searchText = ""
              }
              .contextMenu {
                Button {
                  edit = PhraseEdit(groupID: item.id, phraseID: nil, category: true, name: item.name, text: "")
                } label: {
                  Label("重命名分类", systemImage: "pencil")
                }
                Divider()
                Button(role: .destructive) {
                  store.save(store.groups.filter { $0.id != item.id })
                } label: {
                  Label("删除空分类", systemImage: "trash")
                }
                .disabled(!item.phrases.isEmpty)
              }
            }
          }
          .padding(.horizontal, 8)
          .padding(.bottom, 8)
        }

        Divider().opacity(0.6)

        Button {
          edit = PhraseEdit(groupID: UUID(), phraseID: nil, category: true, name: "", text: "")
        } label: {
          HStack(spacing: 6) {
            Image(systemName: "folder.badge.plus")
              .font(.system(size: 12.5, weight: .medium))
              .foregroundStyle(Color.accentColor)
            Text("新建分类")
              .font(.system(size: 12.5, weight: .medium))
            Spacer()
            ShortcutBadge(text: "⇧⌘N")
          }
          .padding(.horizontal, 10)
          .padding(.vertical, 7)
          .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
              .fill(addCategoryHovered ? Color.primary.opacity(0.06) : Color.clear)
          )
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("n", modifiers: [.command, .shift])
        .padding(8)
        .onHover { addCategoryHovered = $0 }
      }
      .frame(width: 196)
      .background(VisualEffectBackdrop(material: .sidebar, blendingMode: .behindWindow))

      Divider()

      // Right Content Canvas
      VStack(alignment: .leading, spacing: 0) {
        // Group Header + Search + Primary CTA
        HStack(spacing: 12) {
          VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
              Text(group?.name ?? "话术库")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.primary)
              if let group {
                Text("\(group.phrases.count) 条")
                  .font(.system(size: 12, weight: .medium, design: .rounded))
                  .foregroundStyle(.secondary)
              }
            }
          }

          Spacer(minLength: 8)

          if let group, !group.phrases.isEmpty {
            HStack(spacing: 6) {
              Image(systemName: "magnifyingglass")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
              TextField("搜索话术", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .focused($searchFocused)
                .frame(width: 130)
              if !searchText.isEmpty {
                Button {
                  searchText = ""
                } label: {
                  Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
              }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5.5)
            .background(
              RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.055))
            )
            .overlay(
              RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
          }

          if let group {
            Button {
              edit = PhraseEdit(groupID: group.id, phraseID: nil, category: false, name: "", text: "")
            } label: {
              HStack(spacing: 5) {
                Image(systemName: "plus")
                  .font(.system(size: 11.5, weight: .bold))
                Text("新建话术")
                  .font(.system(size: 12.5, weight: .semibold))
              }
              .foregroundStyle(.white)
              .padding(.horizontal, 12)
              .padding(.vertical, 6)
              .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
            .keyboardShortcut("n", modifiers: .command)
            .help("新建话术 (⌘N)")
          }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)

        Divider().opacity(0.6)

        if let group, !filteredPhrases.isEmpty {
          ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
              ForEach(filteredPhrases) { phrase in
                PhraseCard(
                  phrase: phrase,
                  isSelected: selectedPhraseID == phrase.id,
                  isJustCopied: copiedPhraseID == phrase.id,
                  onSelect: {
                    searchFocused = false
                    NSApp.keyWindow?.makeFirstResponder(nil)
                    selectedPhraseID = phrase.id
                  },
                  onCopy: {
                    copyPhrase(phrase)
                  },
                  onEdit: {
                    edit = PhraseEdit(groupID: group.id, phraseID: phrase.id, category: false, name: phrase.title, text: phrase.text)
                  },
                  onDelete: {
                    remove = phrase
                  }
                )
              }
            }
            .padding(20)
          }
          .task(id: copiedPhraseID) {
            guard copiedPhraseID != nil else { return }
            do {
              try await Task.sleep(for: .seconds(1.5))
              copiedPhraseID = nil
            } catch {}
          }
        } else {
          // Apple-style Empty State
          VStack(spacing: 12) {
            Image(systemName: searchText.isEmpty ? "text.bubble" : "magnifyingglass")
              .font(.system(size: 34, weight: .light))
              .foregroundStyle(.tertiary)
            Text(
              group == nil
                ? "还没有分类"
                : (searchText.isEmpty ? "这个分类还没有话术" : "没有找到匹配的话术")
            )
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.primary.opacity(0.8))
            Text(
              group == nil
                ? "先在左侧新建一个分类来整理你的常用回复。"
                : (searchText.isEmpty ? "点击右上角「新建话术」或按 ⌘N 添加第一条常用语。" : "试试更换其他关键词。")
            )
            .font(.system(size: 12.5))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            if let group, searchText.isEmpty {
              Button {
                edit = PhraseEdit(groupID: group.id, phraseID: nil, category: false, name: "", text: "")
              } label: {
                Label("新建话术", systemImage: "plus")
                  .font(.system(size: 12.5, weight: .medium))
                  .padding(.horizontal, 14)
                  .padding(.vertical, 6)
              }
              .buttonStyle(.borderedProminent)
              .controlSize(.regular)
              .padding(.top, 4)
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .padding(32)
        }
      }
      .background(Color(nsColor: .windowBackgroundColor))
    }
    .frame(minWidth: 640, minHeight: 380)
    .sheet(item: $edit) { item in
      PhraseEditor(item: item, store: store) { selection = item.groupID; edit = nil }
    }
    .alert("删除这条话术？", isPresented: Binding(get: { remove != nil }, set: { if !$0 { remove = nil } })) {
      Button("取消", role: .cancel) {}
      Button("删除", role: .destructive) {
        guard let group, let remove, let i = store.groups.firstIndex(where: { $0.id == group.id }) else { return }
        var next = store.groups
        next[i].phrases.removeAll { $0.id == remove.id }
        store.save(next)
      }
    } message: {
      Text("删除后无法恢复。")
    }
    .alert("话术库", isPresented: Binding(get: { store.error != nil && edit == nil }, set: { if !$0 { store.error = nil } })) {
      Button("好") { store.error = nil }
    } message: { Text(store.error ?? "") }
    .onChange(of: isActive, initial: true) {
      activeTab = isActive
    }
    .onAppear {
      guard keyMonitor == nil else { return }
      keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let key = event.charactersIgnoringModifiers?.lowercased()
        let handled = MainActor.assumeIsolated {
          guard activeTab,
                edit == nil,
                flags == .command,
                key == "c",
                NSApp.keyWindow?.attachedSheet == nil,
                !(NSApp.keyWindow?.firstResponder is NSTextView),
                let id = selectedPhraseID,
                let phrase = store.groups.flatMap(\.phrases).first(where: { $0.id == id })
          else {
            return false
          }
          copyPhrase(phrase)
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

// MARK: - Native-Styled Sheet Editor

private struct PhraseEditor: View {
  @State var item: PhraseEdit
  @ObservedObject var store: PhraseStore
  let saved: () -> Void
  @Environment(\.dismiss) private var dismiss

  private var sheetTitle: String {
    if item.category {
      return item.name.isEmpty ? "新建分类" : "重命名分类"
    }
    return item.phraseID == nil ? "新建话术" : "编辑话术"
  }

  private var canSave: Bool {
    !(item.category ? item.name : item.text).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack(spacing: 10) {
        Image(systemName: item.category ? "folder.badge.plus" : "square.and.pencil")
          .font(.system(size: 16, weight: .semibold))
          .foregroundStyle(Color.accentColor)
          .frame(width: 32, height: 32)
          .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        Text(sheetTitle)
          .font(.system(size: 16, weight: .semibold))
        Spacer()
      }

      VStack(alignment: .leading, spacing: 6) {
        Text(item.category ? "分类名称" : "标题（选填）")
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(.secondary)
        TextField(item.category ? "例如：社群、商务合作、售后" : "给这条话术起个好记的名字", text: $item.name)
          .textFieldStyle(.plain)
          .font(.system(size: 13.5))
          .padding(.horizontal, 10)
          .padding(.vertical, 8)
          .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .fill(Color(nsColor: .textBackgroundColor))
          )
          .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
          )
      }

      if !item.category {
        VStack(alignment: .leading, spacing: 6) {
          HStack {
            Text("话术正文")
              .font(.system(size: 12, weight: .medium))
              .foregroundStyle(.secondary)
            Spacer()
            Text("\(item.text.count) 字")
              .font(.system(size: 11, design: .rounded))
              .foregroundStyle(.tertiary)
          }

          ZStack(alignment: .topLeading) {
            if item.text.isEmpty {
              Text("输入要一键复制的常用回复内容…")
                .font(.system(size: 13.5))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .allowsHitTesting(false)
            }
            TextEditor(text: $item.text)
              .font(.system(size: 13.5))
              .scrollContentBackground(.hidden)
              .padding(.horizontal, 7)
              .padding(.vertical, 6)
          }
          .frame(minHeight: 150)
          .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .fill(Color(nsColor: .textBackgroundColor))
          )
          .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
          )
        }
      }

      if let error = store.error {
        HStack(spacing: 6) {
          Image(systemName: "exclamationmark.triangle.fill")
          Text(error)
        }
        .font(.system(size: 12))
        .foregroundStyle(.red)
      }

      Divider()

      HStack(spacing: 10) {
        Text("⌘↩ 保存 · Esc 取消")
          .font(.system(size: 11))
          .foregroundStyle(.tertiary)
        Spacer()
        Button("取消") {
          store.error = nil
          dismiss()
        }
        .keyboardShortcut(.cancelAction)
        .buttonStyle(.bordered)
        .controlSize(.large)

        Button("保存", action: save)
          .keyboardShortcut(.return, modifiers: .command)
          .buttonStyle(.borderedProminent)
          .controlSize(.large)
          .disabled(!canSave)
      }
    }
    .padding(22)
    .frame(width: 460)
  }

  private func save() {
    var next = store.groups
    let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
    let index = next.firstIndex { $0.id == item.groupID }
    if item.category {
      guard !next.contains(where: { $0.id != item.groupID && $0.name == name }) else { store.error = "已有同名分类。"; return }
      if let index { next[index].name = name }
      else { next.append(PhraseGroup(id: item.groupID, name: name)) }
    } else if let index {
      let phrase = SavedPhrase(id: item.phraseID ?? UUID(), title: name, text: item.text)
      if let i = next[index].phrases.firstIndex(where: { $0.id == phrase.id }) { next[index].phrases[i] = phrase }
      else { next[index].phrases.append(phrase) }
    }
    if store.save(next) { store.error = nil; saved() }
  }
}

// MARK: - Top Navigation & Window Shell

enum LibraryTab: String, CaseIterable {
  case phrases = "常用话术"
  case history = "剪贴板历史"

  var icon: String {
    switch self {
    case .phrases: return "text.bubble"
    case .history: return "clock.arrow.circlepath"
    }
  }
}

@MainActor
private final class LibraryNavigation: ObservableObject {
  @Published var tab = LibraryTab.phrases
}

private struct LibraryHome: View {
  @ObservedObject var navigation: LibraryNavigation
  @StateObject private var store = PhraseStore()
  let returnToPreviousApp: () -> Void
  @State private var confirmation: UUID?
  @Namespace private var tabNamespace

  private func confirmCopy() {
    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
      confirmation = UUID()
    }
  }

  var body: some View {
    VStack(spacing: 0) {
      // Unified macOS Titlebar with Centered Segmented Control
      ZStack {
        // Subtle Apple Segmented Control
        HStack(spacing: 2) {
          ForEach(LibraryTab.allCases, id: \.self) { tab in
            let isPhrases = tab == .phrases
            let isSelected = navigation.tab == tab
            Button {
              withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                navigation.tab = tab
              }
            } label: {
              HStack(spacing: 5) {
                Image(systemName: tab.icon)
                  .font(.system(size: 11.5, weight: .medium))
                Text(tab.rawValue)
                  .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                Text(isPhrases ? "⌘1" : "⌘2")
                  .font(.system(size: 10.5, weight: .regular, design: .rounded))
                  .foregroundStyle(isSelected ? .secondary : .tertiary)
              }
              .foregroundStyle(isSelected ? .primary : .secondary)
              .padding(.horizontal, 12)
              .padding(.vertical, 5)
              .background {
                if isSelected {
                  RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)
                    .matchedGeometryEffect(id: "activeTab", in: tabNamespace)
                }
              }
              .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .keyboardShortcut(isPhrases ? "1" : "2", modifiers: .command)
          }
        }
        .padding(3)
        .background(
          RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(Color.primary.opacity(0.06))
        )
      }
      .padding(.horizontal, 78) // Clear macOS traffic lights cleanly
      .frame(maxWidth: .infinity)
      .frame(height: 44)
      .background(VisualEffectBackdrop(material: .titlebar, blendingMode: .withinWindow))

      Divider()

      // Main Content Area + Floating Copy Toast
      ZStack(alignment: .bottom) {
        ZStack {
          PhraseLibrary(store: store, copied: confirmCopy, isActive: navigation.tab == .phrases)
            .opacity(navigation.tab == .phrases ? 1 : 0)
            .disabled(navigation.tab != .phrases)
            .allowsHitTesting(navigation.tab == .phrases)
            .accessibilityHidden(navigation.tab != .phrases)
          if navigation.tab == .history {
            ClipboardHistoryTab(copied: confirmCopy, returnToPreviousApp: returnToPreviousApp)
          }
        }

        if confirmation != nil {
          HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
              .foregroundStyle(.green)
            Text("已复制到剪贴板")
              .font(.system(size: 12.5, weight: .medium))
          }
          .padding(.horizontal, 14)
          .padding(.vertical, 8)
          .background(.regularMaterial, in: Capsule())
          .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 1))
          .shadow(color: Color.black.opacity(0.14), radius: 10, x: 0, y: 4)
          .padding(.bottom, 16)
          .transition(.move(edge: .bottom).combined(with: .opacity))
          .allowsHitTesting(false)
        }
      }
      .task(id: confirmation) {
        guard confirmation != nil else { return }
        do {
          try await Task.sleep(for: .seconds(1.5))
          withAnimation(.easeOut(duration: 0.2)) {
            confirmation = nil
          }
        } catch {}
      }

      Divider()

      // Minimal Footer Status Bar
      HStack(spacing: 12) {
        if navigation.tab == .phrases {
          HStack(spacing: 5) {
            ShortcutBadge(text: "⌃⌘P")
            Text("任意应用呼出")
          }
          HStack(spacing: 5) {
            ShortcutBadge(text: "⌘C")
            Text("复制选中")
          }
          HStack(spacing: 5) {
            ShortcutBadge(text: "⌘N")
            Text("新建话术")
          }
        } else {
          HStack(spacing: 5) {
            ShortcutBadge(text: "↑ ↓")
            Text("选择记录")
          }
          HStack(spacing: 5) {
            ShortcutBadge(text: "↩")
            Text("复制并返回")
          }
          HStack(spacing: 5) {
            ShortcutBadge(text: "⌘V")
            Text("粘贴")
          }
        }
        Spacer()
      }
      .font(.system(size: 11))
      .foregroundStyle(.secondary)
      .padding(.horizontal, 14)
      .frame(height: 28)
      .background(VisualEffectBackdrop(material: .headerView, blendingMode: .withinWindow))
      .help("工具运行时，在任意应用按 Command + Control + P 即可回到常用话术。")
    }
    .ignoresSafeArea(.container, edges: .top)
  }
}

@MainActor
final class PhraseWindow {
  static let shared = PhraseWindow()
  private var window: NSWindow?
  private var previous: NSRunningApplication?

  private let navigation = LibraryNavigation()

  func show(_ tab: LibraryTab = .phrases) {
    navigation.tab = tab
    let front = NSWorkspace.shared.frontmostApplication
    if front?.processIdentifier != ProcessInfo.processInfo.processIdentifier { previous = front }
    if window == nil {
      let view = LibraryHome(navigation: navigation, returnToPreviousApp: { [weak self] in
        self?.window?.orderOut(nil)
        self?.previous?.activate(options: [])
      })
      let w = NSWindow(contentViewController: NSHostingController(rootView: view))
      w.title = "常用话术"
      w.styleMask = [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView]
      w.titlebarAppearsTransparent = true
      w.titleVisibility = .hidden
      w.toolbar = NSToolbar()
      w.toolbarStyle = .unifiedCompact
      w.isMovableByWindowBackground = true
      w.setContentSize(NSSize(width: 780, height: 500))
      w.minSize = NSSize(width: 640, height: 420)
      w.center()
      w.isReleasedWhenClosed = false
      window = w
    }
    NSApp.activate(ignoringOtherApps: true)
    if window?.isMiniaturized == true { window?.deminiaturize(nil) }
    window?.makeKeyAndOrderFront(nil)
  }
}
