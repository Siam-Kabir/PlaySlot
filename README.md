# Siam Todo – iOS (SwiftUI + Firebase)

Simple professional Todo app for the Mobile Computing Lab.

The interface uses a warm paper and forest-green palette with light and dark appearances, a scrollable task overview, and consistent form controls.

**Features**
- Firebase Authentication (email/password): sign up, login, logout, password reset
- Firestore database: each user's tasks live at `users/{uid}/tasks/{taskId}`
- Task has a **title** and a **description**
- CRUD: create, read (realtime), update (edit / mark done), delete (swipe)
- Search, All / Active / Done filter, completed counter

**Requirements:** macOS with Xcode 15+, iOS 16+ target, a Firebase account.

## Folder structure

```
TodoListApp/
├── TodoListApp.xcodeproj
├── firestore.rules               # security rules (paste into Firebase console)
└── TodoListApp/
    ├── TodoListApp.swift         # @main, FirebaseApp.configure()
    ├── Models/TodoTask.swift
    ├── ViewModels/AuthViewModel.swift
    ├── ViewModels/TaskViewModel.swift   # Firestore CRUD + realtime listener
    ├── Views/RootView.swift
    ├── Views/AuthView.swift
    ├── Views/TaskListView.swift
    ├── Views/TaskRowView.swift
    ├── Views/TaskEditorView.swift
    └── Assets.xcassets
```

## Connect to Firebase (step by step)

Current configuration: Firebase project **ToDoSiam** (`todosiam-d054c`), Apple app **Siam Todo List**, bundle ID `com.siam.TodoListApp`. Email/Password authentication is enabled, and `firestore.rules` has been published to the default database. The local `GoogleService-Info.plist` is intentionally ignored by Git; after cloning, download it for this Firebase app and place it at the path in step 4.

1. Open `TodoListApp.xcodeproj` in Xcode. Wait for **Swift Package Manager** to download `firebase-ios-sdk` (bottom status bar; first time takes a few minutes).
2. Select the project > target **TodoListApp** > **Signing & Capabilities** > choose your Apple **Team**. The bundle identifier is `com.siam.TodoListApp` in both build configurations. If you change it, use the same identifier when registering the Firebase app.
3. Sign in to https://console.firebase.google.com with the Firebase account you want to use. Create or select a Firebase project, then **Add app** > **iOS**. Register the exact bundle identifier from Xcode and download its `GoogleService-Info.plist`.
4. Put the downloaded file at `TodoListApp/GoogleService-Info.plist`. The previous Firebase configuration is preserved as `TodoListApp/GoogleService-Info.previous.plist` and is no longer used. The Xcode project already references the new file's path and already includes the Firebase SDK and initialization code. Keep the downloaded filename exactly `GoogleService-Info.plist`.
5. Firebase console > **Build > Authentication > Get started > Sign-in method** > enable **Email/Password**.
6. Firebase console > **Build > Firestore Database > Create database** (start in production mode, pick the nearest region).
7. Firestore > **Rules** tab > paste the contents of `firestore.rules` > **Publish** in the new Firebase project.
8. Run on a simulator (iPhone 15 / 16) with **Cmd + R**. Sign up, add tasks, and see them appear in Firestore under `users/<uid>/tasks`.

## Troubleshooting

| Problem | Fix |
|---|---|
| `The default Firebase app has not been configured` / crash on launch | Put the new `GoogleService-Info.plist` at the path in step 4 and check that it has target membership. |
| `Missing or insufficient permissions` | Publish the rules from `firestore.rules` (step 7). |
| Auth error "operation not allowed" | Enable Email/Password in Authentication (step 5). |
| Packages fail to resolve | File > Packages > Reset Package Caches, then Resolve Package Versions. |
| Signing error | Select your Team in Signing & Capabilities, use a unique Bundle ID. |

## If the .xcodeproj does not open

Create it manually (2 minutes): Xcode > New Project > iOS App > Interface **SwiftUI**, Language **Swift**, name `TodoListApp`. Delete the default `ContentView.swift` and `TodoListAppApp.swift`, drag in the `Models`, `ViewModels`, `Views` folders and `TodoListApp.swift` from this zip. Then File > Add Package Dependencies > `https://github.com/firebase/firebase-ios-sdk` > add **FirebaseAuth** and **FirebaseFirestore**. Continue from step 3 above.
