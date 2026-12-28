import Foundation
import Combine

/// 用户在 Settings 里选的语言。`.system` 表示跟随系统;`.english` / `.chinese` / `.japanese`
/// 是显式覆盖。持久化在 UserDefaults(key 见 SettingsKey.appLanguage)。
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english
    case chinese
    case japanese

    var id: String { rawValue }

    static func from(_ raw: String) -> AppLanguage {
        AppLanguage(rawValue: raw) ?? .system
    }
}

/// 全局语言状态。SwiftUI 视图通过 `@ObservedObject private var loc =
/// LocalizationManager.shared` 订阅 —— 用户切换语言时 published `current` 变
/// → view 重渲染 → `L.t(...)` 取到新语言文案。
///
/// AppKit 部分(MenuBarController 的 NSMenu、AppDelegate 的 main menu)按需
/// rebuild,每次 build 时直接读 `L.t(...)` 即可。
final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published var current: AppLanguage

    private init() {
        let raw = UserDefaults.standard.string(forKey: "Noticky.appLanguage") ?? ""
        self.current = AppLanguage.from(raw)
    }

    /// `.system` 时按系统当前 locale 推断 —— 我们支持英文/中文/日文,
    /// ja 开头视为日文,zh 开头视为中文,其它都退回英文。
    var effective: AppLanguage {
        if current != .system { return current }
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        let lowerCode = code.lowercased()
        if lowerCode.hasPrefix("ja") { return .japanese }
        if lowerCode.hasPrefix("zh") { return .chinese }
        return .english
    }

    func setLanguage(_ lang: AppLanguage) {
        guard lang != current else { return }
        current = lang
        UserDefaults.standard.set(lang.rawValue, forKey: "Noticky.appLanguage")
    }
}

/// 所有用户可见字符串的 key。raw value 用作 fallback —— 字典里查不到时直接
/// 显示 key 名,容易在 UI 上发现遗漏。
enum LocKey: String {
    // 通用
    case appName, ok, cancel, save, delete, untitled, emptyNote, restore
    case langFollowSystem, langEnglish, langChinese, langJapanese

    // MenuBar
    case menuNewNote, menuShowAllStickies, menuHideAllStickies
    case menuManageAllNotes, menuSettings, menuFloatOnTop, menuLayout, menuQuit
    case menuHidePerch, menuFind, menuFindNext, menuFindPrevious
    case menuMoveAllToDisplay
    case menuDisplay
    case menuUpdateAvailable

    // Layout modes & anchor positions
    case layoutFree, layoutStack, layoutTile
    case layoutPositionSection, layoutPosTopLeft, layoutPosTopRight
    case layoutPosBottomLeft, layoutPosBottomRight, layoutPosCustom

    // NoteSort
    case sortDateEdited, sortDateCreated, sortTitle

    // Settings tabs
    case tabGeneral, tabMenuBar, tabCapture, tabShortcuts, tabNotes, tabICloud, tabUpdates, tabMCP

    // Settings Agent (MCP server)
    case mcpEnable, mcpEnableDesc
    case mcpStatusRunning, mcpStatusStopped
    case mcpPort
    case mcpBindAll, mcpBindAllDesc
    case mcpAllowWrite, mcpAllowWriteDesc, mcpReadOnlyHint
    case mcpToken, mcpTokenDesc, mcpCopyToken, mcpRegenerateToken
    case mcpClientConfigSection, mcpCliSnippetLabel, mcpJsonSnippetLabel, mcpCopyCli, mcpCopyJson

    // Settings Updates (Sparkle)
    case updatesAutoCheck, updatesIncludePrereleases, updatesFooter
    case updatesCurrentVersion, updatesLastChecked, updatesNeverChecked
    case updatesCheckNow
    case updatesInterval, updatesIntervalHourly, updatesIntervalDaily, updatesIntervalWeekly

    // Settings General
    case generalLaunchAtLogin, generalSortBy
    case generalFadeWhenInactive, generalFadeWhenInactiveDesc
    case generalDoubleClickCollapse, generalDoubleClickCollapseDesc
    case generalLanguage
    case generalMenuBarCount
    case menuBarCountNone, menuBarCountTotal, menuBarCountActive
    case generalMenuGrouping
    case menuGroupingNone, menuGroupingSections, menuGroupingSubmenu
    case generalTrashRetention, generalTrashRetentionDesc
    case generalNewGroupsInMenu, generalNewGroupsInMenuDesc
    case generalStatusLeftClick, generalStatusRightClick
    case statusClickShowMenu, statusClickOpenManager
    case generalManagerDockIcon, generalManagerDockIconDesc
    // General → 数据(危险区:清空全部内容)
    case generalDataSection, managerClearAll
    case managerClearAllConfirmTitle, managerClearAllConfirmMsg, managerClearAllConfirmButton
    case managerClearAllSyncWarning
    case managerClearAllDone
    // General → 数据(仅 DEBUG:演示数据填充)
    case generalFillDemo, generalFillDemoDesc, generalFillDemoDone

    // Settings Shortcuts
    case shortcutsCustomizable, shortcutsSystem
    case shortcutQuickCapture, shortcutManageNotes, shortcutOpenSettings
    case shortcutNewNote, shortcutCloseWindow, shortcutDeleteNote
    case shortcutQuit, shortcutsRoadmap
    case shortcutHide, shortcutFind, shortcutFindNextPrevious
    // 笔记内查找栏(见 NoteFindBar)
    case findPlaceholder, findNoResults, findClose
    case shortcutResizeCycle, shortcutToggleFloatOnTop

    // Settings Permissions
    case permissionAccessibilityTitle, permissionAccessibilityDesc
    case permissionGranted, permissionNotGranted, permissionOpenSettings, permissionOpen, permissionFooter

    // Settings Capture
    case captureMethod, captureFooterAxWhitelist, captureFooterClipboardOnly, captureFooterDisabled
    case captureModeAxWhitelist, captureModeClipboardOnly, captureModeDisabled
    case captureWhitelistTitle, captureWhitelistHint

    // Settings Notes
    case notesDefaultColor, notesDefaultColorRandom, notesFontSize, notesDefaultSize
    case noteSizeSmall, noteSizeMedium, noteSizeLarge

    // Settings iCloud Sync
    case iCloudEnable, iCloudEnableDesc
    case iCloudRestartRequired, iCloudRestartHint, iCloudRestartNow
    case iCloudAccountStatusLabel
    case iCloudAccountUnknown, iCloudAccountAvailable, iCloudAccountNone
    case iCloudAccountRestricted, iCloudAccountTempUnavail
    case iCloudOpenAccountSettings
    case iCloudLastSyncLabel, iCloudLastSyncNever
    case iCloudActivityLabel
    case iCloudActivityIdle, iCloudActivityRunning, iCloudActivitySucceeded, iCloudActivityFailed
    case iCloudEventSetup, iCloudEventImport, iCloudEventExport
    case iCloudRefresh
    case iCloudContainerLabel
    case iCloudFooter
    case iCloudDisabledHint
    // Debug-only schema 推送
    case iCloudInitSchema, iCloudInitSchemaHint
    case iCloudInitSchemaSuccess, iCloudInitSchemaFailed
    // Debug-only schema deployment 跟踪(iCloud 页)+ migration tester(通用页)
    case iCloudSchemaSection
    case iCloudSchemaCurrent, iCloudSchemaDeployed, iCloudSchemaDeployedNever
    case iCloudSchemaNeedsRedeploy
    case schemaMigrationTest, schemaMigrationTestHint
    case schemaMigrationTestRunning
    case schemaMigrationTestPass, schemaMigrationTestFail

    // Quick Capture
    case quickPlaceholder, quickSave, quickNewLine, quickCancel

    // Floating note popover
    case floatCollapse, floatExpand, floatDelete

    // Reminder
    case reminderSetTitle, reminderSet, reminderClear
    case reminderActiveLabel, reminderPastLabel
    case reminderPermissionDeniedTitle, reminderPermissionDeniedBody
    case reminderInvalidTimeTitle, reminderInvalidTimeBody

    // 从旧版 Noticky 一次性导入本地数据后的提示
    case legacyImportDoneTitle, legacyImportDoneBody, legacyImportKeep, legacyImportDelete
    // iCloud 同步下线后的一次性告知(ICloudSunsetNotice)
    case iCloudSunsetTitle, iCloudSunsetBody
    // Settings → Sync(同步文件夹,docs/icloud-drive-sync.md)
    case tabSync
    case syncEnable, syncEnableDesc
    case syncFolder, syncFolderChange, syncFolderReset, syncShowInFinder, syncFolderFooter
    case syncChooseFolder
    case syncStatus, syncStatusOff, syncStatusStarting, syncStatusIdle, syncStatusSyncing, syncStatusFailed
    case syncLastSync, syncNever, syncNow
    case syncDevices, syncThisMac, syncLastSeen
    case syncConflicts
    case syncErrorFolderMissing, syncErrorNewerFormat, syncErrorNoPermission
    case syncRetry, syncOpenPrivacySettings
    case syncDebugOverride
    case syncFirstTitle, syncFirstOnlyMac, syncFirstReceived, syncFirstMerged, syncFirstConflicts
    case syncRemoveDevice, syncRemoveDeviceTitle, syncRemoveDeviceMessage, syncRemoveDeviceConfirm
    case syncConflictCompare, syncConflictTitle, syncConflictExplain, syncConflictOther, syncConflictCurrent
    case syncConflictOriginalGone, syncConflictUseOther, syncConflictKeepCurrent, syncConflictKeepAsNote, syncConflictFooter
    // 每条便签的同步状态(浮窗铃铛左边、管理窗口工具栏,见 NoteSyncStatusViews)
    case noteSyncStarting, noteSyncPending, noteSyncPendingDetail, noteSyncUploading, noteSyncUploadingDetail
    case noteSyncSynced, noteSyncSyncedICloud, noteSyncSyncedFolder, noteSyncFailed, noteSyncLastSynced

    // Manager toolbar / sidebar
    case managerSearch, managerNewGroup, managerNewNote
    case managerOpenAsSticky, managerMoveToGroup, managerMoveNotesToGroup
    case managerUngrouped, managerRename, managerRenameAlertTitle, managerGroupNamePlaceholder
    case managerRenameMessage, managerNewGroupAlertTitle, managerNewGroupMessage, managerCreate
    case managerDeleteGroup
    case managerHideGroupFromMenu, managerShowGroupInMenu
    case managerDeleteNote, managerDeleteCount
    case managerSelectNote, managerSelectNoteDesc
    case managerMultiSelected, managerMultiSelectedDesc
    case managerExport, managerExportCount
    case managerOpenCount, managerPinMenu, managerPinAll, managerUnpinAll, managerColorMenu

    // 色板名(批量改色用)
    case colorYellow, colorPink, colorBlue, colorGreen, colorPurple, colorGray, colorRainbow
    // 浮窗 ⋯ 菜单里颜色选择器的标题
    case noteColor

    // 编辑器右键「格式」菜单(见 NoteFormatMenu)
    case editorFormat, editorBold, editorItalic, editorHighlight
    case editorHeading, editorLists, editorBullet, editorNumbered
    case editorCopyImage

    // File menu IO(md/txt 文件 → 新便签)
    case fileImport
    case fileImportDone

    // 整库导出 / 导入(Manager toolbar 数据菜单)
    case managerDataMenu, managerExportAllSQLite, managerExportAllMarkdown, managerImportSQLite
    case exportAllSQLiteDone, exportAllSQLiteFailed
    case exportAllMarkdownDone
    case importSQLiteDone, importSQLiteFailed

    // Accessibility prompt (NSAlert)
    case promptAxTitle, promptAxBody, promptAxOpen, promptAxNotNow

    // Trash
    case trashTitle, trashEmpty, trashEmptyDesc, trashEmptyButton
    case trashEmptyAlert, trashEmptyAlertMsg
    case trashDeleteAlert, trashDeleteAlertMsg, trashCannotUndo
    case trashDeletePermanentlyHelp, trashedRelative

    // Archive
    case archiveTitle, archiveEmpty, archiveEmptyDesc, archivedRelative
    case archiveMoveToTrash
    case managerArchive, managerArchiveCount, managerUnarchive
    case floatArchive

    // All Tasks(跨笔记的未完成任务聚合)
    case tasksTitle, tasksEmpty, tasksEmptyDesc

    // 便签的图片面板
    case noteImagesButton, noteImagesTitle, noteImagesEmpty
    case noteImagesInNote, noteImagesInsert, noteImagesInsertHelp
    case noteImagesUsedElsewhere, noteImagesDeleteHelp, noteImagesCleanUp, noteImagesCleanUpHelp
    case noteImagesDeleteOneTitle, noteImagesDeleteManyTitle, noteImagesDeleteMessage
}

/// 字符串查找器。`L.t(.foo)` 取无参数版本;`L.t(.foo, args)` 取 `String(format:)` 版本。
enum L {
    static func t(_ key: LocKey) -> String {
        let lang = LocalizationManager.shared.effective
        return strings[lang]?[key] ?? key.rawValue
    }

    static func t(_ key: LocKey, _ args: CVarArg...) -> String {
        let template = t(key)
        return String(format: template, arguments: args)
    }

    private static let strings: [AppLanguage: [LocKey: String]] = [
        .english: en,
        .chinese: zh,
        .japanese: ja
    ]

    private static let en: [LocKey: String] = [
        .appName: "Perch", .ok: "OK", .cancel: "Cancel", .save: "Save",
        .delete: "Delete", .untitled: "Untitled", .emptyNote: "Empty Note",
        .restore: "Restore",
        .langFollowSystem: "Follow System", .langEnglish: "English", .langChinese: "简体中文", .langJapanese: "日本語",

        .menuNewNote: "New Note", .menuShowAllStickies: "Show All Stickies",
        .menuHideAllStickies: "Hide All Stickies", .menuManageAllNotes: "Manage All Notes",
        .menuSettings: "Settings…", .menuFloatOnTop: "Float on Top",
        .menuLayout: "Layout", .menuQuit: "Quit Perch",
        .menuMoveAllToDisplay: "Move All Stickies to Display",
        .menuDisplay: "Display",
        .menuUpdateAvailable: "Update to %@ available…",

        .layoutFree: "Free Layout", .layoutStack: "Stack", .layoutTile: "Tile",
        .layoutPositionSection: "Position",
        .layoutPosTopLeft: "Top Left", .layoutPosTopRight: "Top Right",
        .layoutPosBottomLeft: "Bottom Left", .layoutPosBottomRight: "Bottom Right",
        .layoutPosCustom: "Custom",

        .sortDateEdited: "Date Edited", .sortDateCreated: "Date Created", .sortTitle: "Title",

        .tabGeneral: "General", .tabMenuBar: "Menu Bar", .tabCapture: "Capture", .tabShortcuts: "Shortcuts",
        .tabNotes: "Notes", .tabICloud: "iCloud Sync", .tabUpdates: "Updates", .tabMCP: "Agent",

        .mcpEnable: "Enable MCP server",
        .mcpEnableDesc: "Lets a local AI agent (e.g. Claude Code) read and edit your notes over a JSON-RPC HTTP endpoint on this Mac. Starts and stops immediately — no restart needed.",
        .mcpStatusRunning: "Running on port %d",
        .mcpStatusStopped: "Stopped",
        .mcpPort: "Port",
        .mcpBindAll: "Allow connections from other devices",
        .mcpBindAllDesc: "Off (default): only this Mac can connect (127.0.0.1). On: listens on all network interfaces — anyone on your network with the token below could read or edit your notes.",
        .mcpAllowWrite: "Allow agents to write",
        .mcpAllowWriteDesc: "Off (default): agents can only read notes. On: agents can also create, edit, pin, archive, and delete (to Trash) notes.",
        .mcpReadOnlyHint: "Write tools are currently disabled — connected agents can only read your notes.",
        .mcpToken: "Access token",
        .mcpTokenDesc: "Required as a Bearer token on every request. Stored in the Keychain. Regenerating immediately invalidates the old token.",
        .mcpCopyToken: "Copy Token",
        .mcpRegenerateToken: "Regenerate…",
        .mcpClientConfigSection: "Client configuration",
        .mcpCliSnippetLabel: "Claude Code CLI",
        .mcpJsonSnippetLabel: "Generic JSON (mcpServers)",
        .mcpCopyCli: "Copy CLI Command",
        .mcpCopyJson: "Copy JSON",

        .updatesAutoCheck: "Automatically check for updates",
        .updatesIncludePrereleases: "Include pre-release builds (beta channel)",
        .updatesFooter: "Updates are signed with EdDSA, downloaded over HTTPS, and installed by Sparkle's helper. When a background check finds an update, it appears in the menu bar instead of interrupting you — click it to install. Pre-release builds come from the `beta` channel of the appcast.",
        .updatesCurrentVersion: "Current version",
        .updatesLastChecked: "Last checked",
        .updatesNeverChecked: "Never",
        .updatesCheckNow: "Check Now…",
        .updatesInterval: "Check frequency",
        .updatesIntervalHourly: "Every hour",
        .updatesIntervalDaily: "Every day",
        .updatesIntervalWeekly: "Every week",

        .generalLaunchAtLogin: "Launch at login",
        .generalSortBy: "Sort by:",
        .generalFadeWhenInactive: "Fade when inactive",
        .generalFadeWhenInactiveDesc: "Floating notes fade to translucent when not focused, highlighting the active window.",
        .generalDoubleClickCollapse: "Double-click title to collapse",
        .generalDoubleClickCollapseDesc: "Double-click a sticky note's title strip to shrink the window to just the title bar; double-click again to expand. State is remembered per note.",
        .generalLanguage: "Language",
        .generalMenuBarCount: "Menu bar count",
        .menuBarCountNone: "Don't show",
        .menuBarCountTotal: "All notes",
        .menuBarCountActive: "Shown stickies",
        .generalMenuGrouping: "Note grouping in menu",
        .menuGroupingNone: "Flat list",
        .menuGroupingSections: "Sections",
        .menuGroupingSubmenu: "Submenus",
        .generalNewGroupsInMenu: "Show new groups in menu bar",
        .generalNewGroupsInMenuDesc: "When off, groups created in Manage All Notes start hidden from the menu bar note list. Change per group via right-click.",
        .generalStatusLeftClick: "Menu bar icon left-click",
        .generalStatusRightClick: "Menu bar icon right-click",
        .statusClickShowMenu: "Show menu",
        .statusClickOpenManager: "Open Manage All Notes",
        .generalManagerDockIcon: "Show Dock icon for Manage All Notes",
        .generalManagerDockIconDesc: "While the Manage All Notes window is open, Perch appears in the Dock and the app switcher (⌘Tab).",
        .generalTrashRetention: "Keep deleted notes for %d days",
        .generalTrashRetentionDesc: "Notes in Trash are permanently removed after this many days. Range 7-365.",
        .generalDataSection: "Data",
        .managerClearAll: "Clear All Content…",
        .managerClearAllConfirmTitle: "Clear all content?",
        .managerClearAllSyncWarning: "⚠️ Sync is on: everything will also be deleted on your other Macs.",
        .managerClearAllConfirmMsg: "This permanently deletes all %d note(s) and %d group(s), including Archive and Trash. This cannot be undone.\n\nConsider exporting a backup first (Data → Export All Notes (SQLite)…).",
        .managerClearAllConfirmButton: "Clear Everything",
        .managerClearAllDone: "Cleared: deleted %d note(s) and %d group(s).",
        .generalFillDemo: "Fill Demo Data",
        .generalFillDemoDesc: "Debug builds only. Inserts a batch of sample notes and groups (English) spanning active, pinned, archived, and trashed states. Press repeatedly to accumulate.",
        .generalFillDemoDone: "Added %d demo note(s) and %d group(s).",

        .shortcutsCustomizable: "Customizable",
        .shortcutsSystem: "System",
        .shortcutQuickCapture: "Quick Capture",
        .shortcutManageNotes: "Manage All Notes",
        .shortcutOpenSettings: "Open Settings",
        .shortcutNewNote: "New Note (Manager / Capture)",
        .shortcutCloseWindow: "Close Window",
        .shortcutDeleteNote: "Delete Floating Note",
        .shortcutQuit: "Quit",
        .shortcutHide: "Hide Perch (stickies stay)",
        .menuHidePerch: "Hide Perch",
        .menuFind: "Find…", .menuFindNext: "Find Next", .menuFindPrevious: "Find Previous",
        .shortcutFind: "Find in Note",
        .shortcutFindNextPrevious: "Find Next / Previous",
        .findPlaceholder: "Find in note", .findNoResults: "No results", .findClose: "Close",
        .shortcutsRoadmap: "Customizing shortcuts is on the roadmap.",
        .shortcutResizeCycle: "Cycle Note Size (S → M → L)",
        .shortcutToggleFloatOnTop: "Toggle Float on Top",

        .permissionAccessibilityTitle: "Accessibility",
        .permissionAccessibilityDesc: "Required so ⌘⇧N can read the selected text from the frontmost app and prefill it into a new sticky.",
        .permissionGranted: "Granted",
        .permissionNotGranted: "Not granted",
        .permissionOpenSettings: "Open Settings",
        .permissionOpen: "Open",
        .permissionFooter: "Permissions are managed in System Settings → Privacy & Security. Open jumps you straight to the relevant pane.",

        .captureMethod: "Capture mode:",
        .captureModeAxWhitelist: "Accessibility + Clipboard whitelist",
        .captureModeClipboardOnly: "Clipboard only",
        .captureModeDisabled: "Disabled",
        .captureFooterAxWhitelist: "By default, capture selected text via Accessibility. Apps in the whitelist use ⌘C / clipboard instead, then restore the previous clipboard contents. Useful for apps like WeChat that don't expose AX selection.",
        .captureFooterClipboardOnly: "Always synthesize ⌘C and read the pasteboard, then restore the previous clipboard contents. macOS 10.14+ also gates synthesized keystrokes behind Accessibility, so the permission is required either way.",
        .captureFooterDisabled: "⌘⇧N opens an empty capture window without trying to read selected text.",
        .captureWhitelistTitle: "Clipboard whitelist (one bundle ID per line)",
        .captureWhitelistHint: "Examples: com.tencent.xinWeChat, com.microsoft.VSCode",

        .notesDefaultColor: "Default color",
        .notesDefaultColorRandom: "Random (a new color each note)",
        .notesFontSize: "Editor font size",
        .notesDefaultSize: "Default window size",
        .noteSizeSmall: "Small (240×240)",
        .noteSizeMedium: "Medium (280×280)",
        .noteSizeLarge: "Large (360×360)",
        .iCloudEnable: "Sync notes via iCloud",
        .iCloudEnableDesc: "Keep notes, groups, and trash in sync across all your Macs signed into the same iCloud account. Toggling this requires restarting Perch to take effect.",
        .iCloudRestartRequired: "Restart required",
        .iCloudRestartHint: "Quit and reopen Perch for the iCloud setting to take effect.",
        .iCloudRestartNow: "Restart Perch now",
        .iCloudAccountStatusLabel: "iCloud account",
        .iCloudAccountUnknown: "Checking…",
        .iCloudAccountAvailable: "Signed in",
        .iCloudAccountNone: "Not signed in",
        .iCloudAccountRestricted: "Restricted",
        .iCloudAccountTempUnavail: "Temporarily unavailable",
        .iCloudOpenAccountSettings: "Open iCloud Settings",
        .iCloudLastSyncLabel: "Last synced",
        .iCloudLastSyncNever: "Never",
        .iCloudActivityLabel: "Activity",
        .iCloudActivityIdle: "Idle",
        .iCloudActivityRunning: "Running…",
        .iCloudActivitySucceeded: "Succeeded",
        .iCloudActivityFailed: "Failed",
        .iCloudEventSetup: "Setup",
        .iCloudEventImport: "Import",
        .iCloudEventExport: "Export",
        .iCloudRefresh: "Refresh status",
        .iCloudContainerLabel: "Container",
        .iCloudFooter: "Sync uses Apple's CloudKit. Notes are encrypted in transit and at rest in your private CloudKit database. Sync runs automatically while Perch is open.",
        .iCloudDisabledHint: "Enable iCloud sync above to view sync status.",
        .iCloudInitSchema: "Initialize Cloud schema (Development)",
        .iCloudInitSchemaHint: "First-time only: pushes the local Core Data schema to your CloudKit Development environment so syncing can begin. Run once after creating the container in Apple Developer portal.",
        .iCloudInitSchemaSuccess: "Schema initialized. Sync should start within a few seconds.",
        .iCloudInitSchemaFailed: "Failed to initialize schema: %@",
        .iCloudSchemaSection: "Schema (Debug)",
        .iCloudSchemaCurrent: "Local schema version",
        .iCloudSchemaDeployed: "Last pushed to CloudKit Dev",
        .iCloudSchemaDeployedNever: "(never on this machine)",
        .iCloudSchemaNeedsRedeploy: "Local schema differs from last push — re-run \"Initialize Cloud schema\" before release, then deploy Dev → Production in CloudKit Console.",
        .schemaMigrationTest: "Run migration self-test",
        .schemaMigrationTestHint: "Builds a synthetic previous-version store and migrates it forward with the current model. Run before bumping SchemaVersion.current to verify lightweight migration still works.",
        .schemaMigrationTestRunning: "Running migration test…",
        .schemaMigrationTestPass: "✓ %@",
        .schemaMigrationTestFail: "✗ %@",

        .quickPlaceholder: "Quick note…",
        .quickSave: "Save", .quickNewLine: "New line", .quickCancel: "Cancel",

        .floatCollapse: "Collapse", .floatExpand: "Expand", .floatDelete: "Delete note",

        .reminderSetTitle: "Remind me at",
        .reminderSet: "Set Reminder",
        .reminderClear: "Clear",
        .reminderActiveLabel: "Reminder set for %@",
        .reminderPastLabel: "Reminder passed (%@)",
        .reminderPermissionDeniedTitle: "Notifications are disabled",
        .reminderPermissionDeniedBody: "To deliver reminders, allow notifications for Perch in System Settings → Notifications.",
        .reminderInvalidTimeTitle: "Pick a future time",
        .reminderInvalidTimeBody: "The reminder time has to be later than now.",

        .legacyImportDoneTitle: "Imported from Noticky",
        .legacyImportDoneBody: "Imported %d note(s) and %d group(s) from your previous Noticky data.\n\nDelete the old Noticky data now? Keeping it won't affect Perch.",
        .legacyImportKeep: "Keep Old Data",
        .legacyImportDelete: "Delete Old Data",
        .iCloudSunsetTitle: "iCloud sync has been turned off",
        .tabSync: "Sync",
        .syncEnable: "Sync through iCloud Drive",
        .syncEnableDesc: "Keeps notes, groups and images in sync across your Macs through a folder in iCloud Drive. Each Mac writes only its own files and Perch merges them. If the same note is changed on two Macs at once, the other version is kept as a separate note in the “Sync conflicts” group.",
        .syncFolder: "Sync folder",
        .syncFolderChange: "Change…",
        .syncFolderReset: "Use iCloud Drive",
        .syncShowInFinder: "Show in Finder",
        .syncFolderFooter: "A folder kept in sync by another app, such as Dropbox or Syncthing, also works. Every Mac must use the same folder.",
        .syncChooseFolder: "Choose",
        .syncStatus: "Status",
        .syncStatusOff: "Off",
        .syncStatusStarting: "Starting…",
        .syncStatusIdle: "Up to date",
        .syncStatusSyncing: "Syncing…",
        .syncStatusFailed: "Error: %@",
        .syncLastSync: "Last synced",
        .syncNever: "Never",
        .syncNow: "Sync Now",
        .syncDevices: "Macs",
        .syncThisMac: "%@ (this Mac)",
        .syncLastSeen: "Last seen %@",
        .syncConflicts: "Conflicting versions kept since launch",
        .syncErrorFolderMissing: "Folder not found: %@. Make sure iCloud Drive is turned on.",
        .syncErrorNewerFormat: "This sync folder was written by a newer version of Perch. Update Perch on this Mac first.",
        .syncErrorNoPermission: "Perch isn’t allowed to access iCloud Drive. Allow it in System Settings → Privacy & Security, then click Retry.",
        .syncRetry: "Retry",
        .syncOpenPrivacySettings: "Open Privacy & Security",
        .syncDebugOverride: "Debug: syncing into PERCH_SYNC_DIR",
        .syncFirstTitle: "Sync is on",
        .syncFirstMerged: "Notes on this Mac have been merged with your other Macs.",
        .syncRemoveDevice: "Remove…",
        .syncRemoveDeviceTitle: "Remove “%@”?",
        .syncRemoveDeviceMessage: "Only do this for a Mac you no longer use. This Mac first takes over everything it synced, then deletes its files from the sync folder, so no notes are lost. If that Mac turns on sync again later, it simply rejoins.",
        .syncRemoveDeviceConfirm: "Remove",
        .syncFirstOnlyMac: "This is the first Mac to turn on sync. Your other Macs will receive these notes once you turn on sync there.",
        .syncFirstReceived: "Received %d note(s) from your other Macs. Notes on this Mac have been sent to them.",
        .syncFirstConflicts: "%d note(s) were different on the two sides. The other version is in the “Sync conflicts” group — open Manage All Notes, select it and click “Compare Versions” to choose which to keep.",
        .syncConflictCompare: "Compare Versions",
        .syncConflictTitle: "Sync Conflict",
        .syncConflictExplain: "This note was changed on two Macs at the same time. On the left is the other version, on the right the note as it is now. Highlighted lines are the ones that differ.",
        .syncConflictOther: "Other version",
        .syncConflictCurrent: "Current note",
        .syncConflictOriginalGone: "The original note no longer exists.",
        .syncConflictUseOther: "Use Other Version",
        .syncConflictKeepCurrent: "Keep Current",
        .syncConflictKeepAsNote: "Keep as a Normal Note",
        .syncConflictFooter: "Either way, this conflict copy is moved to Trash.",
        .noteSyncStarting: "Sync is starting…",
        .noteSyncPending: "Waiting to sync",
        .noteSyncPendingDetail: "Changed just now. It goes to the sync folder in a few seconds.",
        .noteSyncUploading: "Uploading to iCloud Drive",
        .noteSyncUploadingDetail: "Saved to the sync folder. Your other Macs receive it a few seconds after the upload finishes. If it stays here, check that this Mac is online.",
        .noteSyncSynced: "Synced",
        .noteSyncSyncedICloud: "Uploaded to iCloud Drive. Your other Macs receive it automatically.",
        .noteSyncSyncedFolder: "Saved to the sync folder. The app that syncs that folder sends it to your other Macs.",
        .noteSyncFailed: "Sync error",
        .noteSyncLastSynced: "Last synced %@",
        .iCloudSunsetBody: "Perch now keeps notes only on this Mac. Everything that was synced is already here — nothing was lost.\n\nYour Macs no longer sync with each other. To bring notes to another Mac, use Manage All Notes → Data → Export All Notes (SQLite)… here, then Import All Notes (SQLite)… on the other Mac. Notes it already has are skipped.",

        .managerSearch: "Search all notes",
        .managerNewGroup: "New Group",
        .managerNewNote: "New Note",
        .managerOpenAsSticky: "Open as Sticky",
        .managerMoveToGroup: "Move to Group",
        .managerMoveNotesToGroup: "Move %d Notes to Group",
        .managerUngrouped: "Ungrouped",
        .managerRename: "Rename",
        .managerRenameAlertTitle: "Rename Group",
        .managerGroupNamePlaceholder: "Group name",
        .managerRenameMessage: "Enter a new name for the group.",
        .managerNewGroupAlertTitle: "New Group",
        .managerNewGroupMessage: "Enter a name for the new group.",
        .managerCreate: "Create",
        .managerDeleteGroup: "Delete Group",
        .managerHideGroupFromMenu: "Hide from Menu Bar",
        .managerShowGroupInMenu: "Show in Menu Bar",
        .managerDeleteNote: "Delete",
        .managerDeleteCount: "Delete %d Notes",
        .managerSelectNote: "Select a note",
        .managerSelectNoteDesc: "Pick a note from the sidebar, or ⌘N to create one.",
        .managerMultiSelected: "%d notes selected",
        .managerMultiSelectedDesc: "Right-click in the sidebar to delete or move them.",
        .managerExport: "Export…",
        .managerExportCount: "Export %d notes…",
        .managerOpenCount: "Open %d as Stickies",
        .managerPinMenu: "Pin",
        .managerPinAll: "Pin All",
        .managerUnpinAll: "Unpin All",
        .managerColorMenu: "Color",
        .colorYellow: "Yellow",
        .colorPink: "Pink",
        .colorBlue: "Blue",
        .colorGreen: "Green",
        .colorPurple: "Purple",
        .colorGray: "Gray",
        .colorRainbow: "Rainbow",
        .noteColor: "Color",
        .editorFormat: "Format", .editorBold: "Bold", .editorItalic: "Italic",
        .editorHighlight: "Highlight",
        .editorHeading: "Heading", .editorLists: "Lists",
        .editorBullet: "Bullet", .editorNumbered: "Numbered",
        .editorCopyImage: "Copy Image",
        .fileImport: "Import…",
        .fileImportDone: "Imported %d note(s).",
        .managerDataMenu: "Data",
        .managerExportAllSQLite: "Export All Notes (SQLite)…",
        .managerExportAllMarkdown: "Export All Notes (Markdown)…",
        .managerImportSQLite: "Import All Notes (SQLite)…",
        .exportAllSQLiteDone: "Exported %d note(s) to SQLite.",
        .exportAllSQLiteFailed: "SQLite export failed. Check the log for details.",
        .exportAllMarkdownDone: "Exported %d note(s) as Markdown.",
        .importSQLiteDone: "Imported %d note(s) and %d group(s). Existing entries with matching IDs were skipped.",
        .importSQLiteFailed: "SQLite import failed: could not read that file.",

        .promptAxTitle: "Enable Accessibility to auto-fill selected text",
        .promptAxBody: "Perch needs the Accessibility permission to read the selected text from the frontmost app and prefill it when you press ⌘⇧N.\n\nOpen System Settings → Privacy & Security → Accessibility and enable Perch. Then press ⌘⇧N again.",
        .promptAxOpen: "Open System Settings",
        .promptAxNotNow: "Not Now",

        .trashTitle: "Trash",
        .trashEmpty: "Trash is empty",
        .trashEmptyDesc: "Notes you delete will appear here for 30 days.",
        .trashEmptyButton: "Empty Trash",
        .trashEmptyAlert: "Empty Trash?",
        .trashEmptyAlertMsg: "This permanently deletes all notes in Trash. This can't be undone.",
        .trashDeleteAlert: "Delete this note permanently?",
        .trashDeleteAlertMsg: "This can't be undone.",
        .trashCannotUndo: "This can't be undone.",
        .trashDeletePermanentlyHelp: "Delete permanently",
        .trashedRelative: "Trashed %@",

        .archiveTitle: "Archive",
        .archiveEmpty: "Archive is empty",
        .archiveEmptyDesc: "Archived notes are kept here indefinitely and never auto-deleted. Unarchive to bring one back.",
        .archivedRelative: "Archived %@",
        .archiveMoveToTrash: "Move to Trash",
        .managerArchive: "Archive",
        .managerArchiveCount: "Archive %d Notes",
        .managerUnarchive: "Unarchive",
        .floatArchive: "Archive note",

        .tasksTitle: "All Tasks",
        .tasksEmpty: "No open tasks",
        .tasksEmptyDesc: "Unchecked tasks from all your notes show up here. Add a checklist (- [ ] …) to any note and it appears.",

        .noteImagesButton: "Images in this note",
        .noteImagesTitle: "Images",
        .noteImagesEmpty: "No images in this note yet.",
        .noteImagesInNote: "Already in the note",
        .noteImagesInsert: "Insert",
        .noteImagesInsertHelp: "Add a reference to this image at the end of the note",
        .noteImagesUsedElsewhere: "Used in another note",
        .noteImagesDeleteHelp: "Delete this image — no note uses it",
        .noteImagesCleanUp: "Clean Up Unused",
        .noteImagesCleanUpHelp: "Delete the images in this list that no note uses",
        .noteImagesDeleteOneTitle: "Delete this unused image?",
        .noteImagesDeleteManyTitle: "Delete %d unused images?",
        .noteImagesDeleteMessage: "No note uses them, including notes in Trash and Archive. This can't be undone, and with sync on they are deleted on your other Macs too."
    ]

    private static let ja: [LocKey: String] = [
        .appName: "Perch",
        .ok: "OK",
        .cancel: "キャンセル",
        .save: "保存",
        .delete: "削除",
        .untitled: "タイトルなし",
        .emptyNote: "空のノート",
        .restore: "復元",
        .langFollowSystem: "システムの言語に従う",
        .langEnglish: "English",
        .langChinese: "简体中文",
        .langJapanese: "日本語",
        .menuNewNote: "新しいノート",
        .menuShowAllStickies: "すべてのメモを表示",
        .menuHideAllStickies: "すべてのメモを隠す",
        .menuManageAllNotes: "すべてのノートを管理",
        .menuSettings: "設定…",
        .menuFloatOnTop: "常に最前面に表示",
        .menuLayout: "レイアウト",
        .menuQuit: "Perchを終了",
        .menuHidePerch: "Perchを隠す",
        .menuFind: "検索…",
        .menuFindNext: "次を検索",
        .menuFindPrevious: "前を検索",
        .menuMoveAllToDisplay: "すべてのメモをディスプレイに移動",
        .menuDisplay: "ディスプレイ",
        .menuUpdateAvailable: "新しいバージョン %@ があります。",
        .layoutFree: "フリーレイアウト",
        .layoutStack: "スタック",
        .layoutTile: "タイル",
        .layoutPositionSection: "位置",
        .layoutPosTopLeft: "左上",
        .layoutPosTopRight: "右上",
        .layoutPosBottomLeft: "左下",
        .layoutPosBottomRight: "右下",
        .layoutPosCustom: "カスタム",
        .sortDateEdited: "変更日",
        .sortDateCreated: "作成日",
        .sortTitle: "タイトル",
        .tabGeneral: "一般",
        .tabMenuBar: "メニューバー",
        .tabCapture: "キャプチャ",
        .tabShortcuts: "ショートカット",
        .tabNotes: "ノート",
        .tabICloud: "iCloud同期",
        .tabUpdates: "アップデート",
        .tabMCP: "エージェント",
        .mcpEnable: "MCP サーバーの有効化",
        .mcpEnableDesc: "このMac上のJSON-RPC HTTPエンドポイントを介して、ローカルAIエージェント（Claude Codeなど）がノートを読み書きできるようにします。有効・無効の切り替えは即時に反映され、再起動は不要です。",
        .mcpStatusRunning: "ポート %d で実行中",
        .mcpStatusStopped: "停止",
        .mcpPort: "ポート",
        .mcpBindAll: "他のデバイスからの接続を許可する",
        .mcpBindAllDesc: "オフ(デフォルト): このMacからのみ接続できます(127.0.0.1)。オン: すべてのネットワークインターフェースで接続を受け付けます。ネットワーク上で以下のトークンを知っている人は、誰でもノートの読み取りや編集が可能になります。",
        .mcpAllowWrite: "エージェントによる書き込みを許可する",
        .mcpAllowWriteDesc: "オフ(デフォルト):エージェントは読み込みのみ可能。オン: ノートの作成、編集、ピン留め、アーカイブ、およびゴミ箱への移動も可能になります。",
        .mcpReadOnlyHint: "書き込み機能は現在無効です。接続されたエージェントはノートの読み取りのみ可能です。",
        .mcpToken: "アクセストークン",
        .mcpTokenDesc: "すべてのリクエストでBearerトークンとして指定する必要があります。トークンはキーチェーンに保存されます。再生成すると、以前のトークンは直ちに無効になります。",
        .mcpCopyToken: "トークンをコピー",
        .mcpRegenerateToken: "新しいトークンを生成…",
        .mcpClientConfigSection: "クライアントの設定",
        .mcpCliSnippetLabel: "Claude Code CLI",
        .mcpJsonSnippetLabel: "Generic JSON (mcpServers)",
        .mcpCopyCli: "CLI コマンドのコピー",
        .mcpCopyJson: "JSON のコピー",
        .updatesAutoCheck: "アップデートを自動的に確認",
        .updatesIncludePrereleases: "プレリリース版(beta 版)も確認する",
        .updatesFooter: "アップデートはEdDSAで署名され、HTTPS経由でダウンロードされ、Sparkleのヘルパーによってインストールされます。バックグラウンドでの確認時にアップデートが見つかると、作業を中断することなくメニューバーに通知されます。インストールするには、その通知をクリックしてください。プレリリース版は、アプリキャストの beta チャンネルから配信されます。",
        .updatesCurrentVersion: "現在のバージョン",
        .updatesLastChecked: "最終確認",
        .updatesNeverChecked: "未確認",
        .updatesCheckNow: "今確認…",
        .updatesInterval: "確認頻度",
        .updatesIntervalHourly: "毎時間",
        .updatesIntervalDaily: "毎日",
        .updatesIntervalWeekly: "毎週",
        .generalLaunchAtLogin: "ログイン時に起動",
        .generalSortBy: "ソート:",
        .generalFadeWhenInactive: "非アクティブ時に半透明表示",
        .generalFadeWhenInactiveDesc: "フローティングノートは、フォーカスが外れると半透明になり、アクティブなウィンドウが目立つようになります。",
        .generalDoubleClickCollapse: "タイトルをダブルクリックして折りたたむ",
        .generalDoubleClickCollapseDesc: "付箋のタイトルバーをダブルクリックすると、ウィンドウがタイトルバーだけの状態に折りたたまれます。もう一度ダブルクリックすると展開します。この状態は付箋ごとに保存されます。",
        .generalLanguage: "言語",
        .generalMenuBarCount: "メニューバーに表示するカウント",
        .menuBarCountNone: "表示しない",
        .menuBarCountTotal: "すべてのノート",
        .menuBarCountActive: "表示されているメモ",
        .generalMenuGrouping: "メニューのノートグループ化",
        .menuGroupingNone: "リスト表示",
        .menuGroupingSections: "セクション",
        .menuGroupingSubmenu: "サブメニュー",
        .generalTrashRetention: "削除されたノートを %d 日間保持",
        .generalTrashRetentionDesc: "ゴミ箱内のノートは、この日数が経過すると完全に削除されます。範囲: 7～365日。",
        .generalNewGroupsInMenu: "新しいグループをメニューバーに表示",
        .generalNewGroupsInMenuDesc: "オフにすると、「すべてのノートを管理」で作成したグループはメニューバーのノート一覧に最初は表示されません。グループを右クリックで表示/非表示を個別に変更できます。",
        .generalStatusLeftClick: "メニューバーアイコンの左クリック",
        .generalStatusRightClick: "メニューバーアイコンの右クリック",
        .statusClickShowMenu: "メニューを表示",
        .statusClickOpenManager: "すべてのノートを管理を開く",
        .generalManagerDockIcon: "「すべてのノートを管理」ウィンドウでDockアイコンを表示",
        .generalManagerDockIconDesc: "「すべてのノートを管理」ウィンドウが開いている間、PerchはDockとアプリケーション切り替え(⌘Tab)に表示されます。",
        .generalDataSection: "データ",
        .managerClearAll: "すべての内容をクリア…",
        .managerClearAllConfirmTitle: "すべての内容をクリアしますか?",
        .managerClearAllSyncWarning: "⚠️ 同期が有効です: 他のMacのすべての内容も削除されます。",
        .managerClearAllConfirmMsg: "これによりすべての %d 個のノートと %d 個のグループ(アーカイブとゴミ箱を含む)が完全に削除されます。この操作は取り消せません。\n\nまず「データ」→「すべてのノートをエクスポート(SQLite)…」でバックアップをエクスポートすることをお勧めします。",
        .managerClearAllConfirmButton: "すべてクリア",
        .managerClearAllDone: "クリア完了: %d 個のノートと %d 個のグループを削除しました。",
        .generalFillDemo: "デモデータを作成",
        .generalFillDemoDesc: "Debugビルドのみ。サンプルノートとグループ(英語)を挿入します。アクティブ、ピン留め、アーカイブ、ゴミ箱などの状態を含みます。複数回押すことで蓄積できます。",
        .generalFillDemoDone: "%d 個のデモノートと %d 個のグループを追加しました。",
        .shortcutsCustomizable: "カスタマイズ可能",
        .shortcutsSystem: "システム",
        .shortcutQuickCapture: "クイックキャプチャ",
        .shortcutManageNotes: "すべてのノートを管理",
        .shortcutOpenSettings: "設定を開く",
        .shortcutNewNote: "新しいノート(管理/キャプチャ)",
        .shortcutCloseWindow: "ウィンドウを閉じる",
        .shortcutDeleteNote: "フローティングノートを削除",
        .shortcutQuit: "終了",
        .shortcutsRoadmap: "ショートカットのカスタマイズはロードマップに含まれています。",
        .shortcutHide: "Perchを隠す(メモは表示したまま)",
        .shortcutFind: "ノートで検索",
        .shortcutFindNextPrevious: "次を検索/前を検索",
        .findPlaceholder: "ノートで検索",
        .findNoResults: "検索結果がありません",
        .findClose: "閉じる",
        .shortcutResizeCycle: "ノートサイズをサイクル(小 → 中 → 大)",
        .shortcutToggleFloatOnTop: "常に最前面を切り替え",
        .permissionAccessibilityTitle: "アクセシビリティ",
        .permissionAccessibilityDesc: "⌘⇧Nを押したときに、最前面のアプリから選択されたテキストを読み込んで新しい付箋に入力するために必要です。",
        .permissionGranted: "許可済み",
        .permissionNotGranted: "許可なし",
        .permissionOpenSettings: "設定を開く",
        .permissionOpen: "開く",
        .permissionFooter: "権限は「システム設定」→「プライバシーとセキュリティ」で管理されます。「開く」をクリックすると該当のパネルに移動します。",
        .captureMethod: "キャプチャモード:",
        .captureModeAxWhitelist: "アクセシビリティ + クリップボードホワイトリスト",
        .captureModeClipboardOnly: "クリップボードのみ",
        .captureModeDisabled: "無効",
        .captureFooterAxWhitelist: "デフォルトでは、アクセシビリティを使用して選択されたテキストをキャプチャします。ホワイトリストに含まれるアプリは⌘C/クリップボードを使用し、その後元のクリップボード内容を復元します。WeChatなどのAX選択を公開していないアプリに便利です。",
        .captureFooterClipboardOnly: "常に⌘Cを使用してクリップボードを読み取り、その後元のクリップボード内容を復元します。macOS 10.14以降では、キー合成もTCCを使用するため、同様にアクセシビリティ権限が必要です。",
        .captureFooterDisabled: "⌘⇧Nは空白のキャプチャ入力ボックスを直接開き、選択されたテキストをキャプチャしません。",
        .captureWhitelistTitle: "クリップボードホワイトリスト(1行に1つのバンドルID)",
        .captureWhitelistHint: "一般的な例: com.tencent.xinWeChat、com.microsoft.VSCode",
        .notesDefaultColor: "デフォルトカラー",
        .notesDefaultColorRandom: "ランダム(ノートごとに色を変更)",
        .notesFontSize: "フォントサイズ",
        .notesDefaultSize: "デフォルトウィンドウサイズ",
        .noteSizeSmall: "小 (240×240)",
        .noteSizeMedium: "中 (280×280)",
        .noteSizeLarge: "大 (360×360)",
        .iCloudEnable: "iCloudで同期",
        .iCloudEnableDesc: "同じiCloudアカウントにサインインしているすべてのMacでノート、グループ、ゴミ箱を同期します。この設定を変更した場合、反映するにはPerchを再起動してください。",
        .iCloudRestartRequired: "再起動が必要です",
        .iCloudRestartHint: "Perchを終了して再度開き、iCloud設定を有効にしてください。",
        .iCloudRestartNow: "Perchを今すぐ再起動",
        .iCloudAccountStatusLabel: "iCloudアカウント",
        .iCloudAccountUnknown: "確認中…",
        .iCloudAccountAvailable: "ログイン済み",
        .iCloudAccountNone: "ログインしていません",
        .iCloudAccountRestricted: "制限中",
        .iCloudAccountTempUnavail: "一時的に利用不可",
        .iCloudOpenAccountSettings: "iCloudの設定を開く",
        .iCloudLastSyncLabel: "最後の同期",
        .iCloudLastSyncNever: "なし",
        .iCloudActivityLabel: "状態",
        .iCloudActivityIdle: "アイドル",
        .iCloudActivityRunning: "進行中…",
        .iCloudActivitySucceeded: "成功",
        .iCloudActivityFailed: "失敗",
        .iCloudEventSetup: "初期化",
        .iCloudEventImport: "ダウンロード",
        .iCloudEventExport: "アップロード",
        .iCloudRefresh: "状態を更新",
        .iCloudContainerLabel: "コンテナ",
        .iCloudFooter: "同期はApple CloudKitに基づいています。データは転送中および保存中に暗号化され、プライベートCloudKitデータベースに保存されます。Perchを開いている間は自動的に同期されます。",
        .iCloudDisabledHint: "上記でiCloud同期を有効にすると、同期状態を表示できます。",
        .iCloudInitSchema: "クラウドスキーマを初期化(Development)",
        .iCloudInitSchemaHint: "初回のみ必要: ローカルCore DataスキーマをCloudKit Development環境にプッシュします。その後に同期を開始できます。Apple Developer Portalでコンテナを作成した後、一度実行してください。",
        .iCloudInitSchemaSuccess: "スキーマが初期化されました。数秒以内に同期が開始されます。",
        .iCloudInitSchemaFailed: "スキーマの初期化に失敗しました: %@",
        .iCloudSchemaSection: "スキーマ(開発者向け)",
        .iCloudSchemaCurrent: "ローカルスキーマバージョン",
        .iCloudSchemaDeployed: "最後にCloudKit Devにプッシュされた",
        .iCloudSchemaDeployedNever: "(このMacからプッシュされたことがありません)",
        .iCloudSchemaNeedsRedeploy: "ローカルスキーマが最後のプッシュと異なります。リリース前に「クラウドスキーマを初期化」を再実行し、CloudKit ConsoleでDev → Productionをデプロイしてください。",
        .schemaMigrationTest: "マイグレーション自己テストを実行",
        .schemaMigrationTestHint: "合成された古いバージョンのストアでlightweightマイグレーションを実行して現在のモデルにアップグレードします。SchemaVersion.currentを変更するたびに実行して、アップグレードパスが壊れていないことを確認してください。",
        .schemaMigrationTestRunning: "マイグレーションテスト中…",
        .schemaMigrationTestPass: "✓ %@",
        .schemaMigrationTestFail: "✗ %@",
        .quickPlaceholder: "クイックノート…",
        .quickSave: "保存",
        .quickNewLine: "新しい行",
        .quickCancel: "キャンセル",
        .floatCollapse: "折りたたむ",
        .floatExpand: "展開",
        .floatDelete: "ノートを削除",
        .reminderSetTitle: "リマインダー時間",
        .reminderSet: "リマインダーを設定",
        .reminderClear: "クリア",
        .reminderActiveLabel: "リマインダーが設定されています: %@",
        .reminderPastLabel: "リマインダーが過ぎています(%@)",
        .reminderPermissionDeniedTitle: "通知が無効です",
        .reminderPermissionDeniedBody: "「システム設定」→「通知」でPerchが通知を表示することを許可してください。許可しないとリマインダーを送信できません。",
        .reminderInvalidTimeTitle: "未来の時間を選択してください",
        .reminderInvalidTimeBody: "リマインダー時間は現在時刻より後である必要があります。",
        .legacyImportDoneTitle: "Notickyからインポートしました",
        .legacyImportDoneBody: "旧Notickyから %d 個のノートと %d 個のグループをインポートしました。\n\n旧Notickyのローカルデータを削除しますか? 保持しても Perch に影響はありません。",
        .legacyImportKeep: "古いデータを保持",
        .legacyImportDelete: "古いデータを削除",
        .iCloudSunsetTitle: "iCloud同期は終了しました",
        .iCloudSunsetBody: "PerchはこのMacのみにノートを保存するようになりました。以前同期していた内容はすべてこのMacに保存されており、失われていません。\n\n複数のMac間での同期は行われなくなります。ノートを別のMacに転送するには、このMacで「すべてのノートを管理」→「データ」→「すべてのノートをエクスポート(SQLite)…」を使用し、別のMacで「すべてのノートをインポート(SQLite)…」を使用してください。既存のノートは自動的にスキップされます。",
        .tabSync: "同期",
        .syncEnable: "iCloudドライブ経由で同期",
        .syncEnableDesc: "iCloudドライブ内のフォルダを使用して、複数のMac間でノート、グループ、イメージを同期します。各Macはそれ自体のファイルのみを書き込み、Perchがマージします。同じノートが2つのMacで同時に変更された場合、別のバージョンは「同期競合」グループに別のノートとして保存されます。",
        .syncFolder: "同期フォルダ",
        .syncFolderChange: "変更…",
        .syncFolderReset: "iCloudドライブにリセット",
        .syncShowInFinder: "Finderで表示",
        .syncFolderFooter: "Dropbox、Syncthing等の他の同期ツールで管理されるフォルダを選択することもできます。すべてのMacで同じフォルダを選択する必要があります。",
        .syncChooseFolder: "選択",
        .syncStatus: "状態",
        .syncStatusOff: "無効",
        .syncStatusStarting: "起動中…",
        .syncStatusIdle: "最新です",
        .syncStatusSyncing: "同期中…",
        .syncStatusFailed: "エラー: %@",
        .syncLastSync: "最後の同期",
        .syncNever: "なし",
        .syncNow: "今すぐ同期",
        .syncDevices: "デバイス",
        .syncThisMac: "%@(このMac)",
        .syncLastSeen: "最後にオンライン %@",
        .syncConflicts: "このセッション中に保持されている競合バージョン",
        .syncErrorFolderMissing: "フォルダが見つかりません: %@。iCloudドライブが有効になっていることを確認してください。",
        .syncErrorNewerFormat: "この同期フォルダは新しいバージョンの Perch によって書き込まれています。最初にこのMacのPerchをアップデートしてください。",
        .syncErrorNoPermission: "PerchはiCloudドライブへのアクセス権限がありません。「システム設定」→「プライバシーとセキュリティ」で許可してから、「再試行」をクリックしてください。",
        .syncRetry: "再試行",
        .syncOpenPrivacySettings: "「プライバシーとセキュリティ」を開く",
        .syncDebugOverride: "デバッグ: PERCH_SYNC_DIRに同期中",
        .syncFirstTitle: "同期が有効になります",
        .syncFirstOnlyMac: "これは同期を有効にする最初のMacです。他のMacで同期を有効にすると、それらはここからノートを受け取ります。",
        .syncFirstReceived: "他のMacから %d 個のノートを受け取り、このMacのノートもそれらに送信されました。",
        .syncFirstMerged: "このMacのノートは他のMacと既にマージされています。",
        .syncFirstConflicts: "そのうち %d 個の内容が両側で異なり、別のバージョンは「同期競合」グループに配置されています。「すべてのノートを管理」を開き、それを選択してから「競合バージョンを比較」をクリックして、保持するものを選択します。",
        .syncRemoveDevice: "削除…",
        .syncRemoveDeviceTitle: "\"%@\" を削除しますか?",
        .syncRemoveDeviceMessage: "再度使用しないMacにのみこれを行ってください。このMacは最初にそのMacが同期したすべてのコンテンツを引き継ぎ、その後同期フォルダからそのファイルを削除します。ノートは失われません。後でそのMacが同期を再度開いた場合、再度参加します。",
        .syncRemoveDeviceConfirm: "削除",
        .syncConflictCompare: "競合バージョンを比較",
        .syncConflictTitle: "同期競合",
        .syncConflictExplain: "このノートは2つのMacで同時に変更されました。左側は別のバージョンで、右側はノートの現在のコンテンツです。ハイライトは両側が異なる行です。",
        .syncConflictOther: "別のバージョン",
        .syncConflictCurrent: "ノートの現在のバージョン",
        .syncConflictOriginalGone: "元のノートはもう存在しません。",
        .syncConflictUseOther: "別のバージョンを使用",
        .syncConflictKeepCurrent: "現在のものを保持",
        .syncConflictKeepAsNote: "通常のノートとして保持",
        .syncConflictFooter: "どちらを選択しても、この競合コピーはゴミ箱に移動されます。",
        .noteSyncStarting: "同期が起動中…",
        .noteSyncPending: "同期待機中",
        .noteSyncPendingDetail: "最近変更されました。数秒で同期フォルダに書き込まれます。",
        .noteSyncUploading: "iCloudドライブにアップロード中",
        .noteSyncUploadingDetail: "同期フォルダに書き込まれました。アップロード完了後、他のMacは数秒以内に受け取ります。ここで止まったままの場合、このMacにネットワーク接続があるかを確認してください。",
        .noteSyncSynced: "同期済み",
        .noteSyncSyncedICloud: "iCloudドライブにアップロードされ、他のMacが自動的に受け取ります。",
        .noteSyncSyncedFolder: "同期フォルダに書き込まれ、このフォルダを管理する同期ツールによって他のMacに送信されます。",
        .noteSyncFailed: "同期エラー",
        .noteSyncLastSynced: "最後に同期: %@",
        .managerSearch: "すべてのノートを検索",
        .managerNewGroup: "新しいグループを作成",
        .managerNewNote: "新しいノートを作成",
        .managerOpenAsSticky: "フローティング ウィンドウとして開く",
        .managerMoveToGroup: "グループに移動",
        .managerMoveNotesToGroup: "%d 個のノートをグループに移動",
        .managerUngrouped: "グループ化されていない",
        .managerRename: "名前を変更",
        .managerRenameAlertTitle: "グループの名前を変更",
        .managerGroupNamePlaceholder: "グループ名",
        .managerRenameMessage: "グループの新しい名前を入力してください。",
        .managerNewGroupAlertTitle: "新しいグループを作成",
        .managerNewGroupMessage: "新しいグループの名前を入力してください。",
        .managerCreate: "作成",
        .managerDeleteGroup: "グループを削除",
        .managerHideGroupFromMenu: "メニューバーからこのグループを隠す",
        .managerShowGroupInMenu: "メニューバーにこのグループを表示",
        .managerDeleteNote: "削除",
        .managerDeleteCount: "%d 個のノートを削除",
        .managerSelectNote: "ノートを選択",
        .managerSelectNoteDesc: "サイドバーからノートを選択するか、⌘Nで新しいノートを作成してください。",
        .managerMultiSelected: "%d 個のノートが選択されています",
        .managerMultiSelectedDesc: "サイドバーで右クリックしてそれらを削除または移動します。",
        .managerExport: "エクスポート…",
        .managerExportCount: "%d 個をエクスポート…",
        .managerOpenCount: "%d 個のフローティング ウィンドウとして開く",
        .managerPinMenu: "ピン留め",
        .managerPinAll: "すべてピン留め",
        .managerUnpinAll: "すべてピン留め解除",
        .managerColorMenu: "色",
        .colorYellow: "黄色",
        .colorPink: "ピンク",
        .colorBlue: "青",
        .colorGreen: "緑",
        .colorPurple: "紫",
        .colorGray: "グレー",
        .colorRainbow: "虹色",
        .noteColor: "色",
        .editorFormat: "フォーマット",
        .editorBold: "太字",
        .editorItalic: "斜体",
        .editorHighlight: "ハイライト",
        .editorHeading: "見出し",
        .editorLists: "リスト",
        .editorBullet: "箇条書き",
        .editorNumbered: "番号リスト",
        .editorCopyImage: "画像をコピー",
        .fileImport: "インポート…",
        .fileImportDone: "%d 個のノートをインポートしました。",
        .managerDataMenu: "データ",
        .managerExportAllSQLite: "すべてのノートをエクスポート(SQLite)…",
        .managerExportAllMarkdown: "すべてのノートをエクスポート(Markdown)…",
        .managerImportSQLite: "すべてのノートをインポート(SQLite)…",
        .exportAllSQLiteDone: "%d 個のノートをSQLiteにエクスポートしました。",
        .exportAllSQLiteFailed: "SQLiteエクスポートに失敗しました。詳細はログを参照してください。",
        .exportAllMarkdownDone: "%d 個のノートをMarkdownにエクスポートしました。",
        .importSQLiteDone: "%d 個のノートと %d 個のグループをインポートしました。UUIDが既に存在するアイテムはスキップされます。",
        .importSQLiteFailed: "SQLiteインポートに失敗しました: ファイルを読み取れません。",
        .promptAxTitle: "アクセシビリティを有効にして、選択されたテキストを自動入力",
        .promptAxBody: "Perch には「アクセシビリティ」権限が必要です。⌘⇧N を押したときに、現在のアプリから選択されたテキストを読み込んで自動的に入力できるようにします。\n\n「システム設定」→「プライバシーとセキュリティ」→「アクセシビリティ」を開き、Perch をチェックしてください。許可した後、⌘⇧N をもう一度押して使用してください。",
        .promptAxOpen: "システム設定を開く",
        .promptAxNotNow: "今は不要",
        .trashTitle: "ゴミ箱",
        .trashEmpty: "ゴミ箱は空です",
        .trashEmptyDesc: "削除したノートは30日間ここに保持されます。",
        .trashEmptyButton: "ゴミ箱を空にする",
        .trashEmptyAlert: "ゴミ箱を空にしますか?",
        .trashEmptyAlertMsg: "これによりゴミ箱内のすべてのノートが完全に削除されます。この操作は取り消せません。",
        .trashDeleteAlert: "このノートを完全に削除しますか?",
        .trashDeleteAlertMsg: "この操作は取り消せません。",
        .trashCannotUndo: "この操作は取り消せません。",
        .trashDeletePermanentlyHelp: "完全に削除",
        .trashedRelative: "%@ 削除済み",
        .archiveTitle: "アーカイブ",
        .archiveEmpty: "アーカイブは空です",
        .archiveEmptyDesc: "アーカイブされたノートはここに無期限に保持され、自動削除されません。「アーカイブ解除」で戻します。",
        .archivedRelative: "%@ アーカイブ済み",
        .archiveMoveToTrash: "ゴミ箱に移動",
        .managerArchive: "アーカイブ",
        .managerArchiveCount: "%d 個のノートをアーカイブ",
        .managerUnarchive: "アーカイブ解除",
        .floatArchive: "ノートをアーカイブ",
        .tasksTitle: "すべてのタスク",
        .tasksEmpty: "完了していないタスクはありません",
        .tasksEmptyDesc: "すべてのノートの未チェックのタスクがここに表示されます。任意のノートにチェックリスト(- [ ] …)を追加すると表示されます。",
        .noteImagesButton: "このノートの画像",
        .noteImagesTitle: "画像",
        .noteImagesEmpty: "このノートにはまだ画像がありません。",
        .noteImagesInNote: "すでに本文中",
        .noteImagesInsert: "挿入",
        .noteImagesInsertHelp: "ノートの最後にこの画像への参照を追加",
        .noteImagesUsedElsewhere: "別のノートで使用中",
        .noteImagesDeleteHelp: "この画像を削除(ノートで使用されていません)",
        .noteImagesCleanUp: "未使用をクリア",
        .noteImagesCleanUpHelp: "このリストにある、ノートで使用されていない画像を削除",
        .noteImagesDeleteOneTitle: "この未使用の画像を削除しますか?",
        .noteImagesDeleteManyTitle: "%d 個の未使用の画像を削除しますか?",
        .noteImagesDeleteMessage: "どのノートも使用していません(ゴミ箱、アーカイブを含む)。削除後は取り消せず、同期が有効な場合は他のMacでも削除されます。",
    ]

    private static let zh: [LocKey: String] = [
        .appName: "Perch", .ok: "确定", .cancel: "取消", .save: "保存",
        .delete: "删除", .untitled: "未命名", .emptyNote: "空便签",
        .restore: "还原",
        .langFollowSystem: "跟随系统", .langEnglish: "English", .langChinese: "简体中文", .langJapanese: "日本語",

        .menuNewNote: "新建便签", .menuShowAllStickies: "显示所有便签",
        .menuHideAllStickies: "隐藏所有便签", .menuManageAllNotes: "管理所有便签",
        .menuSettings: "设置…", .menuFloatOnTop: "悬浮置顶",
        .menuLayout: "布局", .menuQuit: "退出 Perch",
        .menuMoveAllToDisplay: "将所有便签移到显示器",
        .menuDisplay: "显示",
        .menuUpdateAvailable: "有新版本 %@ 可更新…",

        .layoutFree: "自由布局", .layoutStack: "堆叠", .layoutTile: "平铺",
        .layoutPositionSection: "位置",
        .layoutPosTopLeft: "左上角", .layoutPosTopRight: "右上角",
        .layoutPosBottomLeft: "左下角", .layoutPosBottomRight: "右下角",
        .layoutPosCustom: "自定义",

        .sortDateEdited: "编辑时间", .sortDateCreated: "创建时间", .sortTitle: "标题",

        .tabGeneral: "通用", .tabMenuBar: "菜单栏", .tabCapture: "抓取", .tabShortcuts: "快捷键",
        .tabNotes: "便签", .tabICloud: "iCloud 同步", .tabUpdates: "更新", .tabMCP: "Agent",

        .mcpEnable: "启用 MCP 服务器",
        .mcpEnableDesc: "让本机的 AI Agent(如 Claude Code)通过 HTTP + JSON-RPC 接口读写便签。开关立即生效,不需要重启。",
        .mcpStatusRunning: "运行中,端口 %d",
        .mcpStatusStopped: "已停止",
        .mcpPort: "端口",
        .mcpBindAll: "允许其他设备连接",
        .mcpBindAllDesc: "关闭(默认):仅本机可连接(127.0.0.1)。开启:监听所有网络接口 —— 局域网内拿到下方 token 的任何人都能读写你的便签。",
        .mcpAllowWrite: "允许 Agent 写入",
        .mcpAllowWriteDesc: "关闭(默认):Agent 只能读取便签。开启:Agent 还能新建、编辑、置顶、归档、删除(进回收站)便签。",
        .mcpReadOnlyHint: "写权限当前已关闭 —— 已连接的 Agent 只能读取便签。",
        .mcpToken: "访问令牌",
        .mcpTokenDesc: "每次请求都需要作为 Bearer token 携带。保存在 Keychain 里。重新生成会立即让旧 token 失效。",
        .mcpCopyToken: "复制 Token",
        .mcpRegenerateToken: "重新生成…",
        .mcpClientConfigSection: "客户端配置",
        .mcpCliSnippetLabel: "Claude Code 命令行",
        .mcpJsonSnippetLabel: "通用 JSON(mcpServers)",
        .mcpCopyCli: "复制命令",
        .mcpCopyJson: "复制 JSON",

        .updatesAutoCheck: "自动检查更新",
        .updatesIncludePrereleases: "包含预发布版本(beta 通道)",
        .updatesFooter: "更新通过 EdDSA 签名校验、HTTPS 下载,由 Sparkle 的辅助进程完成安装。后台检查发现新版本时只在菜单栏显示入口,不打断你 —— 点一下即可安装。预发布版本来自 appcast 的 `beta` 通道。",
        .updatesCurrentVersion: "当前版本",
        .updatesLastChecked: "上次检查",
        .updatesNeverChecked: "从未",
        .updatesCheckNow: "立即检查…",
        .updatesInterval: "检查频率",
        .updatesIntervalHourly: "每小时",
        .updatesIntervalDaily: "每天",
        .updatesIntervalWeekly: "每周",

        .generalLaunchAtLogin: "开机自动启动",
        .generalSortBy: "排序方式:",
        .generalFadeWhenInactive: "失焦时半透明",
        .generalFadeWhenInactiveDesc: "失去焦点的便签切换为毛玻璃半透明,凸显当前活跃窗口。",
        .generalDoubleClickCollapse: "双击标题折叠",
        .generalDoubleClickCollapseDesc: "双击便签顶部标题区,把窗口收成只剩标题条;再双击展开。状态会跟着便签一起记。",
        .generalLanguage: "语言",
        .generalMenuBarCount: "菜单栏数字",
        .menuBarCountNone: "不显示",
        .menuBarCountTotal: "全部数量",
        .menuBarCountActive: "激活显示数量",
        .generalMenuGrouping: "菜单内分组方式",
        .menuGroupingNone: "平铺列表",
        .menuGroupingSections: "分段显示",
        .menuGroupingSubmenu: "子菜单",
        .generalNewGroupsInMenu: "新分组显示在菜单栏",
        .generalNewGroupsInMenuDesc: "关闭后,在「管理所有便签」里新建的分组默认不出现在菜单栏的便签列表中。单个分组可右键单独切换。",
        .generalStatusLeftClick: "菜单栏图标左键",
        .generalStatusRightClick: "菜单栏图标右键",
        .statusClickShowMenu: "显示菜单",
        .statusClickOpenManager: "打开管理所有便签",
        .generalManagerDockIcon: "管理窗口显示 Dock 图标",
        .generalManagerDockIconDesc: "「管理所有便签」窗口打开期间,Perch 会出现在 Dock 和 ⌘Tab 应用切换器里。",
        .generalTrashRetention: "回收站保留 %d 天",
        .generalTrashRetentionDesc: "进入回收站的便签超过设定天数后会被永久删除。范围 7-365 天。",
        .generalDataSection: "数据",
        .managerClearAll: "清空全部内容…",
        .managerClearAllConfirmTitle: "清空全部内容?",
        .managerClearAllSyncWarning: "⚠️ 同步已开启：其他 Mac 上的这些内容也会一起被删除。",
        .managerClearAllConfirmMsg: "这将永久删除全部 %d 条便签和 %d 个分组(含归档与回收站),无法撤销。\n\n建议先用「数据 → 导出全部便签 (SQLite)…」导出备份。",
        .managerClearAllConfirmButton: "清空全部",
        .managerClearAllDone: "已清空:删除了 %d 条便签和 %d 个分组。",
        .generalFillDemo: "填充演示数据",
        .generalFillDemoDesc: "仅 Debug 构建。插入一批示例便签和分组(英文),覆盖活跃、置顶、归档、回收站等状态。可多次点击累积。",
        .generalFillDemoDone: "已添加 %d 条演示便签和 %d 个分组。",

        .shortcutsCustomizable: "可自定义",
        .shortcutsSystem: "系统",
        .shortcutQuickCapture: "快速捕获",
        .shortcutManageNotes: "管理所有便签",
        .shortcutOpenSettings: "打开设置",
        .shortcutNewNote: "新建便签(管理 / 捕获)",
        .shortcutCloseWindow: "关闭窗口",
        .shortcutDeleteNote: "删除当前便签(浮窗)",
        .shortcutQuit: "退出",
        .shortcutHide: "隐藏 Perch(便签保留)",
        .menuHidePerch: "隐藏 Perch",
        .menuFind: "查找…", .menuFindNext: "查找下一个", .menuFindPrevious: "查找上一个",
        .shortcutFind: "在笔记中查找",
        .shortcutFindNextPrevious: "查找下一个 / 上一个",
        .findPlaceholder: "在笔记中查找", .findNoResults: "无结果", .findClose: "关闭",
        .shortcutsRoadmap: "自定义快捷键将在后续版本支持。",
        .shortcutResizeCycle: "循环切换便签尺寸(小 → 中 → 大)",
        .shortcutToggleFloatOnTop: "切换悬浮置顶",

        .permissionAccessibilityTitle: "辅助功能",
        .permissionAccessibilityDesc: "按 ⌘⇧N 时读取当前 App 选中的文字,自动填入新便签。",
        .permissionGranted: "已授权",
        .permissionNotGranted: "未授权",
        .permissionOpenSettings: "打开系统设置",
        .permissionOpen: "打开",
        .permissionFooter: "权限在「系统设置 → 隐私与安全性」里集中管理。点 Open 直达对应面板。",

        .captureMethod: "抓取方式:",
        .captureModeAxWhitelist: "辅助功能 + 复制粘贴白名单",
        .captureModeClipboardOnly: "纯复制粘贴",
        .captureModeDisabled: "关闭自动抓取",
        .captureFooterAxWhitelist: "默认通过「辅助功能」抓取选中文本;白名单里的 App 改用合成 ⌘C 读剪贴板,然后自动还原原本的剪贴板内容。适合微信等不暴露 AX 选区的 App。",
        .captureFooterClipboardOnly: "永远合成 ⌘C 读剪贴板,读完自动还原原本的剪贴板内容。macOS 10.14+ 合成按键也走 TCC,因此同样需要辅助功能权限。",
        .captureFooterDisabled: "⌘⇧N 直接打开空白 capture 输入框,不抓取任何选中文本。",
        .captureWhitelistTitle: "剪贴板白名单(每行一个 bundle ID)",
        .captureWhitelistHint: "常见示例:com.tencent.xinWeChat、com.microsoft.VSCode",

        .notesDefaultColor: "默认颜色",
        .notesDefaultColorRandom: "随机(每张便签换一个颜色)",
        .notesFontSize: "编辑器字号",
        .notesDefaultSize: "默认窗口尺寸",
        .noteSizeSmall: "小 (240×240)",
        .noteSizeMedium: "中 (280×280)",
        .noteSizeLarge: "大 (360×360)",
        .iCloudEnable: "通过 iCloud 同步便签",
        .iCloudEnableDesc: "在登录同一 iCloud 账户的多台 Mac 之间同步便签、分组和回收站。修改这个开关后需要重启 Perch 才会生效。",
        .iCloudRestartRequired: "需要重启",
        .iCloudRestartHint: "退出并重新打开 Perch,iCloud 设置才会生效。",
        .iCloudRestartNow: "立即重启 Perch",
        .iCloudAccountStatusLabel: "iCloud 账户",
        .iCloudAccountUnknown: "检测中…",
        .iCloudAccountAvailable: "已登录",
        .iCloudAccountNone: "未登录",
        .iCloudAccountRestricted: "受限制",
        .iCloudAccountTempUnavail: "暂不可用",
        .iCloudOpenAccountSettings: "打开 iCloud 设置",
        .iCloudLastSyncLabel: "最近同步",
        .iCloudLastSyncNever: "从未",
        .iCloudActivityLabel: "状态",
        .iCloudActivityIdle: "空闲",
        .iCloudActivityRunning: "进行中…",
        .iCloudActivitySucceeded: "成功",
        .iCloudActivityFailed: "失败",
        .iCloudEventSetup: "初始化",
        .iCloudEventImport: "下载",
        .iCloudEventExport: "上传",
        .iCloudRefresh: "刷新状态",
        .iCloudContainerLabel: "Container",
        .iCloudFooter: "同步基于 Apple CloudKit。数据在传输和存储过程中均加密,存放在你私人 CloudKit 数据库,Perch 打开期间会自动同步。",
        .iCloudDisabledHint: "在上方启用 iCloud 同步后即可查看同步状态。",
        .iCloudInitSchema: "初始化云端 Schema(Development)",
        .iCloudInitSchemaHint: "仅首次需要:把本地 Core Data schema 推送到 CloudKit Development 环境,之后才能开始同步。在 Apple Developer Portal 创建好 container 后跑一次即可。",
        .iCloudInitSchemaSuccess: "Schema 已初始化。几秒内开始同步。",
        .iCloudInitSchemaFailed: "Schema 初始化失败:%@",
        .iCloudSchemaSection: "Schema(开发者)",
        .iCloudSchemaCurrent: "本地 schema 版本",
        .iCloudSchemaDeployed: "上次推到 CloudKit Dev",
        .iCloudSchemaDeployedNever: "(本机从未推过)",
        .iCloudSchemaNeedsRedeploy: "本地 schema 与上次推送不一致 —— 发布前重跑「初始化云端 Schema」,再去 CloudKit Console 把 Dev → Production 部署一遍。",
        .schemaMigrationTest: "跑一次迁移自检",
        .schemaMigrationTestHint: "用合成的旧版本 store 走一遍 lightweight migration 升到当前 model。每次改 SchemaVersion.current 之前跑一次,确认升级链路没坏。",
        .schemaMigrationTestRunning: "迁移测试中…",
        .schemaMigrationTestPass: "✓ %@",
        .schemaMigrationTestFail: "✗ %@",

        .quickPlaceholder: "快速便签…",
        .quickSave: "保存", .quickNewLine: "换行", .quickCancel: "取消",

        .floatCollapse: "折叠", .floatExpand: "展开", .floatDelete: "删除便签",

        .reminderSetTitle: "提醒时间",
        .reminderSet: "设置提醒",
        .reminderClear: "清除",
        .reminderActiveLabel: "已设提醒:%@",
        .reminderPastLabel: "提醒已过(%@)",
        .reminderPermissionDeniedTitle: "通知已关闭",
        .reminderPermissionDeniedBody: "请到「系统设置 → 通知」里允许 Perch 显示通知,否则无法发送提醒。",
        .reminderInvalidTimeTitle: "请选一个未来时间",
        .reminderInvalidTimeBody: "提醒时间必须晚于当前时间。",

        .legacyImportDoneTitle: "已从 Noticky 导入",
        .legacyImportDoneBody: "已从旧版 Noticky 导入 %d 条便签、%d 个分组。\n\n是否现在删除旧版 Noticky 的本地数据?保留它不会影响 Perch。",
        .legacyImportKeep: "保留旧数据",
        .legacyImportDelete: "删除旧数据",
        .iCloudSunsetTitle: "iCloud 同步已下线",
        .tabSync: "同步",
        .syncEnable: "通过 iCloud 云盘同步",
        .syncEnableDesc: "通过 iCloud 云盘里的一个文件夹，在你的多台 Mac 之间同步便签、分组和图片。每台 Mac 只写自己的文件，由 Perch 合并。如果同一条便签在两台 Mac 上同时被修改，另一版会另存为一条便签，放在「同步冲突」分组里。",
        .syncFolder: "同步文件夹",
        .syncFolderChange: "更改…",
        .syncFolderReset: "改回 iCloud 云盘",
        .syncShowInFinder: "在 Finder 中显示",
        .syncFolderFooter: "也可以选由其他同步工具（如 Dropbox、Syncthing）管理的文件夹。所有 Mac 要选同一个文件夹。",
        .syncChooseFolder: "选择",
        .syncStatus: "状态",
        .syncStatusOff: "未开启",
        .syncStatusStarting: "正在启动…",
        .syncStatusIdle: "已是最新",
        .syncStatusSyncing: "正在同步…",
        .syncStatusFailed: "出错：%@",
        .syncLastSync: "上次同步",
        .syncNever: "从未",
        .syncNow: "立即同步",
        .syncDevices: "设备",
        .syncThisMac: "%@（本机）",
        .syncLastSeen: "最后在线 %@",
        .syncConflicts: "本次启动以来保留的冲突版本",
        .syncErrorFolderMissing: "找不到文件夹：%@。请确认 iCloud 云盘已打开。",
        .syncErrorNewerFormat: "这个同步文件夹由更新版本的 Perch 写入，请先更新这台 Mac 上的 Perch。",
        .syncErrorNoPermission: "Perch 没有访问 iCloud 云盘的权限。请在「系统设置 → 隐私与安全性」里允许，然后点「重试」。",
        .syncRetry: "重试",
        .syncOpenPrivacySettings: "打开「隐私与安全性」",
        .syncDebugOverride: "调试：正在同步到 PERCH_SYNC_DIR",
        .syncFirstTitle: "同步已开启",
        .syncFirstMerged: "这台 Mac 上的便签已经和其他 Mac 合并。",
        .syncRemoveDevice: "移除…",
        .syncRemoveDeviceTitle: "移除「%@」？",
        .syncRemoveDeviceMessage: "只对不再使用的 Mac 这样做。这台 Mac 会先接管它同步过的全部内容，再删掉它在同步文件夹里的文件，便签不会丢。那台 Mac 以后如果又打开同步，会重新加入。",
        .syncRemoveDeviceConfirm: "移除",
        .syncFirstOnlyMac: "这是第一台开启同步的 Mac。在其他 Mac 上打开同步后，它们会收到这里的便签。",
        .syncFirstReceived: "已从其他 Mac 收到 %d 条便签，这台 Mac 上的便签也已发送给它们。",
        .syncFirstConflicts: "其中 %d 条在两边的内容不同，另一版放在「同步冲突」分组里。打开「管理所有便签」，选中它后点「对比冲突版本」，选一个保留即可。",
        .syncConflictCompare: "对比冲突版本",
        .syncConflictTitle: "同步冲突",
        .syncConflictExplain: "这条便签在两台 Mac 上被同时修改。左边是另一版，右边是便签现在的内容，高亮的是两边不同的行。",
        .syncConflictOther: "另一版",
        .syncConflictCurrent: "现在的便签",
        .syncConflictOriginalGone: "原便签已经不存在了。",
        .syncConflictUseOther: "改用另一版",
        .syncConflictKeepCurrent: "保留现在的",
        .syncConflictKeepAsNote: "作为普通便签保留",
        .syncConflictFooter: "无论选哪个，这条冲突副本都会移进回收站。",
        .noteSyncStarting: "同步正在启动…",
        .noteSyncPending: "等待同步",
        .noteSyncPendingDetail: "刚改过，几秒后写入同步文件夹。",
        .noteSyncUploading: "正在上传到 iCloud 云盘",
        .noteSyncUploadingDetail: "已写入同步文件夹，上传完成后其他 Mac 几秒内就会收到。如果一直停在这里，请检查这台 Mac 是否联网。",
        .noteSyncSynced: "已同步",
        .noteSyncSyncedICloud: "已上传到 iCloud 云盘，其他 Mac 会自动收到。",
        .noteSyncSyncedFolder: "已写入同步文件夹，由管理这个文件夹的同步工具发送到其他 Mac。",
        .noteSyncFailed: "同步出错",
        .noteSyncLastSynced: "上次同步：%@",
        .iCloudSunsetBody: "Perch 现在只把便签保存在这台 Mac 上。之前同步过的内容都已经在本机,没有丢失。\n\n多台 Mac 之间不再互相同步。要把便签带到另一台 Mac:在这台用「管理所有便签 → 数据 → 导出全部便签 (SQLite)…」,再到另一台用「导入全部便签 (SQLite)…」,那台已有的便签会自动跳过。",

        .managerSearch: "搜索所有便签",
        .managerNewGroup: "新建分组",
        .managerNewNote: "新建便签",
        .managerOpenAsSticky: "打开为浮窗",
        .managerMoveToGroup: "移动到分组",
        .managerMoveNotesToGroup: "将 %d 条便签移到分组",
        .managerUngrouped: "未分组",
        .managerRename: "重命名",
        .managerRenameAlertTitle: "重命名分组",
        .managerGroupNamePlaceholder: "分组名",
        .managerRenameMessage: "为分组输入一个新名字。",
        .managerNewGroupAlertTitle: "新建分组",
        .managerNewGroupMessage: "为新分组输入一个名字。",
        .managerCreate: "创建",
        .managerDeleteGroup: "删除分组",
        .managerHideGroupFromMenu: "在菜单栏隐藏此分组",
        .managerShowGroupInMenu: "在菜单栏显示此分组",
        .managerDeleteNote: "删除",
        .managerDeleteCount: "删除 %d 条便签",
        .managerSelectNote: "选择一条便签",
        .managerSelectNoteDesc: "从侧边栏选一条便签,或者按 ⌘N 新建。",
        .managerMultiSelected: "已选中 %d 条便签",
        .managerMultiSelectedDesc: "在侧边栏右键以删除或移动它们。",
        .managerExport: "导出…",
        .managerExportCount: "导出 %d 条…",
        .managerOpenCount: "打开为 %d 个浮窗",
        .managerPinMenu: "钉住",
        .managerPinAll: "全部钉住",
        .managerUnpinAll: "全部取消钉",
        .managerColorMenu: "颜色",
        .colorYellow: "黄色",
        .colorPink: "粉色",
        .colorBlue: "蓝色",
        .colorGreen: "绿色",
        .colorPurple: "紫色",
        .colorGray: "灰色",
        .colorRainbow: "炫彩",
        .noteColor: "颜色",
        .editorFormat: "格式", .editorBold: "加粗", .editorItalic: "斜体",
        .editorHighlight: "高亮",
        .editorHeading: "标题", .editorLists: "列表",
        .editorBullet: "无序列表", .editorNumbered: "有序列表",
        .editorCopyImage: "拷贝图片",
        .fileImport: "导入…",
        .fileImportDone: "已导入 %d 条便签。",
        .managerDataMenu: "数据",
        .managerExportAllSQLite: "导出全部便签 (SQLite)…",
        .managerExportAllMarkdown: "导出全部便签 (Markdown)…",
        .managerImportSQLite: "导入全部便签 (SQLite)…",
        .exportAllSQLiteDone: "已导出 %d 条便签到 SQLite。",
        .exportAllSQLiteFailed: "SQLite 导出失败,详见日志。",
        .exportAllMarkdownDone: "已导出 %d 条便签为 Markdown。",
        .importSQLiteDone: "导入了 %d 条便签和 %d 个分组。UUID 已存在的条目被跳过。",
        .importSQLiteFailed: "SQLite 导入失败:无法读取该文件。",

        .promptAxTitle: "开启辅助功能以自动填入选中文本",
        .promptAxBody: "Perch 需要「辅助功能」权限才能在你按下 ⌘⇧N 时,读取当前 App 里选中的文字并自动填入。\n\n打开「系统设置 → 隐私与安全性 → 辅助功能」,把 Perch 勾上即可。授权后再按 ⌘⇧N 就能用了。",
        .promptAxOpen: "打开系统设置",
        .promptAxNotNow: "暂不开启",

        .trashTitle: "回收站",
        .trashEmpty: "回收站为空",
        .trashEmptyDesc: "删除的便签会保留 30 天。",
        .trashEmptyButton: "清空回收站",
        .trashEmptyAlert: "清空回收站?",
        .trashEmptyAlertMsg: "这会永久删除回收站里的所有便签,操作无法撤销。",
        .trashDeleteAlert: "彻底删除这条便签?",
        .trashDeleteAlertMsg: "操作无法撤销。",
        .trashCannotUndo: "操作无法撤销。",
        .trashDeletePermanentlyHelp: "彻底删除",
        .trashedRelative: "%@删除",

        .archiveTitle: "归档",
        .archiveEmpty: "归档为空",
        .archiveEmptyDesc: "归档的便签会一直保留在这里,永不自动删除。点「取消归档」可放回。",
        .archivedRelative: "%@归档",
        .archiveMoveToTrash: "移入回收站",
        .managerArchive: "归档",
        .managerArchiveCount: "归档 %d 条便签",
        .managerUnarchive: "取消归档",
        .floatArchive: "归档便签",

        .tasksTitle: "全部任务",
        .tasksEmpty: "没有未完成的任务",
        .tasksEmptyDesc: "所有笔记里未勾选的任务都会汇总到这里。在任意笔记里写个清单(- [ ] …)就会出现。",

        .noteImagesButton: "本便签的图片",
        .noteImagesTitle: "图片",
        .noteImagesEmpty: "这条便签还没有图片。",
        .noteImagesInNote: "已在正文中",
        .noteImagesInsert: "插入",
        .noteImagesInsertHelp: "在笔记末尾插入这张图片的引用",
        .noteImagesUsedElsewhere: "别的便签在用",
        .noteImagesDeleteHelp: "删除这张图片(没有便签在用)",
        .noteImagesCleanUp: "清理未使用",
        .noteImagesCleanUpHelp: "删除列表里没有便签在用的图片",
        .noteImagesDeleteOneTitle: "删除这张未使用的图片?",
        .noteImagesDeleteManyTitle: "删除 %d 张未使用的图片?",
        .noteImagesDeleteMessage: "没有便签在用它们(回收站、归档里的也算在内)。删除后无法恢复;开着同步时,其他 Mac 上也会删掉。"
    ]
}
