# AppleStickerManager (MVP v1 scaffold)

Native Swift/SwiftUI app scaffold for:
- Standalone iOS sticker manager app
- Messages extension for fast find/send
- Share extension for importing images from iOS share UI

## What is implemented

- Immediate paywall screen (StoreKit 2, one-time purchase ID placeholder)
- Import flow from Photos picker into sticker editor
- Sticker processing into Messages-safe PNG files
- Sticker library management:
  - search
  - sort by date added / name / last used
  - tags (multi-tag)
  - one folder per sticker
  - favorites
  - archive
  - bulk move/tag/delete
  - soft delete + Recently Deleted + permanent delete
- Shared App Group storage for app + extensions
- Messages extension grid for fast search/sort/send
- Extension usage events update `lastUsed`
- CloudKit metadata sync scaffold (currently disabled for Personal Team by default)

## Platform constraints confirmed

- No public API to bulk import user's Apple system sticker collection from emoji keyboard / Messages drawer.
- v1 uses app-owned sticker library imported via Photos/Files/Share extension.

## Personal Team mode

- This project is currently configured with `AppConstants.isCloudSyncEnabled = false`.
- This allows building/running with a Personal Team without iCloud capability.
- When you later move to a paid Developer Program team, set it to `true` and enable iCloud/CloudKit capability in Xcode.

## Current repository note

This repo now includes `project.yml` and a generated `AppleStickerManager.xcodeproj`.
If needed, regenerate with:

```bash
xcodegen generate
```

## Xcode setup steps

1. Open `AppleStickerManager.xcodeproj` in Xcode.
2. Create an **App Group** capability on all 3 targets and use:
   - `group.com.yourcompany.applestickermanager`
3. Enable **iCloud > CloudKit** on app target (and extension if needed).
4. Configure StoreKit product ID:
   - Update `AppConstants.stickerProductID`
5. Configure App Group ID:
   - Update `AppConstants.appGroupID`
6. Test with real device + TestFlight.

## Important MVP gaps

- No direct import from Apple's system sticker tray (platform limitation)
- No advanced segmentation/cutout cleanup tool yet (editor is crop/zoom/offset)
- CloudKit binary sticker asset sync is not implemented; metadata sync scaffold only
- Files picker import UI is not yet added (Photos + Share path in place)

## Suggested next build steps

1. Add Files import (`.fileImporter`) and drag-drop into app.
2. Add background cleanup with Vision framework (iOS 17 path) with iOS 16 fallback.
3. Implement CloudKit CKAsset sync for sticker binaries.
4. Add unit tests for query engine and merge conflict behavior.
5. Add StoreKit entitlement verification and receipt-backed unlock.
