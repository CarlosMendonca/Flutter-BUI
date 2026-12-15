---
title: Layout Persistence
weight: 3
description: "Serialize and restore complete workspaces using schema-v1 JSON with BuiMemoryLayoutPersistence and BuiFileLayoutPersistence."
---

`flutter_bui_panels` serializes the complete workspace—split trees, weights, floating panels, hidden panels with restore targets, view params, and saved camera framings—into schema-v1 JSON via `BuiLayoutDocument.toJsonString({bool pretty})` and `BuiLayoutDocument.fromJsonString(String)`. Plug in `BuiMemoryLayoutPersistence`, `BuiFileLayoutPersistence`, or a custom `BuiLayoutPersistence` backend (such as `localStorage` or IndexedDB) for automatic debounced saving.

## Live `BuiMemoryLayoutPersistence` Round-Trip

Drag dividers, close/hide panels, or float views in the workspace below. After `persistDebounce` (`120ms`), `BuiMemoryLayoutPersistence` writes the updated JSON automatically. Click **Reload from Storage** or **Reset to Default** to test round-trip hydration.

{{< flutter-preview route="/persistence/memory-roundtrip" height="380px" title="Live JSON Persistence Round-Trip" mode="auto" >}}
```dart
final storage = BuiMemoryLayoutPersistence();

final controller = BuiPanelWorkspaceController(
  types: types,
  options: BuiWorkspaceOptions(
    defaultLayout: defaultDoc,
    initialDocument: defaultDoc,
    persistence: storage,
    persistVersion: 'workbench-v1',
    persistDebounce: const Duration(milliseconds: 120),
  ),
);

// Hydrate saved state on startup
await controller.loadPersisted();
```
{{< /flutter-preview >}}

## Version Gating & Pretty JSON Inspection

When `persistVersion` changes after a breaking workspace redesign, `load(expectedVersion: ...)` returns `null` so the app cleanly falls back to `defaultLayout` instead of loading stale panel trees.

{{< flutter-preview route="/persistence/version-gating" height="340px" title="Schema & Version Gating Inspector" mode="click" >}}
```dart
// Desktop/mobile IO adapter (automatically stubbed on Web):
const persistence = BuiFileLayoutPersistence(
  path: '/path/to/app/layout.json',
  pretty: true,
);

// Returns null if schema != 1 or version != '2.0'
final restored = await persistence.load(expectedVersion: '2.0');
```
{{< /flutter-preview >}}

## API Reference

### `BuiLayoutPersistence` Interface

| Method | Signature | Default | Description |
| :--- | :--- | :--- | :--- |
| `load` | `Future<BuiLayoutDocument?> load({String? expectedVersion})` | `expectedVersion: null` | Loads and parses the persisted document; returns `null` if missing, invalid JSON, `schema != 1`, or `version != expectedVersion`. |
| `save` | `Future<void> save(BuiLayoutDocument document)` | — | Serializes and writes `document`. |
| `clear` | `Future<void> clear()` | — | Deletes any stored document (invoked automatically by `controller.reset()`). |

### Built-In Adapters

| Class | Constructor Parameters | Platform Support | Description |
| :--- | :--- | :--- | :--- |
| `BuiMemoryLayoutPersistence` | `{String? initialJson}` | All (Desktop, Web, Mobile, Tests) | Stores raw JSON string in memory; exposes `String? get rawJson`. |
| `BuiFileLayoutPersistence` | `{required String path, bool pretty = false}` | Desktop & Mobile (`dart:io`); safe no-op stub on Web | Reads/writes UTF-8 JSON file on disk, creating parent directories automatically. |

### Controller Persistence Methods

| Method | Signature | Description |
| :--- | :--- | :--- |
| `loadPersisted` | `Future<bool> loadPersisted({BuiLayoutPersistence? persistence})` | Loads from the given or configured persistence backend and applies it via `setDocument`. Returns `true` if loaded. |
| `savePersisted` | `Future<void> savePersisted({BuiLayoutPersistence? persistence})` | Immediately flushes `controller.document` (stamped with `options.persistVersion`) to storage. |
| `reset` | `Future<void> reset()` | Clears persisted storage and resets the workspace to `options.defaultLayout`. |
