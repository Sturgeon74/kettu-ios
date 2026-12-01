import KettuKit
import SwiftUI

/// A computer's sessions by state and then by day, pushed from its page.
struct SessionListView: View {
  var hostId: String?
  var filter = HostSessionFilter.all
  @Environment(AppModel.self) private var app
  @State private var projectFilter: String?

  private struct Entry: Identifiable {
    let host: HostModel
    let summary: SessionSummary
    let hasWaitingDescendant: Bool
    let hasRunningDescendant: Bool

    var id: String { "\(host.id)/\(summary.id)" }

    var needsYou: Bool {
      summary.attention == .permission || summary.attention == .error || hasWaitingDescendant
    }

    var isRunning: Bool {
      summary.status.isRunning || hasRunningDescendant
    }
  }

  private typealias Group = (id: String, title: LocalizedStringResource, rows: [Entry])

  private var hosts: [HostModel] {
    guard let chosen = (hostId ?? app.hostFilter).flatMap(app.host) else { return app.hosts }
    return [chosen]
  }

  private var rows: [Entry] {
    hosts.flatMap { host in
      let summaries = host.summaries
      return host.visibleSessions.map { summary in
        Entry(
          host: host,
          summary: summary,
          hasWaitingDescendant: SessionSubagents.hasWaitingDescendant(of: summary.id, in: summaries),
          hasRunningDescendant: SessionSubagents.hasRunningDescendant(of: summary.id, in: summaries)
        )
      }
    }
    .filter { projectFilter == nil || $0.summary.projectPath == projectFilter }
    .filter { filter.includes($0.summary) }
    .sorted { $0.summary.updatedAt > $1.summary.updatedAt }
  }

  var body: some View {
    List {
      SwiftUI.Group {
        if projects.count > 1 {
          projectMenu.padding(.horizontal, 24).padding(.top, 14)
        }
        let groups = groups
        if groups.isEmpty {
          empty.font(.subheadline).foregroundStyle(.secondary).padding(.horizontal, 24).padding(.top, 22)
        }
        ForEach(groups, id: \.id) { group in
          SectionTitle(text: Text(group.title.shown), count: group.rows.count) { EmptyView() }
          ForEach(group.rows) { row in
            SessionLinkRow(host: row.host, summary: row.summary)
          }
        }
      }
      .plainRow()
    }
    .plainList()
    .contentMargins(.bottom, 24, for: .scrollContent)
    .navigationTitle(title)
    .navigationBarTitleDisplayMode(.inline)
    .onChange(of: app.hostFilter) { projectFilter = nil }
  }

  private var title: String {
    let name = hostId.flatMap(app.host)?.displayName ?? ""
    switch filter {
    case .all: return name
    case .running: return String(localized: "Running on \(name)")
    case .waiting: return String(localized: "Waiting on \(name)")
    }
  }

  private var empty: Text {
    if filter == .all, let host = hostId.flatMap(app.host) { return Text("No sessions on \(host.displayName) yet.") }
    return Text("No sessions yet")
  }

  // MARK: Project filter

  private var projectMenu: some View {
    Menu {
      Picker("Project", selection: $projectFilter) {
        Text("All projects").tag(String?.none)
        ForEach(projects, id: \.path) { project in
          Text(project.name).tag(Optional(project.path))
        }
      }
    } label: {
      HStack(spacing: 3) {
        Text(projects.first { $0.path == projectFilter }?.name ?? String(localized: "All projects")).lineLimit(1)
        Image(icon: .chevronDown).font(.caption2.weight(.semibold))
      }
      .font(.subheadline)
      .foregroundStyle(.secondary)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }

  /// The projects that have sessions on the computers shown.
  private var projects: [(path: String, name: String)] {
    var seen: Set<String> = []
    var list: [(path: String, name: String)] = []
    for host in hosts {
      for summary in host.visibleSessions where seen.insert(summary.projectPath).inserted {
        list.append((summary.projectPath, host.projectName(summary.projectPath)))
      }
    }
    return list.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  // MARK: Groups

  private var groups: [Group] {
    let rows = rows
    let needsYou = rows.filter(\.needsYou)
    let rest1 = rows.filter { !$0.needsYou }
    let pinned = rest1.filter { $0.summary.pinnedAt != nil }
      .sorted { ($0.summary.pinnedAt ?? 0) < ($1.summary.pinnedAt ?? 0) }
    let rest2 = rest1.filter { $0.summary.pinnedAt == nil }
    let running = rest2.filter(\.isRunning)
    let rest3 = rest2.filter { !$0.isRunning }
    let unread = rest3.filter { $0.summary.attention == .unread }
    let rest4 = rest3.filter { $0.summary.attention != .unread }
    let calendar = Calendar.current
    let today = rest4.filter { calendar.isDateInToday(Self.date($0.summary)) }
    let yesterday = rest4.filter { calendar.isDateInYesterday(Self.date($0.summary)) }
    let earlier = rest4.filter {
      !calendar.isDateInToday(Self.date($0.summary)) && !calendar.isDateInYesterday(Self.date($0.summary))
    }
    let all: [Group] = [
      ("needsYou", "Needs you", needsYou), ("pinned", "Pinned", pinned), ("running", "Running", running),
      ("unread", "Unread", unread), ("today", "Today", today), ("yesterday", "Yesterday", yesterday),
      ("earlier", "Earlier", earlier),
    ]
    return all.filter { !$0.rows.isEmpty }
  }

  private static func date(_ summary: SessionSummary) -> Date { Date(timeIntervalSince1970: summary.updatedAt / 1000) }
}
