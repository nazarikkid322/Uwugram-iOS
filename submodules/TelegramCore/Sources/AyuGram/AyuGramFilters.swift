import Foundation
import Postbox

public final class AyuGramFilterEngine: @unchecked Sendable {
    public static let shared = AyuGramFilterEngine()

    private struct CacheKey: Hashable {
        let text: String
        let caseInsensitive: Bool
    }

    private let lock = NSLock()
    private var regexCache: [CacheKey: NSRegularExpression] = [:]

    private init() {}

    private func compiledRegex(for filter: AyuGramRegexFilter) -> NSRegularExpression? {
        guard !filter.text.isEmpty else {
            return nil
        }
        let key = CacheKey(text: filter.text, caseInsensitive: filter.caseInsensitive)
        self.lock.lock()
        if let existing = self.regexCache[key] {
            self.lock.unlock()
            return existing
        }
        self.lock.unlock()

        var options: NSRegularExpression.Options = [.anchorsMatchLines]
        if filter.caseInsensitive {
            options.insert(.caseInsensitive)
        }
        guard let regex = try? NSRegularExpression(pattern: filter.text, options: options) else {
            return nil
        }
        self.lock.lock()
        self.regexCache[key] = regex
        self.lock.unlock()
        return regex
    }

    public func extractFilterableText(from message: Message) -> String {
        var parts: [String] = []
        if !message.text.isEmpty {
            parts.append(message.text)
        }
        for attribute in message.attributes {
            if let entities = attribute as? TextEntitiesMessageAttribute {
                for entity in entities.entities {
                    switch entity.type {
                    case let .TextUrl(url):
                        if !url.isEmpty {
                            parts.append(url)
                        }
                    default:
                        break
                    }
                }
            } else if let markup = attribute as? ReplyMarkupMessageAttribute {
                for row in markup.rows {
                    for button in row.buttons {
                        if !button.title.isEmpty {
                            parts.append(button.title)
                        }
                        if case let .url(url) = button.action, !url.isEmpty {
                            parts.append(url)
                        }
                    }
                }
            }
        }
        return parts.joined(separator: "\n")
    }

    public func isShadowBanned(message: Message, dialogId: Int64, settings: AyuGramSettingsSnapshot) -> Bool {
        if let authorId = message.author?.id.toInt64(), authorId != dialogId, settings.isShadowBanned(authorId) {
            return true
        }
        if let forwardAuthorId = message.forwardInfo?.author?.id.toInt64(), settings.isShadowBanned(forwardAuthorId) {
            return true
        }
        if let forwardSourceId = message.forwardInfo?.source?.id.toInt64(), settings.isShadowBanned(forwardSourceId) {
            return true
        }
        return false
    }

    public func shouldHideMessage(
        _ message: Message,
        accountPeerId: PeerId,
        dialogId: Int64,
        isBroadcastChannel: Bool,
        settings: AyuGramSettingsSnapshot = AyuGramSettings.shared.current,
        showingFilteredDialogs: Set<Int64>? = nil
    ) -> Bool {
        guard settings.filtersEnabled else {
            return false
        }
        if let showingFilteredDialogs = showingFilteredDialogs {
            if showingFilteredDialogs.contains(dialogId) {
                return false
            }
        } else if AyuGramSettings.shared.isShowingFilteredMessages(dialogId: dialogId) {
            return false
        }

        if !message.effectivelyIncoming(accountPeerId) {
            return false
        }

        if self.isShadowBanned(message: message, dialogId: dialogId, settings: settings) {
            return true
        }

        guard isBroadcastChannel || settings.filtersEnabledInChats else {
            return false
        }

        let excludedIds = Set(settings.excludedGlobalFilters[dialogId] ?? [])
        let dialogFilters = settings.filters.filter { filter in
            guard filter.enabled, !filter.text.isEmpty else {
                return false
            }
            if let targetDialogId = filter.dialogId {
                return targetDialogId == dialogId
            }
            return !excludedIds.contains(filter.id)
        }

        if dialogFilters.isEmpty {
            return false
        }

        let searchableText = self.extractFilterableText(from: message)
        let nsRange = NSRange(searchableText.startIndex..<searchableText.endIndex, in: searchableText)

        for filter in dialogFilters {
            guard let regex = self.compiledRegex(for: filter) else {
                continue
            }
            let matched = regex.firstMatch(in: searchableText, options: [], range: nsRange) != nil
            if (!filter.reversed && matched) || (filter.reversed && !matched) {
                return true
            }
        }

        return false
    }
}
