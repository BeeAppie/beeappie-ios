# BeeAppie for iOS and macOS

User identity, sign-in, analytics, sessions, crash and hang reports, leaderboards, polls, announcements, feedback, real-time
support chat, push notifications and ready-made SwiftUI screens for iOS and macOS apps (Swift, SwiftUI, UIKit or AppKit, and iPad apps running on the Mac), on the
same API as the MAUI and Android SDKs. iOS 15 and macOS 12 and later.
No dependencies: HTTP uses URLSession, so there is nothing to clash with the app's own libraries.

**Try it first:** a SwiftUI sample app for iPhone, iPad and Mac, with a page per feature, in [BeeAppie/samples](https://github.com/BeeAppie/samples/tree/main/ios). It asks for your app's test key when it opens.

## Install

In Xcode: File › Add Package Dependencies, enter `https://github.com/beeappie/beeappie-ios`, and add `BeeAppie` to your
app target (and `BeeAppiePush` and `BeeAppieUI` if you use them). In a `Package.swift`:

```swift
.package(url: "https://github.com/beeappie/beeappie-ios", from: "1.1.0")
```

The SDK comes as a prebuilt binary (XCFramework) and works with Xcode 26 and later. Your app key is in the dashboard
(https://dashboard.beeappie.com), under your app's settings › Setup › App keys.

## Setup

The module is `BeeAppie` and its entry point is `BeeAppieSDK`, so the SDK's types can always be written in full when your
app has its own of the same name (`BeeAppie.User`, `BeeAppie.Consent`).

```swift
import BeeAppie

@main
struct ShopApp: App {
    init() {
        BeeAppieSDK.start(appKey: "your-app-key")
    }

    var body: some Scene { WindowGroup { ContentView() } }
}
```

That is all: BeeAppie restores this device's user (or creates one), opens and closes sessions as the app goes to the
foreground and background, and captures crashes. The device's identity is kept in the Keychain, on this device only: a
backup restored onto another phone starts with a new user. If the app starts offline, BeeAppie starts as soon as the
network is back or the app returns to the foreground. Logs go to the console under the subsystem `com.beeappie`.

## On the Mac

The same package and calls work in Mac apps; the dashboard shows them as macOS, with the Mac's model (e.g. `Mac15,6`). iPad
apps running on a Mac (Mac Catalyst, or "Designed for iPad") count as macOS too, which is where their users are.

- **Sessions** last while the app is open and visible: they close when it is hidden, the Mac goes to sleep or the app quits,
  and start again when it is shown or the Mac wakes. Switching to another app does not end one.
- **Exceptions AppKit catches** (thrown in an action or while drawing) do not end a Mac app: AppKit logs them and carries
  on. BeeAppie reports each one once per run as an error, and the app behaves exactly as before.
- **The device's identity** is kept in the same Keychain as on iOS (on this Mac only, no password prompts) when the app is
  signed with a team. An unsigned build, e.g. while developing, uses the login keychain, and macOS may ask once to allow it
  after each rebuild.
- **Push notifications** work as on iOS, with the same APNs key; the Mac app needs the Push Notifications capability.

## Privacy

Nothing is collected until the user agrees:

```swift
try await BeeAppieSDK.setConsent(Consent(eventPermission: true, issuesPermission: true, sessionPermission: true))
```

No user is created when the app starts: remote config, news and polls work with the app key alone, and a user appears
when someone allows something (as above) or first uses a feature that needs one (chat, feedback, a vote, a score, signing
in). "No thanks" before then stays on the device. Call `await BeeAppieSDK.ensureUser()` if the app needs the user's id earlier.

`BeeAppieSDK.deleteUser()` permanently erases the user and all their data; `BeeAppieSDK.exportUserData()` saves a ZIP of it.

## Analytics and errors

```swift
BeeAppieSDK.trackEvent("level_completed", properties: ["level": "3"])
BeeAppieSDK.reportError(error)
BeeAppieSDK.addBreadcrumb("Sync started")
BeeAppieSDK.screen("Cart")          // e.g. in .onAppear, for the activity trail
```

Events and errors are queued in the app's Application Support folder and sent in batches (every 30 seconds, then every 5 minutes once the app has been in use 10 minutes, or when 100 are waiting, or when the app goes to the background; errors at once), so they survive going offline.
Crashes are stored when they happen and sent on the next launch, with the app version they happened in: Objective-C
exceptions nobody caught, and crashes the system ends the app for (a force-unwrapped nil, an index out of range,
`fatalError`, a bad memory access). Each report carries the call stack with readable Swift names and the activity trail:
screens you record, event names, going to the background and back, and network changes.

Each report also carries the device's state when it happened: the build number, how long the app had run (the dashboard
marks crashes within 5 seconds as *On launch*), foreground or background, total and free memory and whether the system
said it was low, free storage, where the app was installed from, orientation, screen size and density, and whether it was
an emulator or a likely rooted or jailbroken device. Anonymous reports keep it too: none of it identifies anyone. The build number is `CFBundleVersion`
(`appBuild` in the options overrides it); free memory is what iOS still lets the app use. Hangs from MetricKit carry only
the build and OS version, which is all MetricKit gives.

Under the Xcode debugger, the debugger catches crashes before BeeAppie can: to try crash reporting, run the app from the
home screen. If the app already uses a crash reporter (Crashlytics, Sentry), turn BeeAppie's off so crashes are not
reported twice: `BeeAppieSDK.start(appKey: "…") { $0.captureCrashes = false }`.

**Hangs** (the app not responding for 2 seconds or more) come from MetricKit, which delivers them at a later launch, on real
devices only (not the simulator). Turn them off with `$0.captureHangs = false`, or change the threshold with
`$0.minimumHangDuration`.

**Release builds** are stripped, so their frames read `ShopApp + 0x4f3c4`. Upload each build's symbols and BeeAppie shows
your functions instead (and groups crashes across releases): add a *Run Script* build phase to the app target, after
*Embed Frameworks*:

```sh
"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/beeappie-ios/scripts/beeappie-upload-symbols"
```

with the app's upload key (`bu_…`, dashboard → Crash reports → Readable crashes): `BEEAPPIE_UPLOAD_KEY` in the build's
environment (Xcode Cloud secrets or your CI's), else the app's line (`com.shop.app = bu_…`) in `~/.beeappie/upload-keys` in
your home folder, which works in Xcode opened from the Dock too (it never sees `~/.zshrc`). Never in the project: it would
end up in git. It can only upload this app's symbols.
`BEEAPPIE_API_KEY` still works for builds set up before upload keys. Builds without a
dSYM (Debug, by default) skip it; without a key the build only warns. Uploads come with paid plans: on the free plan the
script skips them with a warning. With *User Script Sandboxing* on, add
`${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}` and `$(HOME)/.beeappie/upload-keys` to the phase's input files. For dSYMs downloaded from App Store Connect,
run it by hand: `BEEAPPIE_UPLOAD_KEY=bu_… beeappie-upload-symbols ShopApp.app.dSYM`. Only function names and addresses are sent.

## Users and sign-in

```swift
let result = try await BeeAppieSDK.signIn(idToken: token)   // Sign in with Apple, Google, Firebase, any OpenID Connect issuer…
try await BeeAppieSDK.signOut()                              // the device continues with a new anonymous user
try await BeeAppieSDK.setUserProperties(["plan": "gold", "birth_year": 1990])  // to target announcements and pushes
```

`BeeAppieSDK.onUserChanged` is called when the device's user changes (signing in to an account that already had a user,
signing out); reload anything user-specific there. `BeeAppieSDK.onSuspended` is called when your team has suspended the
user from the dashboard: nothing is sent or received for them until it ends, so show `until` and `reason` instead.

## Achievements

Create them in the dashboard (App › Achievements) with a key, a goal (1 for a one-off), an icon and, if you like, other languages. Each call applies at once to a copy on the device and is sent later in a batch with the time it happened, so it works offline and never throws; sending creates the user, as other features do. BeeAppieUI shows "Achievement unlocked" at the top of the screen by itself once your app has used BeeAppieUI (setting
its theme at launch is enough; `BeeAppieUI.celebrateAchievements = false` turns it off), and its achievements screen reads
the copy, so it works offline too.

```swift
BeeAppieSDK.achievements.unlock("first-entry")
BeeAppieSDK.achievements.increment("days-written")              // +1; reaching the goal unlocks it
BeeAppieSDK.achievements.setProgress("longest-streak", 12)      // never goes down
BeeAppieSDK.achievements.unlock("first-entry", at: earnedAt)    // a badge earned before BeeAppie: the earlier date wins

let done = BeeAppieSDK.achievements.isUnlocked("first-entry")   // from the copy on the device
let all = BeeAppieSDK.achievements.current                      // in the device's language, with progress and dates
BeeAppieSDK.achievements.onUnlocked = { achievement in showMyPopup(achievement) }
```

With **Send achievements only with consent** on in the app's settings, nothing leaves the device (and no user is made for achievements) until the user allows usage statistics; the page, progress and message still work. `BeeAppieSDK.client.unlockAchievement` and the other raw calls stay for when you need BeeAppie's answer.

## Scores, feedback and news offline

Scores, feedback and announcement views, taps and confirmations are kept on the device and sent once BeeAppie can be reached, so they work offline and never throw. A score counts in the season it was made in if it arrives within 7 days. Leaderboards and the first 50 announcements are kept for offline reading. News, polls and push notifications come in the device's language when your team added it in the dashboard (otherwise in the app's main language): the SDK sends the language for you.

**Times and "lower is better":** a leaderboard can rank the lowest score first (races, moves) and show scores as times, both set in the dashboard. For a time, submit milliseconds; entries carry `scoreText` ("1:23.45") to show as it is, `ScoreFormats.format` formats one you hold, and the player's best (also the one waiting offline) follows the leaderboard's order.

```swift
BeeAppieSDK.leaderboards.submitScore("high-score", 1250)          // with its time; sent now or later
let board = await BeeAppieSDK.leaderboards.load("high-score")      // offline: the last copy (isUpToDate false), pendingBest
let all = await BeeAppieSDK.leaderboards.list()                    // the app's leaderboards; offline: the last list
let past = await BeeAppieSDK.leaderboards.seasons("daily")         // past seasons, named; offline: the last list
let sent = await BeeAppieSDK.feedback.send(.problem, "Sync fails", rating: 2) // false: waits on the device
let news = await BeeAppieSDK.loadCommunications()                  // news.items; offline: the last copy
await BeeAppieSDK.markCommunicationAcknowledged(news.items[0].id)  // also offline
```

The ready-made screens use these: the feedback form closes offline and says the feedback will be sent, the news and leaderboard screens show their copy. `client.submitScore` and `client.submitFeedback` stay for when you need BeeAppie's answer at once.

**Seasons:** a leaderboard with repeating seasons keeps past ones to look back at. `seasons(_:)` lists them (newest first, kept for offline); each has `name`: your team's name for it from the dashboard ("Yesterday", "Round 12"), filled in and in the player's language, or none: then use your own words, or let the ready-made leaderboard screen say Today / Yesterday, This week, "October 2026"… Load one with its key as the season, or open the screen at it: `BeeAppieUI.present(.leaderboardSeason("daily", season: key))`.

## Entitlements

Access your team grants in the dashboard (a user's page, a conversation) or from your server, e.g. `pro` for someone who
bought your app on another platform. They add to your store purchases and never replace them: revoking one in BeeAppie never touches a purchase, so never lock
a user out because BeeAppie does not list an entitlement.

```swift
var isPro = store.owns("pro") || BeeAppieSDK.hasEntitlement("pro") // kept on the device, works offline
BeeAppieSDK.onEntitlementsChanged = { e in isPro = store.owns("pro") || e.has("pro") }
await BeeAppieSDK.refreshEntitlements() // e.g. on "Restore purchases"; fetched at start and back in the foreground anyway
```

## Purchases on every device

A purchase in one store unlocks the person's other devices. Report what your store code sees (at launch, after buying,
after Restore purchases, and when it is refunded) and BeeAppie gives the entitlement to the person's account; their other
devices join that account with a code, or by signing in. Reports are **not verified with the stores** (they are capped,
shown on the user's page and revocable); the entitlement lasts until the purchase's end plus its grace days (7 by default).
Say whether it is a subscription (with its end date) or bought once; report only purchases that give ongoing access, not
consumables. Each entitlement counts purchases on every device (default) or only on the store's platform: elsewhere it is
then in `entitlements.heldElsewhere`, never access, so the app can say where the person has it.

```swift
await BeeAppieSDK.reportPurchase(ReportPurchaseRequest( // never throws; offline, it is sent later
    entitlement: "premium", store: .apple, productId: transaction.productID,
    transactionId: String(transaction.originalID), expiresAt: transaction.expirationDate,
    isActive: transaction.revocationDate == nil,
    kind: transaction.productType == .autoRenewable ? .subscription : .oneTime))

BeeAppieUI.present(.devices) // "Your devices": Add a device (shows a code), Join your other device (types it)
// Own screens: createDeviceCode(), previewJoinAccount(code:), joinAccount(code:), removeDevice(_:)
```

The device showing the code is the account that stays; the one typing it joins with its data, chats and purchases. Where
both had the same item, the account's stays and the other is kept aside (`getMergedCopies()`), never deleted. See
[Purchases on every device](https://beeappie.com/docs#every-platform).

## User data

Small JSON objects your app stores for each **signed-in** user or account joined with a code (settings, favourites, progress, save
slots), the same on all their devices and back after a reinstall. Turn on **User data** in the app's settings in the dashboard (paid
plans). Reads come from the copy on the device, so they work offline; writes apply at once and are sent when BeeAppie
can be reached (last write wins). Writes made before the user signs in wait and are sent once they do.

It is encrypted in transit and at rest, but not end-to-end: BeeAppie's servers can read it, and it is included in your
app's data export. Your team's dashboard shows how much each user stores, not what. Don't store passwords, keys,
health or financial data there; if you must, encrypt it in your app before saving.

```swift
struct Settings: Codable { var theme: String; var size: Int }

let data = BeeAppieSDK.userData
data.put(Settings(theme: "dark", size: 14), in: "settings", key: "main")
let settings = data.get(Settings.self, in: "settings", key: "main") // or get("settings", key: "main") for [String: JSONValue]
let saves = data.list("saves")                                        // every item of a collection, by key
data.delete(in: "saves", key: "slot-3")
data.onChanged = { reload() }                                         // another device changed something
data.onWriteRefused = { refused in print(refused.error) }             // e.g. item_too_large, user_storage_full
```

## Remote content

Lists your team writes in the dashboard under **Remote content** (quotes, tips, levels, word lists), imported from a
spreadsheet or edited item by item, then published without a new release. Each item is any JSON under a stable key; your
app decides what the fields mean (the collection's **Code** tab writes the model). Nothing downloads until the app asks;
after the first time only what changed is sent, and a copy stays on the device for offline. It needs no user and no
consent. Anyone with your app can read it: never put passwords, keys or private data in it.

```swift
struct Affirmation: Decodable { let text: String; let author: String? }

let content = await BeeAppieSDK.content.get(Affirmation.self, from: "affirmations") // timeout: 5 is optional
for item in content.items { show(item.value.text) }                                 // key and value
if content.items.isEmpty && !content.isUpToDate { /* first launch offline: your built-in copy */ }
let raw = await BeeAppieSDK.content.get(JSONValue.self, from: "levels-easy")        // raw JSON items
let cached = BeeAppieSDK.content.cached(Affirmation.self, from: "affirmations")     // the device copy, no request
```

A call within 5 minutes of the last one for the same collection answers from the device without a request
(`forceRefresh` checks anyway); with a timeout you get the device copy when it runs out, while the download finishes in
the background. It never throws: offline, a collection that isn't published, or the month's downloads used up give the
copy on the device (empty the first time) with `isUpToDate` false. An item that doesn't fit your type is skipped and
logged. Items have no order: sort them in the app. For the very first launch offline, ship a copy from **Export** in your
app.

**Release on a date** (a daily puzzle, a word of the day): give an item an **Available from** time in the dashboard, or
`_availableFrom` when importing, and publish it ahead. Until then BeeAppie doesn't send the item or its key, whatever
the device's clock says; at its time it arrives as a change. `content.nextAt` (a `Date`) says when the next one is due
(null when nothing is scheduled; never what it is), and once it has passed the 5-minute check no longer holds a call
back. For example `if let next = content.nextAt { showCountdown(next) }`. Once released, everything in a collection is
readable by anyone with your app, as before.

## Push notifications

Add the `BeeAppiePush` library and the Push Notifications capability (Signing & Capabilities in Xcode), then after
`BeeAppieSDK.start`:

```swift
import BeeAppiePush

BeeAppiePush.start()
BeeAppieSDK.onPushOpened = { push in
    // A support reply, or the screen chosen in the dashboard ("When tapped, open"), with BeeAppieUI:
    if let destination = BeeAppieDestination(push: push) { BeeAppieUI.present(destination) }
}
```

In the dashboard, upload your team's APNs key (Push notifications › Settings). Users are asked to allow notifications at
startup; to ask at a better moment, use `BeeAppiePush.start { $0.askForPermissionAtStartup = false }` and call
`await BeeAppiePush.requestPermission()` when it makes sense. Development builds register with Apple's sandbox, App Store
and TestFlight builds with production: BeeAppie reads it from the app's provisioning profile.

BeeAppie adds the token callback to your app delegate. If your delegate already implements
`application(_:didRegisterForRemoteNotificationsWithDeviceToken:)` (e.g. for another push service), call
`BeeAppiePush.didRegister(deviceToken:)` from it; if you set your own `UNUserNotificationCenter` delegate, call
`BeeAppiePush.didReceive(_:)` from its `didReceive`.

### Turning notifications off

Users can turn BeeAppie's notifications off in the app and on again later. BeeAppieUI's Profile and privacy screen has the
switch; for your own settings page:

```swift
let on = BeeAppieSDK.pushNotificationsAllowed            // turned on in the app, and not blocked in Settings
await BeeAppieSDK.setPushNotificationsEnabled(false)     // or true; returns pushNotificationsAllowed
if BeeAppieSDK.pushPermission == .denied { BeeAppieSDK.openNotificationSettings() }
BeeAppieSDK.onPushNotificationsChanged = { /* e.g. allowed in Settings, then back in the app */ }
```

The choice is saved on the device and on the server, and the token is kept, so turning them on again works at once. Turning
them on does not ask for the permission: call `BeeAppiePush.requestPermission()` when it is not `.allowed` (iOS asks once).
BeeAppie reads the permission again whenever the app becomes active, sends nothing to a device turned off in the app or
blocked in Settings, and those devices use none of the push allowance.

Replies in support conversations and announcements marked "also send as a push notification" are pushed automatically.
Your own notifications are sent from the dashboard or from your server with a secret key
(`POST /v1/manage/push/notifications`); they count towards the plan's monthly push limit (one per device), chat replies
never do.

## Real-time support chat

```swift
let chat = try await BeeAppieSDK.chat()          // shared, connected; reconnects by itself and in the foreground
try await chat.joinConversation(conversation.id)
for await event in chat.events() {            // e.g. in a SwiftUI .task, which ends it with the view
    switch event {
    case .message(let message): messages.append(message)
    case .typing(_, let fromTeam, let isTyping): teamTyping = fromTeam && isTyping
    case .connectionChanged(true): reload()   // messages are not replayed after a drop
    default: break
    }
}
```

Messages are sent with `BeeAppieSDK.client.sendMessage(…)`. `TypingSender` sends typing indicators at a sensible rate: call
`textChanged(_:)` as the user types.

Users can say no to conversations started by your team (the ready-made Profile and privacy screen has the switch):

```swift
await BeeAppieSDK.setTeamChatsAllowed(false)     // or true; BeeAppieSDK.teamChatsAllowed reads it
```

Your team can't start a conversation with them then; they can still start one, and get your replies.

## Ready-made screens

Add the `BeeAppieUI` library for support chat, feedback, leaderboards, polls, announcements and the user's profile and
privacy choices, in SwiftUI, for iPhone, iPad and Mac:

```swift
import BeeAppieUI

.sheet(isPresented: $showHelp) { BeeAppieScreens(.support) { showHelp = false } }
```

From UIKit, `BeeAppieUI.present(.support)`; from AppKit, `BeeAppieUI.open(.support)`. `.conversation(id)` opens one support
conversation, `.communication(id)` one announcement and `.poll(id)` one poll, e.g. from `BeeAppieSDK.onPushOpened`. Colors, font and corners: `BeeAppieUI.theme` (BeeAppie's honey look by
default, in light and dark); `BeeAppieUI.theme.appearance = .dark` (or `.light`; `.system` by default) for apps with a theme
setting of their own. `BeeAppieUI.askNameBeforeChat` and `BeeAppieUI.termsURL` add a first-run screen before the first
conversation. Texts are in English, Italian, Spanish, French, German, Portuguese, Hindi, Japanese and Ukrainian; to change one, add its key to a `BeeAppie.strings` table in your app, e.g.
`"beeappie_support_title" = "Help";`. Under the message box, the chat asks users not to share passwords, card numbers or health
details (`beeappie_chat_privacy_notice`): BeeAppie's terms ask you to keep it, or to give an equivalent notice if you empty it.

Nothing is recorded until the user allows it. `await BeeAppieUI.showConsentIfNeeded()` asks once, with a ready-made screen
(Allow / No thanks / Choose what to share), if they have never answered: call it when the moment is right, e.g. after your
onboarding. Or call `BeeAppieUI.askConsentOnFirstLaunch()` at startup to ask when the app first becomes active. In SwiftUI,
`BeeAppieScreens(.consent) { … }` shows it yourself; `BeeAppieSDK.consent.isSet` says whether the user has answered.

Anonymous counts: if you chose to count active and new installs for the app (a Yes or No when you add it in the
dashboard, later in its settings), each open is counted with no id, for everyone, whatever the user chose on the consent
screen. The device keeps only the day it was last counted and the week it was installed. The ready-made profile screen has a
"Count my visits anonymously" switch; from your own, call `BeeAppieSDK.setAnonymousCountingEnabled(false)`.

`BeeAppieUI.showUpdatePromptIfNeeded()` shows what you chose for this version under App status › Versions: a full-screen
page with no way back until the user updates (Require), or an alert they can dismiss, asked again after the chosen time
(Recommend). Pass `extraAction: BeeAppieUpdateAction(title: "Back up my notes") { screen in … }` to offer something on the
blocking screen (`screen` is its view controller, to present from), so users never lose their data; set
`BeeAppieUI.allowBlockingUpdate = false` if the app must never be blocked.

## Feature surveys

One question about a feature, set up under Surveys in the dashboard and shown by its key, with BeeAppieUI:

```swift
SurveyView(key: "flow-value")                        // SwiftUI, inline in your layout
SurveyUIView(key: "flow-value")                      // UIKit
let result = await BeeAppieUI.showSurvey(key: "flow-value", position: .bottom)  // a card over the screen
```

To draw your own, `BeeAppieSDK.getSurvey(_:)` says whether to ask, then `surveyShown`, `answerSurvey` or `dismissSurvey`.

When there is nothing to ask (not live, not for this platform or version, answered already, asked lately, offline before
surveys were fetched, a plan without surveys) the inline survey takes no space and the card returns "not shown", never
an error. Each install is asked once (or again on a new version or after some days, as set in the dashboard), and at
most one survey every few days across all of them; the close button counts as asked. Answers are anonymous unless a user
already exists; a low answer with a comment also arrives under Feedback, so you can reply. Feature surveys are included
in paid plans.

## Promos of your other apps

Once a promo is approved for one of your apps (dashboard › App › Promos), your other apps can show it, with `BeeAppieUI`:

```swift
PromoBanner(onNoPromo: {})                           // SwiftUI: full width, 50–90 points high, e.g. at the bottom of a screen
PromoCard(onNoPromo: {})                             // SwiftUI: 300×250 points
await BeeAppieUI.showFullscreenPromo()               // e.g. between levels; false when there was nothing to show
```

From UIKit, `PromoBannerView` and `PromoCardView` size themselves with Auto Layout.
They load, rotate (every minute, while on screen) and count views and taps on their own. A view counts when at least half
of the promo is on screen for a second with the app in the foreground, and a tap opens the app's store listing. When there
is nothing to show (no other app to promote, promos turned off, an app made for kids, offline before the first promos)
they take no space and call `onNoPromo`, never an error. The same app shows at most 3 times per app run; a fullscreen at
most once every few minutes (set in the dashboard), never on the app's first launch. Tapping the "Also by us" label lets
users report a promo.

Use your `bak_test_…` key in debug builds: its promos are marked "Test", as test ads are, and their views, taps
and reports don't count. On an emulator or simulator that holds for the live key too.

Promos need no user or consent: they send no user, device or advertising id, only a random key for the app run, kept in
memory.

## Everything else

`BeeAppieSDK.client` is the full API client:

```swift
let entry = try await BeeAppieSDK.client.submitScore("high-score", score: 1200)
let top = try await BeeAppieSDK.client.getTopEntries("high-score", top: 10)
let polls = try await BeeAppieSDK.client.getPolls()
let news = try await BeeAppieSDK.client.getCommunications()
let conversation = try await BeeAppieSDK.client.submitFeedback(category: .idea, message: "Dark mode please")
let message = try await BeeAppieSDK.client.sendMessage(conversationId: conversation.id, text: "Thanks!")
```

API errors are `BeeAppieAPIError`s: branch on `code` (`ErrorCodes`), e.g. `ErrorCodes.consentRequired`.

