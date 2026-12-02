import Foundation
import Postbox
import SwiftSignalKit

public extension TelegramEngine.Messages {
    func prepareAyuForwardEnqueueMessages(
        messages: [EngineRawMessage],
        hideNames: Bool,
        hideCaptions: Bool,
        forceAyuForward: Bool
    ) -> Signal<[EnqueueMessage], NoError> {
        let ayuEnabled = AyuGramSettings.shared.current.allowForwardFromRestricted
        var groupingKeyMap: [Int64: Int64] = [:]

        func mappedGroupingKey(for key: Int64?) -> Int64? {
            guard let key = key else {
                return nil
            }
            if let existing = groupingKeyMap[key] {
                return existing
            }
            let generated = Int64.random(in: Int64.min ... Int64.max)
            groupingKeyMap[key] = generated
            return generated
        }

        let perMessageSignals: [Signal<EnqueueMessage?, NoError>] = messages.map { message -> Signal<EnqueueMessage?, NoError> in
            let needsAyuForward = ayuEnabled && (
                forceAyuForward ||
                message.isServerCopyProtected() ||
                message.isAyuDeleted ||
                message.isAyuBurnt ||
                message.containsSecretMedia ||
                message.id.peerId.namespace == Namespaces.Peer.SecretChat
            )

            if !needsAyuForward {
                let forwardAttributes: [MessageAttribute] = [
                    ForwardOptionsMessageAttribute(hideNames: hideNames, hideCaptions: hideCaptions)
                ]
                return .single(.forward(source: message.id, threadId: nil, grouping: .auto, attributes: forwardAttributes, correlationId: nil))
            }

            let groupKey = mappedGroupingKey(for: message.groupingKey)
            let mediaBox = self.account.postbox.mediaBox

            var textAttributes: [MessageAttribute] = []
            let hasMedia = message.media.contains(where: { $0 is TelegramMediaImage || $0 is TelegramMediaFile })
            let effectiveText = (hasMedia && hideCaptions) ? "" : message.text
            if !effectiveText.isEmpty, let entities = message.textEntitiesAttribute {
                textAttributes.append(entities)
            }

            if let image = message.media.first(where: { $0 is TelegramMediaImage }) as? TelegramMediaImage,
               let largest = largestImageRepresentation(image.representations) {
                let fetchSignal = fetchedMediaResource(
                    mediaBox: mediaBox,
                    userLocation: .other,
                    userContentType: .image,
                    reference: .media(media: .message(message: MessageReference(message), media: image), resource: largest.resource)
                )
                let fetchDisposable = fetchSignal.start()
                return mediaBox.resourceData(largest.resource, option: .complete(waitUntilFetchStatus: true))
                |> filter { $0.complete }
                |> take(1)
                |> afterDisposed {
                    fetchDisposable.dispose()
                }
                |> map { _ -> EnqueueMessage? in
                    let randomId = Int64.random(in: Int64.min ... Int64.max)
                    let localResource = LocalFileMediaResource(fileId: randomId)
                    mediaBox.copyResourceData(from: largest.resource.id, to: localResource.id, synchronous: true)
                    let localRepresentation = TelegramMediaImageRepresentation(
                        dimensions: largest.dimensions,
                        resource: localResource,
                        progressiveSizes: [],
                        immediateThumbnailData: nil,
                        hasVideo: false,
                        isPersonal: false
                    )
                    let localImage = TelegramMediaImage(
                        imageId: MediaId(namespace: Namespaces.Media.LocalImage, id: randomId),
                        representations: [localRepresentation],
                        immediateThumbnailData: image.immediateThumbnailData,
                        reference: nil,
                        partialReference: nil,
                        flags: []
                    )
                    return .message(
                        text: effectiveText,
                        attributes: textAttributes,
                        inlineStickers: [:],
                        mediaReference: .standalone(media: localImage),
                        threadId: nil,
                        replyToMessageId: nil,
                        replyToStoryId: nil,
                        localGroupingKey: groupKey,
                        correlationId: nil,
                        bubbleUpEmojiOrStickersets: []
                    )
                }
            }

            if let file = message.media.first(where: { $0 is TelegramMediaFile }) as? TelegramMediaFile {
                let fetchSignal = fetchedMediaResource(
                    mediaBox: mediaBox,
                    userLocation: .other,
                    userContentType: .other,
                    reference: .media(media: .message(message: MessageReference(message), media: file), resource: file.resource)
                )
                let fetchDisposable = fetchSignal.start()
                return mediaBox.resourceData(file.resource, option: .complete(waitUntilFetchStatus: true))
                |> filter { $0.complete }
                |> take(1)
                |> afterDisposed {
                    fetchDisposable.dispose()
                }
                |> map { data -> EnqueueMessage? in
                    let randomId = Int64.random(in: Int64.min ... Int64.max)
                    let localResource = LocalFileMediaResource(fileId: randomId, size: data.size)
                    mediaBox.copyResourceData(from: file.resource.id, to: localResource.id, synchronous: true)
                    let localFile = TelegramMediaFile(
                        fileId: MediaId(namespace: Namespaces.Media.LocalFile, id: randomId),
                        partialReference: nil,
                        resource: localResource,
                        previewRepresentations: [],
                        videoThumbnails: [],
                        immediateThumbnailData: nil,
                        mimeType: file.mimeType,
                        size: data.size,
                        attributes: file.attributes,
                        alternativeRepresentations: []
                    )
                    return .message(
                        text: effectiveText,
                        attributes: textAttributes,
                        inlineStickers: [:],
                        mediaReference: .standalone(media: localFile),
                        threadId: nil,
                        replyToMessageId: nil,
                        replyToStoryId: nil,
                        localGroupingKey: groupKey,
                        correlationId: nil,
                        bubbleUpEmojiOrStickersets: []
                    )
                }
            }

            if let otherMedia = message.media.first(where: { !($0 is TelegramMediaAction) && !($0 is TelegramMediaExpiredContent) && !($0 is TelegramMediaWebpage) }) {
                return .single(.message(
                    text: effectiveText,
                    attributes: textAttributes,
                    inlineStickers: [:],
                    mediaReference: .standalone(media: otherMedia),
                    threadId: nil,
                    replyToMessageId: nil,
                    replyToStoryId: nil,
                    localGroupingKey: groupKey,
                    correlationId: nil,
                    bubbleUpEmojiOrStickersets: []
                ))
            }

            if !effectiveText.isEmpty {
                return .single(.message(
                    text: effectiveText,
                    attributes: textAttributes,
                    inlineStickers: [:],
                    mediaReference: nil,
                    threadId: nil,
                    replyToMessageId: nil,
                    replyToStoryId: nil,
                    localGroupingKey: nil,
                    correlationId: nil,
                    bubbleUpEmojiOrStickersets: []
                ))
            }

            return .single(nil)
        }

        return combineLatest(perMessageSignals)
        |> map { items in
            return items.compactMap { $0 }
        }
    }
}
