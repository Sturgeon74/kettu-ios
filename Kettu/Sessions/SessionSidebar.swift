import KettuKit
import SwiftUI

/// The regular-width navigation and each computer's project and conversation tree.
struct SessionSidebar: View {
  @Binding var selection: SidebarItem?
  @Environment(AppModel.self) private var app

  private var computers: [HostModel] {
    if let host = app.hostFilter.flatMap(app.host) { return [host] }
    return app.hosts
  }

  var body: some View {
    List(selection: $selection) {
      Section {
        sectionRow(.sessions, "Sessions", .sessions, badge: app.waitingCount)
        sectionRow(.bots, "Bots", .bot, badge: app.botNeedsYouCount)
        sectionRow(.artifacts, "Artifacts", .artifacts)
        sectionRow(.usage, "Usage", .usage)
        Button {
          app.open(.settings)
        } label: {
          Label("Settings", image: .settings)
        }
        .buttonStyle(.borderless)
        .selectionDisabled()
        .keyboardShortcut(",", modifiers: .command)
        .accessibilityIdentifier("sidebar-settings")
      }
      ForEach(computers) { host in
        Section {
          SidebarComputer(host: host)
        } header: {
          if host.id == computers.first?.id {
            HStack {
              Text("Computers")
              Spacer()
              if app.hosts.count > 1 { computerFilter }
            }
          }
        }
      }
    }
    .listStyle(.sidebar)
    .listSectionSpacing(.compact)
    .navigationTitle("")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) { SearchButton() }
      KettuToolbarSpacer(placement: .topBarTrailing)
      ToolbarItem(placement: .topBarTrailing) { NewSessionButton() }
    }
  }

  private var computerFilter: some View {
    @Bindable var app = app
    return Menu {
      Picker("Computers", selection: $app.hostFilter) {
        Text("All").tag(String?.none)
        ForEach(app.hosts) { host in
          Text(verbatim: host.displayName).tag(Optional(host.id))
        }
      }
    } label: {
      HStack(spacing: 4) {
        Text(app.hostFilter.flatMap(app.host)?.displayName ?? String(localized: "All"))
          .lineLimit(1)
        Image(icon: .chevronDown).font(Typography.icon(10, .semibold))
      }
      .textCase(nil)
    }
    .accessibilityLabel("Computers")
    .accessibilityValue(app.hostFilter.flatMap(app.host)?.displayName ?? String(localized: "All"))
  }

  private func sectionRow(
    _ section: AppSection, _ title: LocalizedStringKey, _ icon: ImageResource, badge: Int = 0
  ) -> some View {
    Label(title, image: icon)
      .badge(badge)
      .tag(SidebarItem.section(section))
  }
}

private struct SidebarComputer: View {
  let host: HostModel
  @Environment(AppModel.self) private var app
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let computerKey = foldKey("computer")
    let open = app.folds.isOpen(key: computerKey, defaultOpen: true)
    let sessions = host.visibleSessions
    disclosure(key: computerKey, open: open) {
      HostIcon(host.info, size: 16, relativeTo: .subheadline)
        .foregroundStyle(Palette.ink2)
        .accessibilityHidden(true)
      Text(verbatim: host.displayName)
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
      ConnectionMark(signal: host.signal)
      Text(verbatim: host.homeConnection)
        .font(Typography.facts)
        .foregroundStyle(Palette.ink3)
        .lineLimit(1)
      Spacer(minLength: 0)
      if !open { SidebarActivityMark(sessions: sessions) }
    }
    .listRowInsets(rowInsets(indent: 0))
    .selectionDisabled()

    if open {
      let groups = ProjectSessionGroup.make(projects: host.projects, sessions: sessions)
      if groups.isEmpty, host.loaded {
        Text("No sessions yet")
          .font(.subheadline)
          .foregroundStyle(Palette.ink3)
          .listRowInsets(rowInsets(indent: 22))
          .selectionDisabled()
      }
      ForEach(groups) { group in
        projectRow(group)
      }
    }
  }

  @ViewBuilder private func projectRow(_ group: ProjectSessionGroup) -> some View {
    let key = foldKey(group.path == nil ? "scratch" : "project", path: group.path)
    let open = app.folds.isOpen(key: key, defaultOpen: true)
    let title = group.path.map { path in Text(verbatim: group.project?.name ?? folderName(path)) } ?? Text("No project")
    HStack(spacing: 0) {
      disclosure(key: key, open: open) {
        ProjectSidebarIcon(icon: group.project?.icon, scratch: group.path == nil)
        title
          .font(.subheadline.weight(.medium))
          .lineLimit(1)
        Spacer(minLength: 4)
        if !open { SidebarActivityMark(sessions: group.sessions + group.folders.flatMap(\.sessions)) }
      }
      Button {
        app.startNewSession(NewSessionTarget(hostId: host.id, projectPath: group.path))
      } label: {
        Image(icon: .plus)
          .font(Typography.icon(15))
          .frame(width: 44, height: 44)
          .contentShape(Rectangle())
      }
      .buttonStyle(.borderless)
      .hoverEffect(.highlight)
      .disabled(!host.state.isConnected || group.project?.missing == true || group.project?.archivedAt != nil)
      .foregroundStyle(Palette.ink2)
      .accessibilityLabel("New session")
      .accessibilityHint(title)
      .accessibilityIdentifier("sidebar-project-new-session")
    }
    .listRowInsets(rowInsets(indent: 12, trailing: 8))
    .selectionDisabled()

    if open {
      sessions(group.sessions, indent: 34)
      ForEach(group.folders) { folder in
        folderRow(folder)
      }
    }
  }

  @ViewBuilder private func folderRow(_ folder: ProjectSessionGroup.Folder) -> some View {
    let key = foldKey("folder", path: folder.path)
    let open = app.folds.isOpen(key: key, defaultOpen: true)
    disclosure(key: key, open: open) {
      Image(icon: .folder)
        .font(Typography.icon(14))
        .foregroundStyle(Palette.ink3)
        .accessibilityHidden(true)
      Text(verbatim: folderName(folder.path))
        .font(.subheadline)
        .lineLimit(1)
      Spacer(minLength: 4)
      if !open { SidebarActivityMark(sessions: folder.sessions) }
    }
    .listRowInsets(rowInsets(indent: 30))
    .selectionDisabled()

    if open { sessions(folder.sessions, indent: 52) }
  }

  private func sessions(_ summaries: [SessionSummary], indent: CGFloat) -> some View {
    ForEach(summaries) { summary in
      SidebarConversation(host: host, summary: summary, indent: indent)
    }
  }

  private func disclosure<Content: View>(
    key: String, open: Bool, @ViewBuilder content: () -> Content
  ) -> some View {
    Button {
      withAnimation(reduceMotion ? nil : .smooth(duration: 0.22)) { app.folds.set(key: key, open: !open) }
    } label: {
      HStack(spacing: 7) {
        Image(icon: open ? .chevronDown : .chevronRight)
          .font(Typography.icon(11, .semibold))
          .foregroundStyle(Palette.ink3)
          .frame(width: 13)
          .accessibilityHidden(true)
        content()
      }
      .foregroundStyle(Palette.ink)
      .frame(minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.borderless)
    .hoverEffect(.highlight)
    .accessibilityValue(open ? Text("Expanded") : Text("Collapsed"))
  }

  private func foldKey(_ kind: String, path: String? = nil) -> String {
    "ipad-sidebar/\(kind)/\(host.id)/\(path ?? "")"
  }

  private func folderName(_ path: String) -> String {
    let name = (path.replacingOccurrences(of: "\\", with: "/") as NSString).lastPathComponent
    return name.isEmpty ? path : name
  }
}

private struct SidebarConversation: View {
  let host: HostModel
  let summary: SessionSummary
  let indent: CGFloat
  @Environment(AppModel.self) private var app

  var body: some View {
    let subagents = host.subagents(of: summary.id)
    let children = SessionSubagents.childSessions(of: summary.id, in: host.summaries)
    let hasChildren = !children.isEmpty
    let foldKey = "\(host.id)/\(summary.id)"
    let childSelected = children.contains { app.selection == SessionRef(hostId: host.id, sessionId: $0.id) }
    let defaultOpen = children.contains { child in
      child.working || child.waits || host.subagents(of: child.id).contains { $0.working || $0.waits }
    }
    let open = hasChildren && (childSelected || app.folds.isOpen(key: foldKey, defaultOpen: defaultOpen))
    SessionRow(
      host: host,
      summary: summary,
      subagents: subagents,
      foldedChildren: hasChildren && !open ? children.count : nil,
      childrenOpen: hasChildren ? open : nil,
      toggleChildren: hasChildren ? { app.folds.set(key: foldKey, open: !open) } : nil,
      compact: true
    )
    .contextMenu { SessionMenuItems(host: host, summary: summary) }
    .sessionSwipeActions(app: app, host: host, summary: summary)
    .listRowInsets(rowInsets(indent: indent))
    .tag(SidebarItem.session(SessionRef(hostId: host.id, sessionId: summary.id)))

    if open {
      ForEach(children) { child in
        SidebarChildRow(host: host, summary: child, subagents: host.subagents(of: child.id))
          .contextMenu { SessionMenuItems(host: host, summary: child) }
          .sessionSwipeActions(app: app, host: host, summary: child)
          .listRowInsets(rowInsets(indent: indent))
          .tag(SidebarItem.session(SessionRef(hostId: host.id, sessionId: child.id)))
      }
    }
  }
}

private struct SidebarActivityMark: View {
  let sessions: [SessionSummary]

  var body: some View {
    if sessions.contains(where: \.waits) {
      WaitDot(size: 8, still: true).accessibilityLabel("Waiting for you")
    } else if sessions.contains(where: \.working) {
      DotMatrix(size: 14).accessibilityLabel("Running")
    } else if sessions.contains(where: { $0.attention == .error }) {
      Image(icon: .alert).font(Typography.icon(14)).foregroundStyle(Palette.dangerStrong)
        .accessibilityLabel("Failed")
    } else if sessions.contains(where: { $0.attention == .unread }) {
      UnreadDot().accessibilityLabel("Unread")
    }
  }
}

private func rowInsets(indent: CGFloat, trailing: CGFloat = 14) -> EdgeInsets {
  EdgeInsets(top: 0, leading: 12 + indent, bottom: 0, trailing: trailing)
}
/// Indented child sub-session row inside the regular-width split sidebar, carrying its own
/// agent mark, status indicator, and `SubagentBadge` when it has sub-agents.
private struct SidebarChildRow: View {
  let host: HostModel
  let summary: SessionSummary
  let subagents: [SessionSummary]

  var body: some View {
    HStack(spacing: 8) {
      Image(icon: .subsession)
        .font(Typography.icon(11))
        .foregroundStyle(Palette.faint)
        .accessibilityHidden(true)
      Bubble(size: 22) {
        AgentMark(summary.agentId, size: AgentMark.harness(summary.agentId) == "codex" ? 13 : 12)
      }
      Text(verbatim: summary.shownTitle)
        .font(.subheadline)
        .fontWeight(summary.attention == .unread || summary.working || summary.waits ? .medium : .regular)
        .foregroundStyle(Palette.ink)
        .lineLimit(2)
      if !subagents.isEmpty {
        SubagentBadge(host: host, subagents: subagents).fixedSize()
      }
      Spacer(minLength: 4)
      SubSessionStateMark(summary: summary, size: 11)
    }
    .padding(.leading, 14)
    .padding(.vertical, 3)
    .opacity(host.isOffline ? 0.45 : 1)
    .accessibilityElement(children: subagents.isEmpty ? .combine : .contain)
  }
}
