import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext
import UndoUI

private final class AyuGramSettingsControllerArguments {
    let accountPeerId: Int64
    let update: (@escaping (inout AyuGramSettingsSnapshot) -> Void) -> Void
    let openFilters: () -> Void
    let cyclePeerIdDisplay: () -> Void
    let resetSettings: () -> Void

    init(
        accountPeerId: Int64,
        update: @escaping (@escaping (inout AyuGramSettingsSnapshot) -> Void) -> Void,
        openFilters: @escaping () -> Void,
        cyclePeerIdDisplay: @escaping () -> Void,
        resetSettings: @escaping () -> Void
    ) {
        self.accountPeerId = accountPeerId
        self.update = update
        self.openFilters = openFilters
        self.cyclePeerIdDisplay = cyclePeerIdDisplay
        self.resetSettings = resetSettings
    }
}

private enum AyuGramSettingsSection: Int32 {
    case ghostMode
    case antiRecall
    case privacyAndFeatures
    case filtersAndProfile
    case reset
}

private enum AyuGramSettingsEntry: ItemListNodeEntry {
    case ghostHeader
    case ghostMaster(Bool)
    case ghostHideReads(Bool)
    case ghostHideStories(Bool)
    case ghostHideOnline(Bool)
    case ghostHideTyping(Bool)
    case ghostGlobal(Bool)
    case ghostFooter

    case antiRecallHeader
    case saveDeleted(Bool)
    case saveEditHistory(Bool)
    case saveSelfDestructing(Bool)
    case saveForBots(Bool)
    case semiTransparentDeleted(Bool)
    case deletedMark(String)
    case editedMark(String)
    case antiRecallFooter

    case featuresHeader
    case forwardFromRestricted(Bool)
    case localPremium(Bool)
    case disableAds(Bool)
    case featuresFooter

    case filtersAndProfileHeader
    case filtersItem(Int)
    case peerIdDisplay(AyuGramPeerIdDisplay)

    case resetItem

    var section: ItemListSectionId {
        switch self {
        case .ghostHeader, .ghostMaster, .ghostHideReads, .ghostHideStories, .ghostHideOnline, .ghostHideTyping, .ghostGlobal, .ghostFooter:
            return AyuGramSettingsSection.ghostMode.rawValue
        case .antiRecallHeader, .saveDeleted, .saveEditHistory, .saveSelfDestructing, .saveForBots, .semiTransparentDeleted, .deletedMark, .editedMark, .antiRecallFooter:
            return AyuGramSettingsSection.antiRecall.rawValue
        case .featuresHeader, .forwardFromRestricted, .localPremium, .disableAds, .featuresFooter:
            return AyuGramSettingsSection.privacyAndFeatures.rawValue
        case .filtersAndProfileHeader, .filtersItem, .peerIdDisplay:
            return AyuGramSettingsSection.filtersAndProfile.rawValue
        case .resetItem:
            return AyuGramSettingsSection.reset.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .ghostHeader: return 0
        case .ghostMaster: return 1
        case .ghostHideReads: return 2
        case .ghostHideStories: return 3
        case .ghostHideOnline: return 4
        case .ghostHideTyping: return 5
        case .ghostGlobal: return 6
        case .ghostFooter: return 7

        case .antiRecallHeader: return 100
        case .saveDeleted: return 101
        case .saveEditHistory: return 102
        case .saveSelfDestructing: return 103
        case .saveForBots: return 104
        case .semiTransparentDeleted: return 105
        case .deletedMark: return 106
        case .editedMark: return 107
        case .antiRecallFooter: return 108

        case .featuresHeader: return 200
        case .forwardFromRestricted: return 201
        case .localPremium: return 202
        case .disableAds: return 203
        case .featuresFooter: return 204

        case .filtersAndProfileHeader: return 300
        case .filtersItem: return 301
        case .peerIdDisplay: return 302

        case .resetItem: return 400
        }
    }

    static func <(lhs: AyuGramSettingsEntry, rhs: AyuGramSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! AyuGramSettingsControllerArguments
        switch self {
        case .ghostHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "GHOST MODE", sectionId: self.section)
        case let .ghostMaster(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Enable Ghost Mode", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.updateGhost(accountId: arguments.accountPeerId) { ghost in
                        ghost.setGhostModeEnabled(enabled)
                    }
                }
            })
        case let .ghostHideReads(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Don't Send Read Receipts", value: value, sectionId: self.section, style: .blocks, updated: { hide in
                arguments.update { snapshot in
                    snapshot.updateGhost(accountId: arguments.accountPeerId) { ghost in
                        ghost.sendReadMessages = !hide
                    }
                }
            })
        case let .ghostHideStories(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Don't Send Story Views", value: value, sectionId: self.section, style: .blocks, updated: { hide in
                arguments.update { snapshot in
                    snapshot.updateGhost(accountId: arguments.accountPeerId) { ghost in
                        ghost.sendReadStories = !hide
                    }
                }
            })
        case let .ghostHideOnline(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Hide Online Status", value: value, sectionId: self.section, style: .blocks, updated: { hide in
                arguments.update { snapshot in
                    snapshot.updateGhost(accountId: arguments.accountPeerId) { ghost in
                        ghost.sendOnlinePackets = !hide
                    }
                }
            })
        case let .ghostHideTyping(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Hide Typing & Upload Status", value: value, sectionId: self.section, style: .blocks, updated: { hide in
                arguments.update { snapshot in
                    snapshot.updateGhost(accountId: arguments.accountPeerId) { ghost in
                        ghost.sendUploadProgress = !hide
                    }
                }
            })
        case let .ghostGlobal(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Use Global Ghost Mode", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.useGlobalGhostMode = enabled
                }
            })
        case .ghostFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("Prevents sending read receipts, story views, online presence, and typing/upload actions to Telegram servers."), sectionId: self.section)

        case .antiRecallHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ANTI-RECALL & HISTORY", sectionId: self.section)
        case let .saveDeleted(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Save Deleted Messages", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.saveDeletedMessages = enabled
                }
            })
        case let .saveEditHistory(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Save Edit History", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.saveMessagesHistory = enabled
                }
            })
        case let .saveSelfDestructing(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Keep Self-Destructing Media", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.saveSelfDestructingMedia = enabled
                }
            })
        case let .saveForBots(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Save Deleted Bot Messages", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.saveForBots = enabled
                }
            })
        case let .semiTransparentDeleted(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Semi-Transparent Deleted", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.semiTransparentDeletedMessages = enabled
                }
            })
        case let .deletedMark(text):
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: NSAttributedString(string: "Deleted Mark", font: Font.regular(17.0), textColor: presentationData.theme.list.itemPrimaryTextColor), text: text, placeholder: "🧹", type: .regular(capitalization: false, autocorrection: false), sectionId: self.section, textUpdated: { value in
                arguments.update { snapshot in
                    snapshot.deletedMark = value
                }
            }, action: {})
        case let .editedMark(text):
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: NSAttributedString(string: "Edited Mark", font: Font.regular(17.0), textColor: presentationData.theme.list.itemPrimaryTextColor), text: text, placeholder: "edited", type: .regular(capitalization: false, autocorrection: false), sectionId: self.section, textUpdated: { value in
                arguments.update { snapshot in
                    snapshot.editedMark = value
                }
            }, action: {})
        case .antiRecallFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("Keeps deleted messages, pre-edit versions (accessible from context menu), and self-destructing/view-once media after expiry (marked with 🔥)."), sectionId: self.section)

        case .featuresHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "FEATURES & BYPASS", sectionId: self.section)
        case let .forwardFromRestricted(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Forward from Restricted Chats", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.allowForwardFromRestricted = enabled
                }
            })
        case let .localPremium(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Local Telegram Premium", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.localPremium = enabled
                }
            })
        case let .disableAds(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Disable Sponsored Ads", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.update { snapshot in
                    snapshot.disableAds = enabled
                }
            })
        case .featuresFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain("AyuForward lets you copy, save, and forward messages/media from copy-protected channels and chats."), sectionId: self.section)

        case .filtersAndProfileHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "FILTERS & PROFILE", sectionId: self.section)
        case let .filtersItem(count):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: "Message Filters", label: "\(count)", sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                arguments.openFilters()
            })
        case let .peerIdDisplay(display):
            let label: String
            switch display {
            case .hidden: label = "Hidden"
            case .telegramApi: label = "Telegram API"
            case .botApi: label = "Bot API"
            }
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: "Show Peer ID in Profile", label: label, sectionId: self.section, style: .blocks, disclosureStyle: .arrow, action: {
                arguments.cyclePeerIdDisplay()
            })

        case .resetItem:
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: "Reset AyuGram Settings", kind: .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.resetSettings()
            })
        }
    }
}

private func ayuGramSettingsEntries(snapshot: AyuGramSettingsSnapshot, accountId: Int64) -> [AyuGramSettingsEntry] {
    let ghost = snapshot.ghost(accountId: accountId)
    var entries: [AyuGramSettingsEntry] = []

    entries.append(.ghostHeader)
    entries.append(.ghostMaster(ghost.isGhostModeActive))
    entries.append(.ghostHideReads(!ghost.sendReadMessages))
    entries.append(.ghostHideStories(!ghost.sendReadStories))
    entries.append(.ghostHideOnline(!ghost.sendOnlinePackets))
    entries.append(.ghostHideTyping(!ghost.sendUploadProgress))
    entries.append(.ghostGlobal(snapshot.useGlobalGhostMode))
    entries.append(.ghostFooter)

    entries.append(.antiRecallHeader)
    entries.append(.saveDeleted(snapshot.saveDeletedMessages))
    entries.append(.saveEditHistory(snapshot.saveMessagesHistory))
    entries.append(.saveSelfDestructing(snapshot.saveSelfDestructingMedia))
    entries.append(.saveForBots(snapshot.saveForBots))
    entries.append(.semiTransparentDeleted(snapshot.semiTransparentDeletedMessages))
    entries.append(.deletedMark(snapshot.deletedMark))
    entries.append(.editedMark(snapshot.editedMark))
    entries.append(.antiRecallFooter)

    entries.append(.featuresHeader)
    entries.append(.forwardFromRestricted(snapshot.allowForwardFromRestricted))
    entries.append(.localPremium(snapshot.localPremium))
    entries.append(.disableAds(snapshot.disableAds))
    entries.append(.featuresFooter)

    entries.append(.filtersAndProfileHeader)
    entries.append(.filtersItem(snapshot.filters.count))
    entries.append(.peerIdDisplay(snapshot.peerIdDisplay))

    entries.append(.resetItem)

    return entries
}

public func ayuGramSettingsController(context: AccountContext) -> ViewController {
    let accountPeerId = context.account.peerId.toInt64()
    var pushControllerImpl: ((ViewController) -> Void)?
    var presentToastImpl: ((String) -> Void)?

    let arguments = AyuGramSettingsControllerArguments(
        accountPeerId: accountPeerId,
        update: { transform in
            AyuGramSettings.shared.update(transform)
        },
        openFilters: {
            pushControllerImpl?(ayuGramFiltersController(context: context))
        },
        cyclePeerIdDisplay: {
            AyuGramSettings.shared.update { snapshot in
                switch snapshot.peerIdDisplay {
                case .botApi:
                    snapshot.peerIdDisplay = .telegramApi
                case .telegramApi:
                    snapshot.peerIdDisplay = .hidden
                case .hidden:
                    snapshot.peerIdDisplay = .botApi
                }
            }
        },
        resetSettings: {
            AyuGramSettings.shared.reset()
            presentToastImpl?("AyuGram settings reset to defaults")
        }
    )

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        AyuGramSettings.shared.signal
    )
    |> map { presentationData, snapshot -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text("AyuGram Settings"),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: ayuGramSettingsEntries(snapshot: snapshot, accountId: accountPeerId),
            style: .blocks,
            animateChanges: true
        )
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] next in
        controller?.push(next)
    }
    presentToastImpl = { [weak controller] text in
        guard let controller else {
            return
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        controller.present(UndoOverlayController(presentationData: presentationData, content: .succeed(text: text, timeout: 3.0, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), in: .current)
    }
    return controller
}

private struct AyuGramFilterDraftState: Equatable {
    var pattern: String = ""
    var caseInsensitive: Bool = true
    var reversed: Bool = false
}

private final class AyuGramFiltersControllerArguments {
    let updateSettings: (@escaping (inout AyuGramSettingsSnapshot) -> Void) -> Void
    let updateDraft: (@escaping (inout AyuGramFilterDraftState) -> Void) -> Void
    let addFilter: () -> Void
    let openFilterActions: (AyuGramRegexFilter) -> Void
    let clearShadowBans: () -> Void

    init(
        updateSettings: @escaping (@escaping (inout AyuGramSettingsSnapshot) -> Void) -> Void,
        updateDraft: @escaping (@escaping (inout AyuGramFilterDraftState) -> Void) -> Void,
        addFilter: @escaping () -> Void,
        openFilterActions: @escaping (AyuGramRegexFilter) -> Void,
        clearShadowBans: @escaping () -> Void
    ) {
        self.updateSettings = updateSettings
        self.updateDraft = updateDraft
        self.addFilter = addFilter
        self.openFilterActions = openFilterActions
        self.clearShadowBans = clearShadowBans
    }
}

private enum AyuGramFiltersSection: Int32 {
    case general
    case newFilter
    case existingFilters
    case shadowBan
}

private enum AyuGramFiltersEntry: ItemListNodeEntry {
    case generalHeader
    case filtersEnabled(Bool)
    case filtersInChats(Bool)

    case newFilterHeader
    case newFilterInput(String)
    case newFilterCaseInsensitive(Bool)
    case newFilterReversed(Bool)
    case addFilterButton

    case existingFiltersHeader
    case filterRow(Int, AyuGramRegexFilter)
    case noFiltersInfo

    case shadowBanHeader
    case clearShadowBan(Int)

    var section: ItemListSectionId {
        switch self {
        case .generalHeader, .filtersEnabled, .filtersInChats:
            return AyuGramFiltersSection.general.rawValue
        case .newFilterHeader, .newFilterInput, .newFilterCaseInsensitive, .newFilterReversed, .addFilterButton:
            return AyuGramFiltersSection.newFilter.rawValue
        case .existingFiltersHeader, .filterRow, .noFiltersInfo:
            return AyuGramFiltersSection.existingFilters.rawValue
        case .shadowBanHeader, .clearShadowBan:
            return AyuGramFiltersSection.shadowBan.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .generalHeader: return 0
        case .filtersEnabled: return 1
        case .filtersInChats: return 2

        case .newFilterHeader: return 10
        case .newFilterInput: return 11
        case .newFilterCaseInsensitive: return 12
        case .newFilterReversed: return 13
        case .addFilterButton: return 14

        case .existingFiltersHeader: return 100
        case .noFiltersInfo: return 101
        case let .filterRow(index, _): return 1000 + Int32(index)

        case .shadowBanHeader: return 20000
        case .clearShadowBan: return 20001
        }
    }

    static func <(lhs: AyuGramFiltersEntry, rhs: AyuGramFiltersEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! AyuGramFiltersControllerArguments
        switch self {
        case .generalHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "FILTER SETTINGS", sectionId: self.section)
        case let .filtersEnabled(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Enable Message Filters", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.updateSettings { $0.filtersEnabled = enabled }
            })
        case let .filtersInChats(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Filter Groups & Private Chats", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.updateSettings { $0.filtersEnabledInChats = enabled }
            })

        case .newFilterHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ADD REGEX FILTER", sectionId: self.section)
        case let .newFilterInput(text):
            return ItemListSingleLineInputItem(presentationData: presentationData, systemStyle: .glass, title: NSAttributedString(), text: text, placeholder: "Regex pattern (e.g. promo|casino)", type: .regular(capitalization: false, autocorrection: false), sectionId: self.section, textUpdated: { value in
                arguments.updateDraft { $0.pattern = value }
            }, action: {
                arguments.addFilter()
            })
        case let .newFilterCaseInsensitive(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Case Insensitive", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.updateDraft { $0.caseInsensitive = enabled }
            })
        case let .newFilterReversed(value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: "Invert Match (Keep Only Matches)", value: value, sectionId: self.section, style: .blocks, updated: { enabled in
                arguments.updateDraft { $0.reversed = enabled }
            })
        case .addFilterButton:
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: "Add Filter", kind: .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.addFilter()
            })

        case .existingFiltersHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "ACTIVE FILTERS (TAP TO EDIT/DELETE)", sectionId: self.section)
        case .noFiltersInfo:
            return ItemListTextItem(presentationData: presentationData, text: .plain("No regex filters configured yet."), sectionId: self.section)
        case let .filterRow(_, filter):
            var flags: [String] = []
            flags.append(filter.enabled ? "On" : "Off")
            if filter.caseInsensitive {
                flags.append("i")
            }
            if filter.reversed {
                flags.append("rev")
            }
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: filter.text, label: flags.joined(separator: " · "), sectionId: self.section, style: .blocks, disclosureStyle: .none, action: {
                arguments.openFilterActions(filter)
            })

        case .shadowBanHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: "SHADOWBAN", sectionId: self.section)
        case let .clearShadowBan(count):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: "Clear Shadowbanned Users (\(count))", kind: count > 0 ? .destructive : .disabled, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.clearShadowBans()
            })
        }
    }
}

private func ayuGramFiltersEntries(snapshot: AyuGramSettingsSnapshot, draft: AyuGramFilterDraftState) -> [AyuGramFiltersEntry] {
    var entries: [AyuGramFiltersEntry] = []

    entries.append(.generalHeader)
    entries.append(.filtersEnabled(snapshot.filtersEnabled))
    entries.append(.filtersInChats(snapshot.filtersEnabledInChats))

    entries.append(.newFilterHeader)
    entries.append(.newFilterInput(draft.pattern))
    entries.append(.newFilterCaseInsensitive(draft.caseInsensitive))
    entries.append(.newFilterReversed(draft.reversed))
    entries.append(.addFilterButton)

    entries.append(.existingFiltersHeader)
    if snapshot.filters.isEmpty {
        entries.append(.noFiltersInfo)
    } else {
        for (index, filter) in snapshot.filters.enumerated() {
            entries.append(.filterRow(index, filter))
        }
    }

    entries.append(.shadowBanHeader)
    entries.append(.clearShadowBan(snapshot.shadowBanIds.count))

    return entries
}

public func ayuGramFiltersController(context: AccountContext) -> ViewController {
    let draftState = Atomic<AyuGramFilterDraftState>(value: AyuGramFilterDraftState())
    let draftPromise = ValuePromise<AyuGramFilterDraftState>(AyuGramFilterDraftState(), ignoreRepeated: true)
    var presentToastImpl: ((String) -> Void)?
    var presentAlertImpl: ((ViewController) -> Void)?

    let arguments = AyuGramFiltersControllerArguments(
        updateSettings: { transform in
            AyuGramSettings.shared.update(transform)
        },
        updateDraft: { transform in
            let updated = draftState.modify { state in
                var copy = state
                transform(&copy)
                return copy
            }
            draftPromise.set(updated)
        },
        addFilter: {
            let current = draftState.with { $0 }
            let trimmed = current.pattern.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                presentToastImpl?("Enter a regex pattern first")
                return
            }
            guard (try? NSRegularExpression(pattern: trimmed, options: [])) != nil else {
                presentToastImpl?("Invalid regex syntax")
                return
            }
            let filter = AyuGramRegexFilter(
                text: trimmed,
                enabled: true,
                reversed: current.reversed,
                caseInsensitive: current.caseInsensitive,
                dialogId: nil
            )
            AyuGramSettings.shared.update { snapshot in
                snapshot.filters.append(filter)
            }
            let cleared = draftState.modify { state in
                var copy = state
                copy.pattern = ""
                return copy
            }
            draftPromise.set(cleared)
            presentToastImpl?("Filter added")
        },
        openFilterActions: { filter in
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let alert = textAlertController(
                context: context,
                title: filter.text,
                text: "Case insensitive: \(filter.caseInsensitive ? "Yes" : "No") · Reversed: \(filter.reversed ? "Yes" : "No")",
                actions: [
                    TextAlertAction(type: .genericAction, title: filter.enabled ? "Disable Filter" : "Enable Filter", action: {
                        AyuGramSettings.shared.update { snapshot in
                            if let index = snapshot.filters.firstIndex(where: { $0.id == filter.id }) {
                                snapshot.filters[index].enabled.toggle()
                            }
                        }
                    }),
                    TextAlertAction(type: .destructiveAction, title: "Delete Filter", action: {
                        AyuGramSettings.shared.update { snapshot in
                            snapshot.filters.removeAll(where: { $0.id == filter.id })
                        }
                        presentToastImpl?("Filter removed")
                    }),
                    TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_Cancel, action: {})
                ],
                actionLayout: .vertical
            )
            presentAlertImpl?(alert)
        },
        clearShadowBans: {
            AyuGramSettings.shared.update { snapshot in
                snapshot.shadowBanIds.removeAll()
            }
            presentToastImpl?("Shadowban list cleared")
        }
    )

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        AyuGramSettings.shared.signal,
        draftPromise.get()
    )
    |> map { presentationData, snapshot, draft -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text("Message Filters"),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back)
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: ayuGramFiltersEntries(snapshot: snapshot, draft: draft),
            style: .blocks,
            animateChanges: true
        )
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    presentToastImpl = { [weak controller] text in
        guard let controller else {
            return
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        controller.present(UndoOverlayController(presentationData: presentationData, content: .succeed(text: text, timeout: 2.5, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), in: .current)
    }
    presentAlertImpl = { [weak controller] alert in
        controller?.present(alert, in: .window(.root))
    }
    return controller
}
