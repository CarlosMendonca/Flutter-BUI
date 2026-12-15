---
title: BuiTextArea
weight: 4
description: "BuiTextArea renders a scrollable multi-line theme.textfield editor with coalesced BuiUndoStack history and optional rich-text span highlighting."
---

`BuiTextArea` renders a multi-line `theme.textfield` container sized by `rows`, supporting editable notes/scripts with coalesced `BuiUndoStack` history as well as `readOnly: true` rich `TextSpan` display for color-coded console or shader compiler logs.

## Blender Interaction Parity

- Toggle soft line wrapping via `wordWrap`.
- Automatically integrates with Blender's `InterVariable` metrics and theme selection color.

## Variations

### Multi-Line Editor

Editable multi-line scene notes with live line and character readout.

{{< flutter-preview route="/text/bui-text-area/editable-script" height="250px" title="BuiTextArea — Multi-Line Editor" mode="auto" >}}
```dart
BuiTextArea(
  value: notes,
  rows: 5,
  placeholder: 'Write scene notes…',
  onChanged: (String v) => setState(() => notes = v),
);
```
{{< /flutter-preview >}}

### Read-Only Rich Log Spans

Pass `readOnly: true` with styled `spans` for color-coded Cycles/console output.

{{< flutter-preview route="/text/bui-text-area/readonly-spans" height="230px" title="BuiTextArea — Read-Only Rich Log Spans" mode="click" >}}
```dart
const BuiTextArea(
  readOnly: true,
  rows: 5,
  spans: <TextSpan>[
    TextSpan(text: '[INFO] ', style: TextStyle(color: Color(0xFF5E8FD6), fontWeight: FontWeight.w600)),
    TextSpan(text: 'Cycles initialized on GPU device #0\n'),
    TextSpan(text: '[DONE] ', style: TextStyle(color: Color(0xFF2E8B57), fontWeight: FontWeight.w600)),
    TextSpan(text: 'Frame 0042 rendered in 00:01.84'),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `value` | `String` | `''` | Initial or controlled multi-line text content. |
| `rows` | `int` | `4` | Visible line count determining the viewport height. |
| `placeholder` | `String` | `''` | Hint text rendered when empty. |
| `readOnly` | `bool` | `false` | Disables typing and enables rich `spans` rendering. |
| `wordWrap` | `bool` | `true` | Wraps long lines within the box width when `true`. |
| `spans` | `List<TextSpan>?` | `null` | Optional styled text spans rendered when `readOnly` is `true`. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `onChanged` | `ValueChanged<String>?` | `null` | Called as text changes in editable mode. |
| `tooltip` | `String?` | `null` | Hover tooltip text. |
