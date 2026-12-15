---
title: BuiNumberField
weight: 1
description: "BuiNumberField ports Blender's theme.num numeric button."
---

`BuiNumberField` ports Blender's `theme.num` numeric button. Drag horizontally to scrub continuously (with `Shift` `0.05x` precision and `Ctrl` snapping), click the `<` / `>` hover step arrows, or click to enter inline edit mode powered by `BuiExprEvaluator` (`360° / 2`, `sqrt(2) * 10`, `pi`).

## Blender Interaction Parity

- Supports vertical multi-field drag sweeping across stacked `BuiNumberField` controls via `BuiPointerSweepArena`.
- Supports hover-first `Ctrl+C`, `Ctrl+V` (evaluating pasted expressions), `Backspace` (reset to `defaultValue`), `-` (negate), and `Ctrl+Wheel`.
- Separates `softMin`/`softMax` (drag clamping) from `min`/`max` (typed clamping) just like Blender RNA properties.

## Variations

### Scrub & Inline Math

Drag horizontally to scrub camera focal length or click to evaluate expressions such as `35 * 2`.

{{< flutter-preview route="/numbers/bui-number-field/basic" height="220px" title="BuiNumberField — Scrub & Inline Math" mode="auto" >}}
```dart
BuiNumberField(
  label: 'Focal Length',
  value: focalLength,
  min: 1.0,
  max: 5000.0,
  step: 1.0,
  precision: 1,
  suffix: ' mm',
  defaultValue: 50.0,
  onChanged: (double v) => setState(() => focalLength = v),
);
```
{{< /flutter-preview >}}

### Soft vs Hard Bounds

Scrubbing clamps cleanly at `softMax: 10.0`, while inline typing accepts values up to hard `max: 500.0`.

{{< flutter-preview route="/numbers/bui-number-field/soft-range" height="200px" title="BuiNumberField — Soft vs Hard Bounds" mode="click" >}}
```dart
BuiNumberField(
  label: 'Emission Strength',
  value: strength,
  min: 0.0,
  max: 500.0,
  softMin: 0.0,
  softMax: 10.0,
  step: 0.25,
  defaultValue: 1.0,
  onChanged: (double v) => setState(() => strength = v),
);
```
{{< /flutter-preview >}}

### Integer Steps & Units

Enable `isInt: true` with unit suffixes (`px`, `fps`) inside an aligned `BuiColumn`.

{{< flutter-preview route="/numbers/bui-number-field/integer-units" height="220px" title="BuiNumberField — Integer Steps & Units" mode="click" >}}
```dart
BuiColumn(
  align: true,
  children: <Widget>[
    BuiNumberField(label: 'Resolution X', value: resX, min: 64, max: 16384, isInt: true, suffix: ' px', onChanged: onResX),
    BuiNumberField(label: 'Resolution Y', value: resY, min: 64, max: 16384, isInt: true, suffix: ' px', onChanged: onResY),
  ],
);
```
{{< /flutter-preview >}}

## API Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `label` | `String` | `''` | Left-aligned property name inside the numeric field. |
| `value` | `double` | **required** | Current numeric value. |
| `onChanged` | `ValueChanged<double>?` | `null` | Called as the user scrubs, steps, or commits an inline edit. |
| `min` | `double` | `-double.infinity` | Hard lower bound enforced on typed edits and scrubbing. |
| `max` | `double` | `double.infinity` | Hard upper bound enforced on typed edits and scrubbing. |
| `softMin` | `double?` | `null` | Optional drag-scrubbing lower bound (typed edits may exceed down to `min`). |
| `softMax` | `double?` | `null` | Optional drag-scrubbing upper bound (typed edits may exceed up to `max`). |
| `step` | `double` | `1.0` | Increment used by `<` / `>` step arrows and `Ctrl+Wheel`. |
| `precision` | `int` | `3` | Decimal places shown when `isInt` is `false`. |
| `isInt` | `bool` | `false` | Rounds values and hides decimal digits for integer properties. |
| `suffix` | `String` | `''` | Unit suffix displayed after the formatted number (e.g. `' mm'`, `'%'`). |
| `defaultValue` | `double?` | `null` | Target value restored on hover `Backspace` or right-click Reset. |
| `enabled` | `bool` | `true` | Disables interaction when `false`. |
| `tooltip` | `String?` | `null` | Delayed Blender hover tooltip text. |
| `onAltLinkedDelta` | `ValueChanged<double>?` | `null` | Receives incremental delta when `Alt` is held while scrubbing or editing. |
