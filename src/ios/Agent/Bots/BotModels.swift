//
//  BotModels.swift
//  Psyche - bot domain model (Agent/Bots)
//
//  The first-class Bot entity: where a Bot executes its agent loop (Phase 1
//  local iOS, Phase 3 remote psyche-host), its capability allowlist, and the
//  persisted profile stored in the SQLite `bots` table.
//
//  Foundation-only on purpose: this file must typecheck on its own via
//  `xcrun swiftc src/ios/Agent/Bots/BotModels.swift`, so it may not reference
//  UIKit / SwiftUI / SQLite3 / Providers (LLMTypes) anywhere.
//

import Foundation

/// Where a Bot executes its agent loop and tool calls.
/// Phase 1 ships `.localIOS`; `.remoteHost` reserves the wire-compatible slot
/// for Phase 3 Windows/macOS `psyche-host`.
enum BotExecutionTarget: Codable, Equatable, Hashable, Sendable {
    case localIOS
    case remoteHost(hostId: String, agentKind: String)

    private enum CodingKeys: String, CodingKey {
        case kind
        case hostId
        case agentKind
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(String.self, forKey: .kind)
        switch kind {
        case "remoteHost":
            let hostId = try c.decode(String.self, forKey: .hostId)
            let agentKind = try c.decode(String.self, forKey: .agentKind)
            self = .remoteHost(hostId: hostId, agentKind: agentKind)
        default:
            self = .localIOS
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .localIOS:
            try c.encode("localIOS", forKey: .kind)
        case .remoteHost(let hostId, let agentKind):
            try c.encode("remoteHost", forKey: .kind)
            try c.encode(hostId, forKey: .hostId)
            try c.encode(agentKind, forKey: .agentKind)
        }
    }

    var isLocal: Bool {
        if case .localIOS = self { return true }
        return false
    }
}

/// Per-Bot capability allowlist / toggles.
/// `allowedMCPServerIds == nil` means inherit globally enabled MCP servers;
/// non-nil means restrict strictly to the listed server IDs.
/// Same rule for `allowedSkillIds`.
struct BotToolPolicy: Codable, Equatable, Hashable, Sendable {
    var shellEnabled: Bool
    var browserEnabled: Bool
    var memoryEnabled: Bool
    var subAgentsEnabled: Bool
    var allowedMCPServerIds: [String]?
    var allowedSkillIds: [String]?

    static let `default` = BotToolPolicy(
        shellEnabled: true,
        browserEnabled: true,
        memoryEnabled: true,
        subAgentsEnabled: true,
        allowedMCPServerIds: nil,
        allowedSkillIds: nil
    )

    init(
        shellEnabled: Bool = true,
        browserEnabled: Bool = true,
        memoryEnabled: Bool = true,
        subAgentsEnabled: Bool = true,
        allowedMCPServerIds: [String]? = nil,
        allowedSkillIds: [String]? = nil
    ) {
        self.shellEnabled = shellEnabled
        self.browserEnabled = browserEnabled
        self.memoryEnabled = memoryEnabled
        self.subAgentsEnabled = subAgentsEnabled
        self.allowedMCPServerIds = allowedMCPServerIds
        self.allowedSkillIds = allowedSkillIds
    }
}

/// First-class persistent Bot entity persisted in SQLite `bots` table.
struct BotProfile: Identifiable, Codable, Equatable, Hashable, Sendable {
    /// Stable ID of the auto-migrated default Main Bot (Chief).
    static let defaultMainId = "default-main"

    let id: String
    var name: String
    /// Emoji literal or `data:image/png;base64,...` URI (mirrors SoulMetadata.icon).
    var icon: String
    /// Optional hex accent color string (e.g. "#7C5CFF") for UI tinting.
    var accentHex: String?
    /// One-line role description used in sidebar subtitle and Phase 2 group routing.
    var roleSummary: String
    /// Main Bot (Chief) cannot be deleted and has elevated team-management role in Phase 2.
    var isMain: Bool
    /// Private Bot: isolated workspace/memory, never reads global GLOBAL.md or /var/psyche/shared,
    /// cannot join group chats in Phase 2.
    var isPrivate: Bool
    var pinnedAt: Date?
    var executionTarget: BotExecutionTarget
    var modelGroupId: String?
    var modelIdOverride: String?
    /// Stores `ThinkingLevel.rawValue` ("off", "low", "medium", "high", "xhigh") so
    /// BotModels stays Foundation-only with zero dependency on Providers/LLMTypes.
    var thinkingLevelOverrideRaw: String?
    var toolPolicy: BotToolPolicy
    /// The Bot's current active ChatSession ID (latest continuous segment).
    var activeSessionId: String?
    let createdAt: Date
    var updatedAt: Date

    var isPinned: Bool { pinnedAt != nil }

    var displayIcon: String { icon.isEmpty ? "✨" : icon }

    init(
        id: String = UUID().uuidString,
        name: String,
        icon: String = "",
        accentHex: String? = nil,
        roleSummary: String = "",
        isMain: Bool = false,
        isPrivate: Bool = false,
        pinnedAt: Date? = nil,
        executionTarget: BotExecutionTarget = .localIOS,
        modelGroupId: String? = nil,
        modelIdOverride: String? = nil,
        thinkingLevelOverrideRaw: String? = nil,
        toolPolicy: BotToolPolicy = .default,
        activeSessionId: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.accentHex = accentHex
        self.roleSummary = roleSummary
        self.isMain = isMain
        self.isPrivate = isPrivate
        self.pinnedAt = pinnedAt
        self.executionTarget = executionTarget
        self.modelGroupId = modelGroupId
        self.modelIdOverride = modelIdOverride
        self.thinkingLevelOverrideRaw = thinkingLevelOverrideRaw
        self.toolPolicy = toolPolicy
        self.activeSessionId = activeSessionId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // Cheap Equatable/Hashable following [T-ios-session-list-equatable-jank]:
    // compare identity + short metadata fields and use updatedAt as proxy for heavy icon data URIs.
    static func == (lhs: BotProfile, rhs: BotProfile) -> Bool {
        lhs.id == rhs.id
            && lhs.updatedAt == rhs.updatedAt
            && lhs.name == rhs.name
            && lhs.roleSummary == rhs.roleSummary
            && lhs.isMain == rhs.isMain
            && lhs.isPrivate == rhs.isPrivate
            && lhs.pinnedAt == rhs.pinnedAt
            && lhs.accentHex == rhs.accentHex
            && lhs.executionTarget == rhs.executionTarget
            && lhs.modelGroupId == rhs.modelGroupId
            && lhs.modelIdOverride == rhs.modelIdOverride
            && lhs.thinkingLevelOverrideRaw == rhs.thinkingLevelOverrideRaw
            && lhs.toolPolicy == rhs.toolPolicy
            && lhs.activeSessionId == rhs.activeSessionId
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(updatedAt)
    }
}
