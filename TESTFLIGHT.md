# CarBox v1.4 — TestFlight release checklist

## On the Mac
1. Open `CarBox.xcodeproj` in Xcode. Run `bash tools/preflight.sh` from this folder.
2. Select target CarBox > Signing & Capabilities. Choose your Apple Developer team.
3. Change `com.carbox.app.placeholder` to a unique bundle identifier owned by your team. Both Debug and Release configurations must use it.
4. Set an app icon in Assets and ensure all App Store Connect required metadata and privacy disclosures are accurate. An icon is **not included** in this package.
5. Test the app on an iPhone: YouTube webpage, browser, bookmarks, history, direct HTTPS MP4/HLS playback, route picker, bad URLs, no network.
6. In Xcode: Product > Archive, then Organizer > Distribute App > App Store Connect > Upload. Complete compliance and testing fields in App Store Connect; add internal testers. Apple review/approval may apply for external testing.

## Limits
- This build is an **iPhone app**. It does not have a CarPlay video entitlement, active CarPlay scene, or working vehicle-video transport.
- The `CarPlay-Integration` directory is an experimental, **excluded** sample, not an active feature. Do not claim CarPlay support in App Store metadata.
- The Apple Developer Program, signing, bundle ID, app icon, and TestFlight upload require the developer's own Apple account and Mac. No Xcode/iOS SDK build was performed here.
- YouTube may restrict playback or embedded use under its terms; do not claim video downloading or bypasses.
- Video should not be watched by the driver while driving.
