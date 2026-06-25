# Todo

A minimalist todo app for iOS and macOS, built with SwiftUI and SwiftData. Monospaced-accent design that follows the system light/dark appearance, with multiple lists and an iOS home-screen widget.

## Targets

One Xcode project, three targets:

- **Todo** — iOS app (`Todo/`)
- **TodoMac** — macOS app (`TodoMac/`)
- **TodoWidgetExtension** — iOS home-screen widget (`TodoWidget/`)

Shared code:

- `Shared/` — the model + persistence layer (`TodoList`, `TodoItem`, `TodoStore`, `Theme`) used by all three targets.
- `SharedUI/` — SwiftUI components (`TaskRow`, `SquareCheckbox`, `EmptyStateView`) shared by the iOS and Mac apps.

## Build & run

`xcode-select` may point at CommandLineTools, so every `xcodebuild` invocation must route to the real Xcode via `DEVELOPER_DIR`. The Makefile already exports it; for manual builds:

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```

### Make targets (macOS app)

- `make release` — Release build of the Mac app (`build/Release/Todo.app`)
- `make dmg` — Release build + `Todo.dmg` with an `/Applications` drag target
- `make clean` — remove `build/` and the dmg

### Other targets

```sh
xcodebuild -project Todo.xcodeproj -scheme {Todo|TodoMac|TodoWidgetExtension} build
```

Run the iOS app in the simulator from Xcode.

## Architecture

### Persistence (`Shared/TodoStore.swift`)

`TodoStore` is the single source of truth for where data lives and how the `ModelContainer` is created.

- **Store location differs per platform.** iOS writes to the App Group container (`group.io.bearrr.td42`) so the widget can read it. macOS uses Application Support instead (no widget, no group entitlement). Always go through `TodoStore.storeURL`.
- **`makeAppContainer()` self-heals** — a corrupt/incompatible store is deleted and recreated rather than crashing, falling back to in-memory as a last resort. The widget and read-only contexts use the throwing `makeContainer()` instead.
- `ensureDefaultList(in:)` runs at launch, guaranteeing a default "TODO" list and adopting any list-less tasks. iOS additionally runs a one-time `migrateLegacyStoreIfNeeded()`.

### Model (`Shared/`)

- `TodoList` owns `[TodoItem]` via a cascade-delete relationship. Every task belongs to a list.
- `TodoList.uid` is a stable string ID used for widget configuration and deep links.
- Ordering is manual via `sortOrder` ints on both models.

### Widget (`TodoWidget/`)

The widget reads the same SwiftData store directly (read-only) through the App Group — there is no separate sync mechanism. The app pushes updates by calling `WidgetCenter.shared.reloadAllTimelines()` after any mutation (the timeline policy is `.never`). Configuration of which list to show is an `AppIntent` referencing `TodoList.uid`. Widget taps deep-link via `dstd://list/<uid>`.

### UI

- **iOS** (`Todo/Views/`): `RootView` is a horizontal `TabView` pager — page 0 is the lists overview, then one page per list.
- **macOS** (`TodoMac/`): `MacRootView` and Mac-specific views.
- The app follows the system light/dark appearance. `Shared/Theme.swift` defines an appearance-adaptive palette: colors resolve to a light or dark variant per the active appearance, so always go through `Theme` rather than `Color(hex:)` directly.

## Conventions

- Match the existing monospaced-accent visual language (opacity-based `Theme` colors that adapt to the appearance, tracking on uppercased labels) rather than introducing new colors.
- When adding a data mutation in the iOS app, remember to `try? context.save()` and reload widget timelines.

There are no tests in this project.
