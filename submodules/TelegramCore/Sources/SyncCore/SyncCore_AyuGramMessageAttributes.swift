import Foundation
import Postbox

public final class AyuDeletedMessageAttribute: MessageAttribute {
    public let deletedTimestamp: Int32

    public init(deletedTimestamp: Int32) {
        self.deletedTimestamp = deletedTimestamp
    }

    required public init(decoder: PostboxDecoder) {
        self.deletedTimestamp = decoder.decodeInt32ForKey("t", orElse: 0)
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.deletedTimestamp, forKey: "t")
    }
}

public struct AyuEditHistoryRevision: PostboxCoding, Equatable {
    public let date: Int32
    public let text: String

    public init(date: Int32, text: String) {
        self.date = date
        self.text = text
    }

    public init(decoder: PostboxDecoder) {
        self.date = decoder.decodeInt32ForKey("d", orElse: 0)
        self.text = decoder.decodeStringForKey("x", orElse: "")
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.date, forKey: "d")
        encoder.encodeString(self.text, forKey: "x")
    }
}

public final class AyuEditHistoryMessageAttribute: MessageAttribute {
    public let revisions: [AyuEditHistoryRevision]

    public init(revisions: [AyuEditHistoryRevision]) {
        self.revisions = revisions
    }

    required public init(decoder: PostboxDecoder) {
        self.revisions = decoder.decodeObjectArrayForKey("r")
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeObjectArray(self.revisions, forKey: "r")
    }
}

public final class AyuBurntMessageAttribute: MessageAttribute {
    public let expiredTimestamp: Int32

    public init(expiredTimestamp: Int32) {
        self.expiredTimestamp = expiredTimestamp
    }

    required public init(decoder: PostboxDecoder) {
        self.expiredTimestamp = decoder.decodeInt32ForKey("t", orElse: 0)
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.expiredTimestamp, forKey: "t")
    }
}

public extension Message {
    var isAyuDeleted: Bool {
        for attribute in self.attributes {
            if attribute is AyuDeletedMessageAttribute {
                return true
            }
        }
        return false
    }

    var ayuDeletedTimestamp: Int32? {
        for attribute in self.attributes {
            if let attribute = attribute as? AyuDeletedMessageAttribute {
                return attribute.deletedTimestamp
            }
        }
        return nil
    }

    var ayuEditHistory: [AyuEditHistoryRevision] {
        for attribute in self.attributes {
            if let attribute = attribute as? AyuEditHistoryMessageAttribute {
                return attribute.revisions
            }
        }
        return []
    }

    var isAyuBurnt: Bool {
        for attribute in self.attributes {
            if attribute is AyuBurntMessageAttribute {
                return true
            }
        }
        return false
    }
}
