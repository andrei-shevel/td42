# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A minimalist todo app for iOS and macOS, built in SwiftUI + SwiftData. Monospaced-accent design that follows the system light/dark appearance. One Xcode project, three targets:

- **Todo** — iOS app (`Todo/`)
- **TodoMac** — macOS app (`TodoMac/`)
- **TodoWidgetExtension** — iOS home-screen widget (`TodoWidget/`)

`Shared/` holds the model + persistence layer used by all three. `SharedUI/` holds SwiftUI components used by both the iOS and Mac apps.

## Build & run

`xcode-select` on this machine points at CommandLineTools, so **every** `xcodebuild` invocation must route to the real Xcode via `DEVELOPER_DIR` (the Makefile already exports it):

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```

- `make release` — Release build of the Mac app (`build/Release/Todo.app`)
- `make dmg` — Release build + `Todo.dmg` with an `/Applications` drag target
- `make clean` — remove `build/` and the dmg
- Build a specific target/scheme: `xcodebuild -project Todo.xcodeproj -scheme {Todo|TodoMac|TodoWidgetExtension} build`
- Run iOS in the simulator from Xcode (no Makefile target for it).

There are no tests in this project.

## Architecture

### Persistence (`Shared/TodoStore.swift`)

`TodoStore` is the single source of truth for where data lives and how the `ModelContainer` is created. Two non-obvious behaviors live here:

- **Store location differs per platform.** iOS writes to the App Group container (`group.io.bearrr.td42`) so the widget can read it. macOS has no widget and no group entitlement — the sandbox would deny the group path and silently fall back to an in-memory store — so it uses Application Support instead. Always go through `TodoStore.storeURL`; never hardcode a path.
- **`makeAppContainer()` self-heals.** A corrupt/incompatible store is deleted and recreated rather than crashing; last resort is in-memory. Use this for app launch; use `makeContainer()` (throwing, no recovery) for the widget and read-only contexts.

`ensureDefaultList(in:)` runs at launch: guarantees a default "TODO" list exists and adopts any list-less tasks. The iOS app additionally runs a one-time `migrateLegacyStoreIfNeeded()` to copy an older sandbox store into the App Group container.

### Model (`Shared/`)

- `TodoList` owns `[TodoItem]` via a cascade-delete relationship. Every task belongs to a list.
- `TodoList.uid` is a stable string ID used for widget configuration and deep links (do not rely on `persistentModelID` across processes).
- Ordering is manual via `sortOrder` ints on both models — not by `createdAt`.

### Widget data flow (`TodoWidget/`)

The widget reads the **same SwiftData store** directly (read-only) through the App Group; there is no separate sync mechanism. The app pushes updates by calling `WidgetCenter.shared.reloadAllTimelines()` after any mutation — the timeline policy is `.never`, so if you add a code path that changes data, you must trigger that reload yourself. The widget's configuration (which list to show) is an `AppIntent` (`SelectListIntent` + `ListEntity`) referencing `TodoList.uid`.

Widget taps deep-link via `dstd://list/<uid>`; `RootView.openDeepLink` handles the scheme on iOS.

### UI

- **iOS** (`Todo/Views/`): `RootView` is a horizontal `TabView` pager — page 0 is the lists overview, then one page per list. Opens on the first list (selection starts at 1), not the overview.
- **macOS** (`TodoMac/`): `MacRootView` + Mac-specific views; the Mac app does not use the iOS `Views/`.
- Both apps follow the system light/dark appearance (only the SwiftUI `#Preview`s pin `.preferredColorScheme(.dark)`).
- `Shared/Theme.swift` defines the palette. Every color is appearance-adaptive via `Color(light:dark:)` — `Theme.fg(_:)` replaces the prototype's hardcoded `Color.white.opacity(_)`. `ListColor` stores one dark-palette hex per list; in light mode that hue maps by palette index to a soft pastel (`lightPalette`) so text stays readable. Resolve list backgrounds through `ListColor.color(for:)`, never `Color(hex:)` directly. `Color(hex:)` lives here too.

## Conventions

- This is a monospaced-accent minimalist design lifted from an HTML prototype (originally white-on-dark, now appearance-adaptive). Match the existing visual language (opacity-based `Theme` colors, tracking on uppercased labels) rather than introducing new colors, and keep colors going through `Theme`/`ListColor` so they flip with the appearance.
- When adding a data mutation in the iOS app, remember to `try? context.save()` and reload widget timelines.
