import Testing

@testable import KettuKit

@Suite struct ProjectSessionGroupTests {
  @Test func groupsDeclaredSourceFoldersAndKeepsHistoricalOwnership() throws {
    let tracker = try project("/tracker", folders: ["/tracker", "/web", "/api", "/moved"])
    let moved = try project("/moved")
    let groups = ProjectSessionGroup.make(
      projects: [tracker, moved],
      sessions: [
        try session("web", path: "/web"),
        try session("historical", path: "/old", owner: "/tracker"),
        try session("moved", path: "/moved", owner: "/tracker"),
        try session("root", path: "/tracker", pinned: 1),
      ])
    #expect(groups.map(\.path) == ["/tracker", "/moved"])
    #expect(groups[0].sessions.map(\.id) == ["root", "historical"])
    #expect(groups[0].folders.map(\.path) == ["/web", "/api"])
    #expect(groups[0].folders.map { $0.sessions.map(\.id) } == [["web"], []])
    #expect(groups[1].sessions.map(\.id) == ["moved"])
  }

  @Test func preservesScratchAndUnregisteredProjectsOnLegacyHosts() throws {
    let legacy = try project("/notes")
    let groups = ProjectSessionGroup.make(
      projects: [legacy],
      sessions: [
        try session("scratch", path: "/notes", scratch: true),
        try session("legacy", path: "/notes"),
        try session("orphan", path: "/unregistered"),
      ])
    #expect(legacy.folders == nil)
    #expect(groups.map(\.path) == [nil, "/notes", "/unregistered"])
    #expect(groups.map { $0.sessions.map(\.id) } == [["scratch"], ["legacy"], ["orphan"]])
    #expect(groups.allSatisfy { $0.folders.isEmpty })
  }

  private func project(_ path: String, folders: [String]? = nil) throws -> Project {
    var json: [String: JSONValue] = ["path": .string(path), "name": "Project", "missing": false, "lastOpenedAt": 1]
    json["folders"] = folders.map { .array($0.map(JSONValue.string)) }
    return try JSONValue.object(json).decode()
  }

  private func session(
    _ id: String, path: String, owner: String? = nil, pinned: Double? = nil, scratch: Bool = false
  ) throws -> SessionSummary {
    var json: [String: JSONValue] = [
      "id": .string(id), "agentId": "codex", "projectPath": .string(path), "title": .string(id),
      "scratch": .bool(scratch), "status": "ready", "attention": "none", "permissionCount": 0,
      "createdAt": 1, "updatedAt": 2, "origin": "user", "missing": false,
    ]
    json["projectOwner"] = owner.map(JSONValue.string)
    json["pinnedAt"] = pinned.map(JSONValue.double)
    return try JSONValue.object(json).decode()
  }
}
