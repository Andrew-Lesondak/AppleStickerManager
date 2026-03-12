# Xcode Target Configuration

## App Group

Enable App Group capability on all targets and add:
- `group.com.yourcompany.applestickermanager`

## iCloud / CloudKit

Optional for paid Developer Program teams only.
For Personal Team, leave iCloud disabled.

## Messages Extension Info.plist

Ensure `NSExtension` contains:
- `NSExtensionPointIdentifier`: `com.apple.message-payload-provider`
- `NSExtensionPrincipalClass`: `$(PRODUCT_MODULE_NAME).MessagesViewController`

## Share Extension Info.plist

Ensure `NSExtension` contains:
- `NSExtensionPointIdentifier`: `com.apple.share-services`
- `NSExtensionPrincipalClass`: `$(PRODUCT_MODULE_NAME).ShareViewController`
- `NSExtensionAttributes -> NSExtensionActivationRule` with image support

Example activation rule:
- `NSExtensionActivationSupportsImageWithMaxCount = 20`

## StoreKit

Create non-consumable product in App Store Connect and set:
- `AppConstants.stickerProductID`

## Deployment Target

Set app + extensions to iOS 16.0+
