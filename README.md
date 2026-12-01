# PlaySlot

PlaySlot is a native iOS app for booking campus sports grounds and checking the weather before a game. It is an individual Mobile Computing lab project.

## Features

- Students register with an email and password, explore grounds, check a forecast, and book or cancel their own slots. The Bookings tab shows upcoming reservations and history.
- Admins manage grounds and publish or remove one-hour slots. They can see and cancel upcoming bookings for any student.
- Ground removal archives the ground, closes it to new reservations, and preserves existing bookings and history.
- Slots use Bangladesh time (Asia/Dhaka). The first slot starts at 8 AM and the last starts at 7 PM. Forecasts are advisory and available for up to seven days.

## Project structure

| Location | What it contains |
| --- | --- |
| `PlaySlot/Models` | Player, ground, slot, and booking data |
| `PlaySlot/Services` | Firebase Auth, Firestore transactions, and Open-Meteo requests |
| `PlaySlot/Views` | Sign-in, student tabs, booking screens, and admin forms |
| `PlaySlot/Components`, `Theme`, `Assets.xcassets` | Shared SwiftUI controls, palette, and assets |
| `project.yml` | XcodeGen configuration and Firebase Swift Package dependencies |
| `firestore.rules` | Database access rules |

The app uses Swift, SwiftUI, Firebase Authentication, Cloud Firestore, URLSession, Codable, JSONDecoder, and the [Open-Meteo API](https://open-meteo.com/en/docs).

## Test with PlaySlot Cloud Firestore

The iOS app uses the **PlaySlot** Firebase project (`playslot-f99c3`) and bundle ID `com.siam.PlaySlot`.

1. The repo includes the PlaySlot iOS client configuration at `PlaySlot/GoogleService-Info.plist`. The Xcode project bundles it with the app.
2. In the [Firebase console](https://console.firebase.google.com/), enable Email/Password and create the default Firestore database. Firebase Test mode can be used temporarily with disposable test data.
3. When you're ready to enforce student and admin access on Firebase, publish `firestore.rules`. The [Firebase CLI](https://firebase.google.com/docs/cli) can deploy the rules from the repository root.

   ```sh
   firebase deploy --only firestore:rules --project playslot-f99c3
   ```

## Run on a lab Mac

1. Clone this repository or extract the downloaded ZIP on a Mac with Xcode 16 or newer and an iOS Simulator.
2. Double-click **PlaySlot.xcodeproj** in the repository folder. You can also run `open PlaySlot.xcodeproj` from that folder.
3. Let Xcode resolve packages. Choose the **PlaySlot** scheme and an iPhone Simulator, then press **Run**. The minimum deployment target is iOS 16. A Simulator build does not need a paid Apple Developer account.

The repository includes the Xcode project. If you change `project.yml` or add or remove Swift files, install [XcodeGen](https://github.com/yonaskolb/XcodeGen) with `brew install xcodegen`, run `xcodegen generate`, and commit the updated project. If a replacement Firebase configuration uses a different bundle ID, update it in `project.yml` before regenerating.

## Make a demo admin

1. Register an account in PlaySlot. It starts as a Student and creates a `users/{uid}` document.
2. Find the account UID in Firebase Authentication. In Firestore, open `users/{uid}` and change its `role` field to the string `admin`. Sign out and sign back in to load the updated profile.
3. In **PlaySlot Admin**, choose **Add demo grounds**, then **Manage time slots** on either ground. Publish one or two future hours, and use a separate Student account to book and cancel them.

## GitHub Actions

The **iOS Simulator build** workflow builds the checked-in Xcode project with `xcodebuild` on a macOS runner for pushes, pull requests, and manual runs. It builds with the bundled Firebase client configuration and requires no Apple signing. A green run checks compilation. Run the app in an iOS Simulator to exercise booking and authentication.

## Viva notes

- `AuthService` listens for Firebase Auth session changes and reads the user's Firestore profile. Rules let a new user create only a Student profile. The app opens a different screen based on the stored role.
- A slot document ID combines the ground ID and start timestamp. The app calculates the 12 daily slot IDs and queries by document ID, so no custom composite index is needed. To reserve a slot, a transaction reads the slot and ground, then writes both the reservation and the booking. Firestore retries on conflicting changes. The rules also require both writes, and check the start time using the server clock.
- Cancellation changes the booking status and releases the same slot in one transaction. The booking keeps a copy of the ground name and times for history.
- `WeatherService` decodes hourly forecasts for the ground's coordinates. The screen refreshes when a student picks a different hour. Booking stays available if the forecast fails.
