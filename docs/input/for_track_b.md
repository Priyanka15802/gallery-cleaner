# Requests from Track A to Track B

One line each: the date, what the engine now does, and what the app or its texts need for it. Track B checks each one and ticks it.

- [x] 25 Dec 2026, a search finishes by itself while the phone charges (A19), **the privacy page and the policy in the app**. On Android this needs nothing from the app and no new permission, so the text should follow soon. The sentence: "If you start a search and close the app before it is done, the app can finish that search by itself while your phone charges. It only looks and sorts, on your phone. It never moves or deletes anything by itself, and after you tap Stop it does not go on."
- [x] 25 Dec 2026, the same on **iPhone**, which does nothing until these three are there. `apps/engine_lab/ios` has them all to copy from.
  1. `Info.plist`: `<key>UIBackgroundModes</key><array><string>processing</string></array>`
  2. `Info.plist`: `<key>BGTaskSchedulerPermittedIdentifiers</key><array><string>$(PRODUCT_BUNDLE_IDENTIFIER).finish-search</string></array>`
  3. `AppDelegate.swift`: `import engine`, and as the first line of `application(_:didFinishLaunchingWithOptions:)`: `EnginePlugin.finishSearchesWhileCharging { GeneratedPluginRegistrant.register(with: $0) }`

  The iPhone picks the time itself, so please promise no time on screen. It has not been tried on a real iPhone yet.
- [x] 25 Dec 2026, `apps/app/lib/src/state/scan_controller.dart`, `dispose`: it calls `cancelScan()`, which now also means "do not go on later". That is right for the Stop button. When only the screen goes away, please cancel the subscription and leave `cancelScan()` out: the engine then stops as well, and the phone finishes the search while it charges.
- [ ] 26 Dec 2026, a photo of people is never ticked (A29): the engine now looks twice before it ticks an image, and it also looks for **whole people**, on the phone and without internet. Please check that the privacy page, the policy in the app and the store forms do not say that it looks only for faces. Images where it sees somebody without being sure that it is a photo go to "Take a look". Do not promise that every photo with people is found: from behind or far away it can still miss one.
