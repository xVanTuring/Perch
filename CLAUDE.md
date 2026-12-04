# Perch — macOS sticky notes

AppKit shell + SwiftUI content via `NSHostingController`, Core Data backed,
xcodegen-managed Xcode project. macOS 15+, Swift 5.0, `LSUIElement = true`
(menubar app, no Dock icon, no main menu in menu bar).

## Build & run

```sh
# Markdown engine: check out the pinned markdown-engine-native tag into
# build/mdcore/src and build its xcframework. Run before xcodegen/xcodebuild
# (first run clones from GitHub; later runs take a second or two).
bash scripts/build-mdcore.sh

# Regenerate Perch.xcodeproj from project.yml (after adding/moving files,
# or pulling from a fresh checkout — .xcodeproj is gitignored).
xcodegen

# Build (Debug)
xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Debug build 2>&1 \
    | grep -E "(error:|BUILD )" | tail -10

# Run binary directly (so we can capture stderr, see "GUI debug" below)
# Ask xcodebuild where it built: DerivedData can hold more than one Perch-*
# folder, and `find … | head -1` silently picked a stale build (2026-10-28).
APP="$(xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Debug \
    -showBuildSettings 2>/dev/null \
    | awk '$1 == "BUILT_PRODUCTS_DIR" { print $3 }')/Perch.app/Contents/MacOS/Perch"
pkill -f "Perch.app/Contents/MacOS/Perch" 2>/dev/null
"$APP" > /tmp/perch.log 2>&1 &
disown

# Quit cleanly (so applicationShouldTerminate runs)
osascript -e 'tell application "Perch" to quit'

# Unit tests (sync core only, see "Sync" below)
xcodebuild -project Perch.xcodeproj -scheme Perch -configuration Debug test 2>&1 \
    | grep -E "error:|Executed|TEST "
```

## Source layout

```
Sources/Perch/
├─ App/                  # PerchApp (SwiftUI App), AppDelegate, MenuBarController
├─ Persistence/          # PersistenceController (programmatic NSManagedObjectModel),
│                        # Note, NoteGroup
├─ Features/
│  ├─ Floating/          # Sticky note windows (StickyPanel, FloatingNoteWindow,
│  │                       StickyPalette)
│  ├─ Notes/             # MarkdownEngineNoteEditor (the one editor), NoteFormatMenu
│  │                       (right-click Format), NoteFind (⌘F bar), Images/ (see
│  │                       "Note images")
│  ├─ Capture/           # Quick-capture window + Carbon global hotkey
│  ├─ Manager/           # Centralized management window (NavigationSplitView)
│  └─ Settings/          # NSTabViewController-based settings + SwiftUI tabs
├─ MCP/                  # Local MCP server (Agent access to notes) — see docs/mcp.md
├─ Sync/Core/            # iCloud Drive sync: record format + merge rules (pure, tested)
└─ Resources/            # Info.plist, entitlements
```

## Markdown engine

The note editor is `MarkdownEditorView` from **markdown-engine-native** (own project, shared
with UniReader: Rust core + AppKit view, Swift package `MarkdownEngineNative`). It replaced the
swift-markdown-engine fork in 2026-12. Perch's side is `Features/Notes/MarkdownEngineNoteEditor.swift`
(SwiftUI wrapper, `NoteEditorLook` for page / colours / menu strings).

- **Pinned by tag** in `scripts/build-mdcore.sh` (`MDCORE_TAG`); `project.yml` points at the
  checkout `build/mdcore/src`. Upgrading = change that one line. Never point `path:` at
  `../markdown-engine-native` (the development folder has unreleased changes).
- **Needs Rust on the Mac**: `~/.cargo/bin/cargo` + targets `aarch64-apple-darwin` and
  `x86_64-apple-darwin`. Cargo runs offline; missing crates → `scripts/fetch-deps.sh` in
  `build/mdcore/src` (network — hand to the user).
- The engine draws everything itself (no NSTextView): code highlighting, formulas, tables
  (cell editing, merge, the table right-click menu), find, folding. Its menu words come from
  `MDStrings.localize`, which Perch maps to its own language setting (`NoteEditorLook.installStrings`).
- The editor's background is transparent (`.background` = 0): the sticky colour is drawn by SwiftUI.
- The engine has no formatting commands: the right-click Format menu edits the Markdown with
  `editor.replace(_:with:)` (`NoteFormatMenu`).
- **Missing interface / wrong behaviour → ask the engine side** (the user's other session), don't
  work around it in Perch.

## Architectural choices

- **AppKit shell, SwiftUI inside**. `NSWindow` / `NSPanel` for system behaviors
  (window levels, Spaces, menubar, NSStatusItem). SwiftUI for content via
  `NSHostingController`. **Don't fight this** — full SwiftUI lifecycle (no
  `@NSApplicationDelegateAdaptor`-only) loses too much AppKit access.
- **Programmatic Core Data model** (no `.xcdatamodeld` bundle), versioned via
  `Persistence/Schema/SchemaV{N}.swift` + `CoreDataSchema` registry. Each schema
  version has its own builder; `SchemaVersion.current` is the head. Lightweight
  migration is on (`shouldInferMappingModelAutomatically`) — handles 99% of
  changes (add/remove fields, renames with `renamingIdentifier`, add entities).
  Load failure no longer nukes — backs up sqlite/shm/wal to `~/Desktop/
  Perch-Recovery-{ts}/` and shows critical NSAlert before quitting.
  **Adding a new schema version**: copy `SchemaV1.swift` → `SchemaV2.swift`,
  edit only V2, add `case v2` to `SchemaVersion`, set `current = .v2`.
  **Never edit a published version** — its hash is baked into user sqlites.

## iCloud sync is off (since 2026-10-28)

`CloudKitConfig.syncAvailable = false` (`Persistence/PersistenceController.swift`):
the store always opens with a plain `NSPersistentContainer`, the Settings iCloud
tab is hidden, and both entitlements files have no iCloud / CloudKit / push keys.
Why: a CloudKit container belongs to the developer team that created it; after a
team change the newly signed app cannot read the old container. Nothing needed
migrating — with sync on, `Perch.sqlite` already held everything as a full local
mirror, and sync-off mode opens that same file. The sync code
(`CloudKitSyncMonitor`, `CloudKitDeduplicator`, `ICloudTab`) is kept, unused.
Macs that had sync on get a one-time alert on first launch (`ICloudSunsetNotice`,
flag `SettingsKey.didShowICloudSunsetNotice`).

Turning it back on: flip the flag, add the entitlement keys back (listed in the
comment in `Perch.entitlements`), and **use a new toggle key** instead of
`SettingsKey.iCloudSyncEnabled` — Macs that used sync still have that key `true`
and would start syncing the moment they update. Meanwhile keep schema changes
CloudKit-compatible (rules at the top of `SchemaV1.swift`).

## Sync over iCloud Drive (phases 1–2 done, not released)

Design + test results: [`docs/icloud-drive-sync.md`](docs/icloud-drive-sync.md).
Settings → Sync (`SyncTab`) turns it on (`SettingsKey.syncEnabled`, a new key — not
the old CloudKit `iCloudSyncEnabled`). Folder defaults to iCloud Drive/Perch.

- `Sync/Core/` — record format, hybrid logical clock, version vector, `SyncMerge`.
  Compiled straight into `PerchSyncTests` (no test host) — **may only use Foundation /
  CryptoKit**. Merge results must not depend on input order or duplicates.
- `SyncEngine` — export = diff each record against `base` (last merged state), so
  imported values are never written back; import on FSEvents / launch / wake / 5 min,
  reads only files whose size+mtime changed, 32 at a time (cloud-only files download
  on read, ~1 s each).
- Folder layout `<root>/<device>/{notes,groups,images,blobs}` — **nothing below the
  root is shared**: two Macs creating the same folder at once get one renamed by
  iCloud Drive ("devices 2"). A renamed root is merged back (`mergeDuplicateRoots`).
- **Every record change is a new file** `<UUID>.<millis>-<counter>.json`, then the old
  one is removed: iCloud Drive delivers a rewrite of an already-downloaded file in
  40–60 s, a new file in 3–4 s.
- Perch.app gets a one-time system prompt for iCloud Drive access; denial shows in the
  Sync tab with Retry / Privacy & Security buttons.
- Removing a Mac (`removeDevice`) must **adopt** its contributions into this Mac's files
  before deleting its folder — its files may be the only copy (and its images live in
  its own `blobs/`); a Mac joining later would otherwise never get them.
- Editing a note this Mac knows is trashed re-stamps isTrashed with the body's timestamp,
  else the edit-after-trash rule restores it on the other Macs only.
- **Per-note sync status** (`Sync/NoteSyncStatus.swift`, views in `Features/Notes/
  NoteSyncStatusViews.swift`): pending (synced fields differ from `base`, or a write is on
  `io`) → uploading (file written, `ubiquitousItemIsUploaded` still false) → synced; covers
  the note record plus images its text references. Shown left of the sticky's bell (stays
  while in progress / failed, shows "synced" for 2.5 s, otherwise only on hover) and in the
  Manager toolbar. Upload status costs ~1.6 ms per file, so only notes some view is showing
  are polled (`NoteSyncStatus.allLive`, weak) — don't poll every awaiting file.
- Test hooks (DEBUG only): `PERCH_DATA_DIR` (own store, lock, sync state — runs next to
  the real instance), `PERCH_SYNC_DIR` (folder, forces sync on), `PERCH_DEMO_DATA=1`,
  `PERCH_SYNC_QUIET=1` (no first-sync alert), `PERCH_SYNC_REMOVE_DEVICE=<id>`.
  Launch with `-Perch.mcpServerEnabled NO` so a test instance doesn't fight for the
  MCP port. UserDefaults are still shared with the real instance, **including the sync
  switch: `PERCH_DATA_DIR` without `PERCH_SYNC_DIR` joins the real iCloud folder and
  exports its whole store** (happened 2026-11-06). Always set both, and check the
  `Perch sync: started … folder` log line. Spotlight is shared too (same bundle id).

## Schema → CloudKit deployment workflow

**Inactive while iCloud sync is off** (see above) — a schema bump only needs
step 2. The rest applies again once sync is back.

When bumping `SchemaVersion.current` (e.g., V1 → V2):

1. **Local migration**: lightweight migration handles user sqlites automatically
   on first launch with the new build. No user action.
2. **Verify the migration code path** before tagging release:
   Settings → General → "Run migration self-test" (DEBUG build).
   Builds a synthetic prior version, writes sample data, migrates forward,
   asserts data preserved. Pass = lightweight migration handles your changes.
   Fail = either your changes need a custom mapping model, or `SchemaMigrationTester`
   itself needs a new synthetic case for the kind of change you made.
3. **Push schema to CloudKit Development**:
   Settings → iCloud Sync → "Initialize Cloud schema (Development)".
   `NSPersistentCloudKitContainer.initializeCloudKitSchema()` walks the model
   and creates/updates record types in the Dev environment of your CloudKit
   container. After success, the deployed-version label updates to the
   current `SchemaVersion`. The "Local schema differs from last push" warning
   reminds you when the field is stale.
4. **Promote Development → Production** in the CloudKit Console
   (https://icloud.developer.apple.com → your container → Schema → Deploy
   Schema Changes). **This is the only step Perch cannot do programmatically**
   — it must happen via the web UI per Apple's CloudKit deployment model.
   Deploying anything destructive (removing fields/types from Production) is
   irreversible without losing all user cloud data.
5. **CloudKit production schema is append-only.** You can add fields/record
   types in V2; you can never remove them once deployed to Production.
   Unused fields stay in Production's schema forever.
- **`Note.isPinned` doubles as "auto-show on launch"**. `applicationShouldTerminate`
  sets `floating.isTerminating = true` so `windowWillClose` skips clearing it.
- **xcodegen as project file authority**. `project.yml` is tracked, `*.xcodeproj/`
  ignored. Adding a new `.swift` file? It's auto-globbed; just rerun `xcodegen`.

## Settings storage

- UserDefaults keys live in `SettingsKey` enum (`Sources/Perch/Features/Settings/SettingsView.swift`).
- Don't sprinkle string keys; add to the enum.
- `floatOnTop` is owned by `FloatingNotesRegistry`, not @AppStorage (it has
  side effects: must update all open windows on toggle).

## MCP server (Agent access to notes)

Local, hand-rolled JSON-RPC-over-HTTP server (`Sources/Perch/MCP/`, no SDK
dependency), same approach as uni-reader's `Sources/MCP/`. Off by default;
toggled in Settings → Agent (`MCPServerTab`). All mutations route through
`MCPFacade` → the same `FloatingNotesRegistry`/`Note`/`NoteGroup` methods the
GUI uses — an agent's delete is a normal soft-delete to Trash, "pin" really
opens a sticky window, etc. Write-tier tools are gated centrally in
`MCPCatalog.call` behind `SettingsKey.mcpAllowWrite` (default off). Full tool
list and setup instructions: [`docs/mcp.md`](docs/mcp.md).

**Gotcha**: `FloatingNotesRegistry.delete/restore/archive/unarchive` defer
their actual field writes by one runloop tick (`DispatchQueue.main.async`) —
see its own comments. `MCPFacade` must await its own
`DispatchQueue.main.async` continuation (`waitForDeferredRegistryWrite()`)
after calling into those before reading the note back, or the tool result
reports stale pre-mutation state.

**Gotcha (staying up for days)**: a client that loses the server doesn't come
back on its own — Claude Code needs a manual `/mcp` reconnect. So: the token is
read from the keychain once per `start()` (`activeToken`), never per request,
and a *failed* read never generates a new one (that would overwrite a token
that is still there and lock every configured client out); a listener that
fails is reopened with backoff while the user hasn't stopped it, and after a
wake / every 5 min the server connects to itself and reopens if nothing
answers. The fixed `Mcp-Session-Id` is never checked — keep it that way: a
`404` for an unknown session is the uni-reader long-idle bug (2026-10-20).

**Gotcha (what the model sees)**: when a result has `structuredContent`,
Claude Code shows the model *only* that and drops the text content (verified
2026-10-20). `MCPCatalog.call` therefore copies a short text (≤ 500 chars) into
`structuredContent.message`; a long one (a note body) is already in the
structured payload and isn't copied. Put anything the model must read either
in a short text or in the structured result itself.

## Note images

Pasted images and `![alt](https://…)` images. The engine asks its `MDImageLoader` for
each image source; Perch's `resolve` (`NoteImageProvider`, `Features/Notes/Images/`) turns
`name|UUID` into a file it writes from Core Data into
`~/Library/Caches/tech.xvanturing.Perch/NoteImages/<UUID>.<ext>`, and returns web
addresses as they are (the engine downloads them itself).

The engine reads Perch's form only with `engine.wikiEmbedsAreImages = true` (v0.32.0+, set in
`NoteEditorLook.configure` **before** `setText`): every `![[…]]` is an image whatever the name,
a last `|300` / `|300x200` is the width, and the source handed to `resolve` is `name|UUID`.

- **Reference in the note text**: `![[name|UUID]]` (engine-native; a trailing
  `|300` sets the display width). The UUID is the `NoteImage.id`. The raw text is
  what MCP agents and titles see (`Note.stripMarkdownMarkers` reduces it to `name`).
- **Storage**: Core Data entity `NoteImage` (SchemaV5) with `data` on external binary
  storage, so it syncs through CloudKit as a CKAsset. There is **no relationship** to
  `Note` — references live only in the text. `ownerNoteID` is a cleanup hint, not a key.
- **Remote images**: loaded by the engine (in memory, no disk cache); https only (ATS blocks http).
- **Late images**: a `NoteImage` merged in after the note (sync) → each editor that asked
  for that UUID (`NoteImageProvider` logs UUID → sources in `resolve`) reloads just those
  sources (`MDImageLoader.reload` + `refresh()`). UUIDs never asked aren't shown yet.
- **Paste and drop** (`NoteImagePaste`, wired to the engine's `onPasteImageMarkdown`): the
  engine decides what counts as an image (image files; a picture with no text or HTML next
  to it) and Perch stores it and returns `![[name|UUID]]`.
- **Cleanup happens only when a note is permanently deleted** — the four paths in
  `FloatingNotesRegistry` (`deletePermanently`, `emptyTrash`, `clearAll`,
  `purgeExpiredTrash`). Take `candidates(for:)` **before** deleting, call
  `removeUnreferenced` **after** saving. Candidates = images referenced in those notes'
  text + images whose `ownerNoteID` is one of them; an image is deleted only if no
  remaining note (trash and archive included) still references it.
  **Do not add a periodic whole-library orphan sweep**: on a fresh device the image
  records can arrive before the notes that reference them, the sweep would delete them,
  and the deletion syncs out and cannot be undone. Images orphaned by editing stay until
  their owner note is deleted.
- **Backups must carry the external data**: Core Data keeps large blobs in a hidden
  `.<store>_SUPPORT/_EXTERNAL_DATA` folder next to the sqlite. `NoteIO.exportAllSQLite`
  turns external storage off for its export model (single self-contained file);
  `importSQLite` and `PersistenceController.backupStore` copy that folder. Anything new
  that copies the store files needs the same.
- **The image panel is the only way back.** A reference can be deleted, mangled or
  undone away while the image stays in Core Data, and nothing in the note names it any
  more. Manager toolbar → `photo.on.rectangle.angled` (single note selected, and only
  when that note has images) opens `NoteImagesPopover`: everything `ownerNoteID` puts
  under this note plus everything its text references, with an Insert button per row.
  Names are not stored — `NoteImageStore.defaultName(for:fileExtension:)` rebuilds
  `Pasted image <createdAt>.png`, the same string the paste path writes, so a pasted
  screenshot comes back under its original name and an imported file does not.
  The panel also **deletes** images no note uses (not this note's text, not any other note
  incl. Trash / Archive): a trash button per row and "Clean Up Unused" for the list, after a
  confirmation, through `removeUnreferenced` (which re-checks every note). Scoped to this
  panel's images only — still no whole-library sweep.
- **The text is the only truth**: the engine keeps the Markdown exactly as written
  (`![[name|UUID]]` included), unlike the old swift-markdown-engine, which parked the UUID
  on a text attribute and lost it on ordinary edits (why Perch used to pin a fork).
- **CloudKit** (only while sync is on — currently off): SchemaV5 adds a record type.
  Before shipping a release, run Settings →
  iCloud Sync → "Initialize Cloud schema (Development)" from a Debug build, then deploy
  Development → Production in the CloudKit Console. Otherwise the release build's
  `NoteImage` uploads are silently dropped.
- **Not done yet**: Markdown export including images (should export to a folder with the
  images beside the notes).

## Find in note (⌘F)

`NoteFindController` + `NoteFindBar` (`Features/Notes/NoteFind.swift`), mounted inside
`MarkdownEngineNoteEditor`, so stickies and the Manager detail both get it. Matching,
highlighting and selecting the current match are the engine's (`engine.find` / `findNext` /
`findStatus` / `findClear`); the engine's own ⌘F / ⌘G / ⌘E arrive through `onFind`.

- **One controller per editor** (one note can be open in a sticky and the Manager at once).
  ⌘F from the main menu finds it with `NoteFindController.forKeyWindow` (editor's window).
- **Keep it `@Observable` and keep its properties out of `MarkdownEngineNoteEditor.body`**,
  so typing in the bar doesn't run the editor's `updateNSView` (that disturbs the IME).
- The engine searches the **shown** text: phrases across hidden markers are found, link
  URLs and hidden markers aren't matches, matches in folded parts are revealed, table cells
  are highlighted. After an edit it re-matches without moving the caret; the bar only
  refreshes the count. Use `engine.selectedShownText` (not the raw selection) as a query.

## Window framing

- Sticky positions/sizes persisted on each `Note` (`frameX/Y/W/H + hasSavedFrame`).
- `windowDidMove`/`windowDidResize` debounce 250ms before write.
- `windowWillClose` cancels pending + flushes synchronously.
- On show, restore saved frame only if it intersects a visible `NSScreen`;
  otherwise cascade from screen center.

## GUI debug (no UI access)

```sh
# stderr capture is reliable; unified `log show` drops NSLog from LSUIElement apps.
"$APP" > /tmp/perch.log 2>&1 &
# Add NSLog("Perch <event>: …") at suspect spots.

# For window state: enumerate NSApp.windows and log frame/isVisible/level.
# For schema/data state, inspect the sqlite directly:
sqlite3 "$HOME/Library/Application Support/Perch/Perch.sqlite" \
    "SELECT Z_PK, ZISPINNED, substr(ZCONTENT,1,40) FROM ZNOTE;"

# Crash reports: ~/Library/Logs/DiagnosticReports/Perch-*.ips
```

## Repeating gotchas (pointers — full notes in `~/.claude/projects/.../memory/`)

- **Do not delete a Core Data object inline while a SwiftUI `@ObservedObject`
  watches it** — guard `body` with `if note.isDeleted { EmptyView() }` AND
  defer `context.delete()` to next runloop tick.
- **`NSPredicate(format: "x == YES")` does not work in Swift** for boolean
  attributes — must be `NSPredicate(format: "x == %@", NSNumber(value: true))`.
- **`SourceKit "Cannot find type"` errors on every save are noise** for this
  project (programmatic model, single-module). Trust `xcodebuild` output, not
  inline diagnostics.
- **Activating a hidden app brings back every window `NSApp.hide` put away**, and clicking
  a sticky activates the app. So ⌘H orders the Manager and Settings out first
  (`AppDelegate.hidePerchAction`); stickies stay through `canHide = false`.
- **`window.performClose(nil)` is a no-op on borderless windows** (no
  `.closable` styleMask). Use `window.close()` directly.
- **`NSHostingController` shrinks its host `NSWindow` to the SwiftUI view's
  intrinsic size**. After assigning `contentViewController = host`, always
  call `window.setContentSize(...)` once. Don't also set SwiftUI `.frame()`
  or `host.preferredContentSize` — three constraints triggers Auto Layout
  infinite loop crash.
- **Entry point is AppKit, not SwiftUI App**. `AppDelegate` carries `@main`
  and a custom `static func main()` that runs `NSApplication.shared`. We
  do **not** use `@main struct ...: App { var body: some Scene { ... } }`
  because that requires at least one Scene, and `Settings { ... }` scene
  hijacks ⌘, via a private mechanism that beats `NSApp.mainMenu` key
  equivalent dispatch (verified: replacing mainMenu still showed SwiftUI's
  empty Settings window on ⌘,). `WindowGroup`/`Window` auto-create
  visible windows, also unwanted. So no SwiftUI App lifecycle at all.
- **Settings window is fully AppKit** (`SettingsWindowController` +
  `AnimatedSettingsTabController: NSTabViewController`). ⌘, comes from a
  hand-rolled `NSApp.mainMenu` Settings item — LSUIElement hides the
  menu bar but key equivalents still dispatch. Animation: `NSAnimationContext.
  runAnimationGroup { ctx.allowsImplicitAnimation = true; window.animator().
  setFrame(...) }` with top-anchor (`origin.y -= delta`). This matches
  sindresorhus/Settings + every other open-source mac app that wants the
  System Settings.app feel — see CLAUDE.md commits for the search trail.
  Each pane's `NSHostingController.sizingOptions = .preferredContentSize`
  bridges SwiftUI `.frame(...)` to `NSViewController.preferredContentSize`,
  so the tab controller can read the target size.

## Releases

`scripts/release.sh <version>` does the whole chain: pre-flight checks →
bump `CFBundleShortVersionString` + `CFBundleVersion++` → xcodegen → Debug
build verify → commit → push → archive → exportArchive (Developer ID
re-sign) → notarize app → staple → DMG → notarize DMG → staple →
Sparkle-sign zip → insert appcast item → tag + push → `gh release create`
(.zip + .dmg) → commit + push appcast.

Output: `dist/v<VERSION>/{Perch.app, .zip, .dmg}`. Full step-by-step,
one-time setup, and troubleshooting in [`docs/release.md`](docs/release.md).

Per-release entry point:

```sh
./scripts/release.sh 1.2.0                    # stable
./scripts/release.sh 1.2.0 --prerelease beta  # beta channel item in appcast
./scripts/release.sh 1.2.0 --dry-run          # bump+verify+commit only, no push/build
```

Allow ~5–15 min: build is fast, notarization waits on Apple's queue.

**Sparkle 2** ships in-place updates after the first install. See
[`Sources/Perch/Features/Updater/UpdaterService.swift`](Sources/Perch/Features/Updater/UpdaterService.swift)
+ `Settings → Updates`. Appcast feed:
`https://raw.githubusercontent.com/xVanTuring/Perch/main/appcast.xml`.
EdDSA public key lives in `project.yml`'s `SUPublicEDKey`; private key in
login keychain (`https://sparkle-project.org`).  Never regenerate the key
after the first Sparkle-enabled build ships — existing installs will
reject anything signed with a new key.

**CloudKit production deployment is independent** (irrelevant while iCloud
sync is off) — see "Schema → CloudKit deployment workflow" above. With sync on,
the Release build's entitlement uses `aps-environment=production`, so end users
on this build hit your CloudKit **Production** environment. Make sure schema is deployed to Production in
CloudKit Console *before* shipping a release that adds new fields, or sync
will silently drop them.

## Commits

Per Perch-specific authorization (see memory `feedback_noticky_commits_autonomous.md`),
commits are made autonomously by Claude after each semantically complete change.
One change = one commit. No auto-push, no destructive git ops without user OK.
