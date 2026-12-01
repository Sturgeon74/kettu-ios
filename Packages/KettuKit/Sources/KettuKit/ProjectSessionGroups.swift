import Foundation

/// The projects and source folders that own a computer's visible conversations.
public struct ProjectSessionGroup: Identifiable {
  public struct Folder: Identifiable {
    public let path: String
    public let sessions: [SessionSummary]

    public var id: String { path }
  }

  /// Nil for No project. A path without project metadata still has a group.
  public let path: String?
  public let project: Project?
  public let sessions: [SessionSummary]
  public let folders: [Folder]

  public var id: String? { path }

  public static func make(projects: [Project], sessions: [SessionSummary]) -> [Self] {
    let byPath = Dictionary(projects.map { ($0.path, $0) }, uniquingKeysWith: { first, _ in first })
    var folderOwners: [String: String] = [:]
    for project in projects {
      for folder in project.folders ?? [] where byPath[folder] == nil && folderOwners[folder] == nil {
        folderOwners[folder] = project.path
      }
    }

    var roots: [String?: [SessionSummary]] = [:]
    var children: [String: [SessionSummary]] = [:]
    var unknownPaths: [String] = []
    for session in sessions.sorted(by: precedes) {
      if session.scratch {
        roots[nil, default: []].append(session)
        continue
      }
      let path = session.projectPath
      if folderOwners[path] != nil {
        children[path, default: []].append(session)
        continue
      }
      let owner = byPath[path] ?? session.projectOwner.flatMap { byPath[$0] }
      let key = owner?.path ?? path
      if owner == nil && roots[key] == nil { unknownPaths.append(key) }
      roots[key, default: []].append(session)
    }

    var result: [Self] = []
    if let scratch = roots[nil] {
      result.append(Self(path: nil, project: nil, sessions: scratch, folders: []))
    }
    for project in projects {
      var seen = Set<String>()
      let folders = (project.folders ?? []).compactMap { path -> Folder? in
        guard folderOwners[path] == project.path, seen.insert(path).inserted else { return nil }
        return Folder(path: path, sessions: children[path] ?? [])
      }
      let direct = roots[project.path] ?? []
      // Keep conversations discoverable if their project was archived on the host.
      if project.archivedAt != nil && direct.isEmpty && folders.allSatisfy({ $0.sessions.isEmpty }) { continue }
      result.append(Self(path: project.path, project: project, sessions: direct, folders: folders))
    }
    result += unknownPaths.map { Self(path: $0, project: nil, sessions: roots[$0] ?? [], folders: []) }
    return result
  }

  private static func precedes(_ first: SessionSummary, _ second: SessionSummary) -> Bool {
    switch (first.pinnedAt, second.pinnedAt) {
    case (let lhs?, let rhs?) where lhs != rhs: return lhs < rhs
    case (_?, nil): return true
    case (nil, _?): return false
    default:
      if first.updatedAt != second.updatedAt { return first.updatedAt > second.updatedAt }
      return first.id < second.id
    }
  }
}
