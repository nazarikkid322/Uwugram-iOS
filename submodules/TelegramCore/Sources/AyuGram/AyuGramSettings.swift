import Foundation
import SwiftSignalKit
import Postbox

public enum AyuGramPeerIdDisplay: Int32, Codable, Equatable, Sendable {
    case hidden = 0
    case telegramApi = 1
    case botApi = 2
}

public struct AyuGramGhostModeSettings: Codable, Equatable, Sendable {
    public var sendReadMessages: Bool
    public var sendReadStories: Bool
    public var sendOnlinePackets: Bool
    public var sendUploadProgress: Bool
    public var markReadAfterAction: Bool

    public var sendReadMessagesLocked: Bool
    public var sendReadStoriesLocked: Bool
    public var sendOnlinePacketsLocked: Bool
    public var sendUploadProgressLocked: Bool

    public static let defaultValue = AyuGramGhostModeSettings(
        sendReadMessages: true,
        sendReadStories: true,
        sendOnlinePackets: true,
        sendUploadProgress: true,
        markReadAfterAction: true,
        sendReadMessagesLocked: false,
        sendReadStoriesLocked: false,
        sendOnlinePacketsLocked: false,
        sendUploadProgressLocked: false
    )

    public var isGhostModeActive: Bool {
        return !self.sendReadMessages || !self.sendReadStories || !self.sendOnlinePackets || !self.sendUploadProgress
    }

    public mutating func setGhostModeEnabled(_ enabled: Bool) {
        let send = !enabled
        if !self.sendReadMessagesLocked {
            self.sendReadMessages = send
        }
        if !self.sendReadStoriesLocked {
            self.sendReadStories = send
        }
        if !self.sendOnlinePacketsLocked {
            self.sendOnlinePackets = send
        }
        if !self.sendUploadProgressLocked {
            self.sendUploadProgress = send
        }
    }
}

public struct AyuGramRegexFilter: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var text: String
    public var enabled: Bool
    public var reversed: Bool
    public var caseInsensitive: Bool
    public var dialogId: Int64?

    public init(
        id: String = UUID().uuidString,
        text: String,
        enabled: Bool = true,
        reversed: Bool = false,
        caseInsensitive: Bool = true,
        dialogId: Int64? = nil
    ) {
        self.id = id
        self.text = text
        self.enabled = enabled
        self.reversed = reversed
        self.caseInsensitive = caseInsensitive
        self.dialogId = dialogId
    }
}

public struct AyuGramSettingsSnapshot: Codable, Equatable, Sendable {
    public var useGlobalGhostMode: Bool
    public var globalGhostMode: AyuGramGhostModeSettings
    public var perAccountGhostMode: [Int64: AyuGramGhostModeSettings]

    public var saveDeletedMessages: Bool
    public var saveMessagesHistory: Bool
    public var saveForBots: Bool
    public var saveSelfDestructingMedia: Bool
    public var semiTransparentDeletedMessages: Bool
    public var deletedMark: String
    public var editedMark: String

    public var filtersEnabled: Bool
    public var filtersEnabledInChats: Bool
    public var hideFromBlocked: Bool
    public var filters: [AyuGramRegexFilter]
    public var excludedGlobalFilters: [Int64: [String]]
    public var shadowBanIds: [Int64]

    public var allowForwardFromRestricted: Bool
    public var localPremium: Bool
    public var disableAds: Bool
    public var peerIdDisplay: AyuGramPeerIdDisplay

    public static let defaultValue = AyuGramSettingsSnapshot(
        useGlobalGhostMode: true,
        globalGhostMode: .defaultValue,
        perAccountGhostMode: [:],
        saveDeletedMessages: true,
        saveMessagesHistory: true,
        saveForBots: false,
        saveSelfDestructingMedia: true,
        semiTransparentDeletedMessages: true,
        deletedMark: "🧹",
        editedMark: "edited",
        filtersEnabled: true,
        filtersEnabledInChats: false,
        hideFromBlocked: false,
        filters: [],
        excludedGlobalFilters: [:],
        shadowBanIds: [],
        allowForwardFromRestricted: true,
        localPremium: true,
        disableAds: true,
        peerIdDisplay: .botApi
    )

    public func ghost(accountId: Int64?) -> AyuGramGhostModeSettings {
        if self.useGlobalGhostMode || accountId == nil {
            return self.globalGhostMode
        }
        return self.perAccountGhostMode[accountId!] ?? self.globalGhostMode
    }

    public mutating func updateGhost(accountId: Int64?, _ transform: (inout AyuGramGhostModeSettings) -> Void) {
        if self.useGlobalGhostMode || accountId == nil {
            transform(&self.globalGhostMode)
        } else if let accountId = accountId {
            var current = self.perAccountGhostMode[accountId] ?? self.globalGhostMode
            transform(&current)
            self.perAccountGhostMode[accountId] = current
        }
    }

    public func isShadowBanned(_ id: Int64) -> Bool {
        return self.shadowBanIds.contains(id)
    }
}

public final class AyuGramSettings: @unchecked Sendable {
    public static let shared = AyuGramSettings()

    private static let storageKey = "one.ayugram.ios.settings.v1"

    private let lock = NSLock()
    private var snapshot: AyuGramSettingsSnapshot
    private var showingFilteredDialogs = Set<Int64>()
    private let promise: ValuePromise<AyuGramSettingsSnapshot>
    private let showingFilteredPromise = ValuePromise<Set<Int64>>(Set(), ignoreRepeated: true)

    private init() {
        let initial: AyuGramSettingsSnapshot
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(AyuGramSettingsSnapshot.self, from: data) {
            initial = decoded
        } else {
            initial = .defaultValue
        }
        self.snapshot = initial
        self.promise = ValuePromise(initial, ignoreRepeated: true)
    }

    public var current: AyuGramSettingsSnapshot {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.snapshot
    }

    public var signal: Signal<AyuGramSettingsSnapshot, NoError> {
        return self.promise.get()
    }

    public var showingFilteredDialogsSignal: Signal<Set<Int64>, NoError> {
        return self.showingFilteredPromise.get()
    }

    public func isShowingFilteredMessages(dialogId: Int64) -> Bool {
        self.lock.lock()
        defer { self.lock.unlock() }
        return self.showingFilteredDialogs.contains(dialogId)
    }

    public func toggleShowingFilteredMessages(dialogId: Int64) {
        self.lock.lock()
        if self.showingFilteredDialogs.contains(dialogId) {
            self.showingFilteredDialogs.remove(dialogId)
        } else {
            self.showingFilteredDialogs.insert(dialogId)
        }
        let updated = self.showingFilteredDialogs
        self.lock.unlock()
        self.showingFilteredPromise.set(updated)
    }

    public func update(_ transform: (inout AyuGramSettingsSnapshot) -> Void) {
        self.lock.lock()
        var updated = self.snapshot
        transform(&updated)
        let changed = updated != self.snapshot
        self.snapshot = updated
        if changed, let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
        self.lock.unlock()

        if changed {
            self.promise.set(updated)
        }
    }

    public func ghost(accountId: Int64?) -> AyuGramGhostModeSettings {
        return self.current.ghost(accountId: accountId)
    }

    public func reset() {
        self.update { snapshot in
            snapshot = .defaultValue
        }
    }
}

public func ayuGramFormattedPeerId(_ peerId: EnginePeer.Id, display: AyuGramPeerIdDisplay) -> String? {
    let bareId = peerId.id._internalGetInt64Value()
    switch display {
    case .hidden:
        return nil
    case .telegramApi:
        return "\(bareId)"
    case .botApi:
        switch peerId.namespace {
        case Namespaces.Peer.CloudChannel:
            return "-100\(bareId)"
        case Namespaces.Peer.CloudGroup:
            return "-\(bareId)"
        default:
            return "\(bareId)"
        }
    }
}
