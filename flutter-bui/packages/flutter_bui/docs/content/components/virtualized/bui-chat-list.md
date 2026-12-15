---
title: BuiChatList
weight: 3
description: "BuiChatList builds on BuiVirtualList(stickyBottom: true) to provide Blender-styled AI assistant transcripts, studio team chats, and massive procedural feeds."
---

`BuiChatList` builds on `BuiVirtualList(stickyBottom: true)` to provide Blender-styled AI assistant transcripts, studio team chats, and massive procedural feeds. It follows incoming and streaming messages automatically while at the bottom, pauses auto-scroll when the user scrolls up to read history, and surfaces a floating *Jump to latest* pill.

## Blender Interaction Parity

- Accepts either typed `List<BuiChatMessage>` (with optional custom `messageBuilder`) OR procedural `itemCount` + `itemBuilder` for 100k–10M message archives.

## Variations

### Streaming Transcript & Jump-to-Latest

Append replies, scroll upward to inspect history, and click the floating *Jump to latest* pill.

{{< flutter-preview route="/virtualized/bui-chat-list/streaming-assistant" height="340px" title="BuiChatList — Streaming Transcript & Jump-to-Latest" mode="auto" >}}
```dart
BuiChatList(
  messages: <BuiChatMessage>[
    const BuiChatMessage(id: '1', sender: 'Artist', content: 'Summarize Cycles settings', isUser: true),
    const BuiChatMessage(id: '2', sender: 'Assistant', badge: 'GPU', isStreaming: true, content: 'Cycles 128 samples, AgX...'),
  ],
  stickyBottom: true,
);
```
{{< /flutter-preview >}}

### Procedural 100k-Message Feed

Supply `itemCount` + `itemBuilder` to virtualize huge telemetry or audit streams with zero upfront list allocation.

{{< flutter-preview route="/virtualized/bui-chat-list/procedural-feed" height="320px" title="BuiChatList — Procedural 100k-Message Feed" mode="click" >}}
```dart
BuiChatList(
  itemCount: 100000,
  stickyBottom: true,
  estimatedItemHeight: 46,
  itemBuilder: (BuildContext context, int index) {
    return BuiBox(child: BuiLabel(text: 'Worker #$index: Tile rendered'));
  },
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `messages` | `List<BuiChatMessage>` | `const <BuiChatMessage>[]` | List of chat messages rendered with Blender's built-in bubble layout. |
| `messageBuilder` | `Widget Function(BuildContext, int, BuiChatMessage)?` | `null` | Optional custom renderer for `BuiChatMessage` items. |
| `itemCount` | `int?` | `null` | Procedural item count overriding `messages.length` for massive feeds. |
| `itemBuilder` | `IndexedWidgetBuilder?` | `null` | Procedural widget builder paired with `itemCount`. |
| `controller` | `BuiVirtualListController?` | `null` | Optional scroll controller. |
| `stickyBottom` | `bool` | `true` | Follows appended/streaming messages automatically when at the bottom. |
| `estimatedItemHeight` | `double` | `68.0` | Initial height estimate per message. |
| `jumpToLatestLabel` | `String` | `'Jump to latest'` | Label shown on the floating return-to-bottom pill when scrolled up. |
| `padding` | `EdgeInsets` | `EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0)` | Inner list padding. |
| `semanticLabel` | `String?` | `null` | Screen-reader region label. |
