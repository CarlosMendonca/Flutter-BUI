---
title: "Efficient Frontier"
weight: 61
description: "Every portfolio you could build from your assets, with the best ones traced as a curve."
---

**Derived Chart · #61** · Family: [Science Charts](../) · Widget: `BuiEfficientFrontier` · **11 runnable examples**

Every portfolio you could build from your assets, with the best ones traced as a curve.

{{< flutter-stage id="chart-stage" route="/chart/efficient-frontier?variant=0" height="460px" title="Efficient Frontier" subtitle="Four assets" >}}

## Overview

Plots long-only simulated portfolios colored by Sharpe ratio alongside the closed-form Markowitz efficient frontier, individual asset squares, the tangency max-Sharpe portfolio, and the Capital Market Line.

Horizontal axis is Risk (σ) in percent; vertical axis is Expected return in percent. Squares mark single assets, tinted dots show Dirichlet-sampled long-only portfolios, the solid curve traces the unconstrained minimum-variance frontier, and the dashed line from (0, r_f) passes through the red Max-Sharpe portfolio.

### Blender Parity Features

- **Interactive crosshair & popovers**: Quadrant-aware Blender tooltips (`BuiTooltipConfig.single` / `multi`) with tabular figures.
- **Zoom, pan & keyboard stepping**: `Ctrl+Wheel` zoom, marquee drag-zoom, `Shift+Drag` pan, double-click reset, and `ArrowLeft`/`ArrowRight` focus stepping.
- **Legend isolation**: Click any legend item to isolate a series; `Ctrl+Click` (`Cmd+Click` on macOS) to toggle individual series.
- **Automatic theme tokens**: Tracks `BuiScope.themeOf(context)` (`BuiThemeData.dark()` / `light()`) and `BuiChartThemeScope` Catppuccin & `d3-scale-chromatic` palettes.

## Interactive Variations (11)

Click **▶ Run** on any variation below to load it directly inside the single interactive stage above without reloading the WebAssembly canvas.

{{< flutter-variant stage="chart-stage" index="01" title="Four assets" subtitle="Random portfolios coloured by Sharpe ratio, the efficient frontier, the capital market line and the max-Sharpe portfolio." route="/chart/efficient-frontier?variant=0" open="true" >}}
Random portfolios coloured by Sharpe ratio, the efficient frontier, the capital market line and the max-Sharpe portfolio.

```dart
BuiEfficientFrontier(returns: [0.06, 0.09, 0.12, 0.15], covariance: cov, riskFree: 0.03)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="02" title="Fewer portfolios" subtitle="300 random portfolios and no risk-free rate." route="/chart/efficient-frontier?variant=1" >}}
300 random portfolios and no risk-free rate.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, portfolios: 300, scheme: BuiChartColorRamp.builtin(BuiChartScheme.blues))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="03" title="5% risk-free rate" subtitle="A higher risk-free rate tilts the capital market line." route="/chart/efficient-frontier?variant=2" >}}
A higher risk-free rate tilts the capital market line.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.05)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="04" title="2000 portfolios" subtitle="A denser cloud in the Reds scheme." route="/chart/efficient-frontier?variant=3" >}}
A denser cloud in the Reds scheme.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, portfolios: 2000, riskFree: 0.03, scheme: BuiChartColorRamp.builtin(BuiChartScheme.reds))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="05" title="Legend on the right" subtitle="Series names in a side legend." route="/chart/efficient-frontier?variant=4" >}}
Series names in a side legend.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, legend: BuiLegendConfig.list(placement: BuiLegendPlacement.right))
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="06" title="No legend" subtitle="Legend hidden." route="/chart/efficient-frontier?variant=5" >}}
Legend hidden.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, legend: BuiLegendConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="07" title="No tooltip" subtitle="Tooltip hidden." route="/chart/efficient-frontier?variant=6" >}}
Tooltip hidden.

```dart
BuiEfficientFrontier(returns: returns, covariance: cov, riskFree: 0.03, tooltip: BuiTooltipConfig.hidden())
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="08" title="Uncorrelated pair" subtitle="Two assets with zero correlation." route="/chart/efficient-frontier?variant=7" >}}
Two assets with zero correlation.

```dart
BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(0.0), riskFree: 0.03)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="09" title="Highly correlated pair" subtitle="A 0.9 correlation leaves little diversification benefit." route="/chart/efficient-frontier?variant=8" >}}
A 0.9 correlation leaves little diversification benefit.

```dart
BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(0.9), riskFree: 0.03)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="10" title="Negatively correlated pair" subtitle="A -0.8 correlation pulls the frontier sharply left." route="/chart/efficient-frontier?variant=9" >}}
A -0.8 correlation pulls the frontier sharply left.

```dart
BuiEfficientFrontier(returns: [0.06, 0.15], covariance: pair(-0.8), riskFree: 0.03)
```
{{< /flutter-variant >}}

{{< flutter-variant stage="chart-stage" index="11" title="Equal returns" subtitle="Four assets with the same expected return differ only in risk." route="/chart/efficient-frontier?variant=10" >}}
Four assets with the same expected return differ only in risk.

```dart
BuiEfficientFrontier(returns: [0.08, 0.08, 0.08, 0.08], covariance: cov)
```
{{< /flutter-variant >}}

## API Reference (`BuiEfficientFrontier`)

Shared styling, scaffolding, legend, and tooltip primitives are documented under [BuiChartThemeScope](../../primitives/bui-chart-theme-scope/), [BuiCartesianChartScaffold](../../primitives/bui-cartesian-chart-scaffold/), [BuiChartLegend](../../primitives/bui-chart-legend/), and [BuiChartCrosshairAndTooltipOverlay](../../primitives/bui-chart-crosshair-and-tooltip-overlay/).

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `returns` | `List<double>` | *required* | Configures returns. |
| `covariance` | `List<List<double>>` | *required* | Configures covariance. |
| `riskFree` | `double` | `0.0` | Configures risk free. |
| `portfolios` | `int` | `2000` | Configures portfolios. |
| `scheme` | `BuiChartColorRamp` | `const BuiChartColorRamp.builtin(BuiChartScheme.blueYellowRed)` | Built-in theme gradient scheme (`BuiChartScheme`) or color ramp mapped across values. |
| `assetNames` | `List<String>?` | `null` | Configures asset names. |
| `seed` | `int` | `0` | Configures seed. |
| `legend` | `BuiLegendConfig` | `const BuiLegendConfig.list()` | Interactive legend layout (`list`, `table`, or `hidden`), placement, and summary calcs. |
| `tooltip` | `BuiTooltipConfig` | `const BuiTooltipConfig.single()` | Crosshair and popover tooltip behavior (`single`, `multi`, sorting, and sizing). |
| `controller` | `BuiChartInteractionController?` | `null` | Optional external `BuiChartInteractionController` for synchronized hover, zoom, and legend state. |
| `semanticLabel` | `String` | `'Efficient Frontier'` | Accessible label announced to screen readers via Flutter `Semantics`. |

## Design Guidance

### When to Use

- You are choosing weights for three to a dozen assets and want to see how much diversification buys.
- You want to show that a current mix sits inside the curve where the same return is available for less risk.
- You are comparing how changing an expected return or correlation assumption shifts the frontier.
- You want a feel for the shape of the risk-return opportunity rather than a single number.

### When to Avoid

- Expected returns are noisy guesses with false confidence—the optimiser loads heavily onto optimistic inputs.
- You require a strictly constrained long-only frontier without shorting on the curve.
- You have hundreds of assets where covariance inversion becomes ill-conditioned and crowded.
- Your definition of risk is drawdown or tail risk rather than variance.

## Reading & Practical Tips

- Find the leftmost point of the frontier: the global minimum-variance portfolio.
- Look at the squares: single assets far right of the curve carry uncompensated idiosyncratic risk.
- Follow the dashed Capital Market Line to the red tangency dot for the highest Sharpe ratio.
- Hover any cloud point to read its risk, expected return, and Sharpe ratio.
- Keep returns, covariance, and riskFree in identical period units (e.g. annualised).
- Remember the closed-form curve allows negative weights while the random cloud is long-only.
- Ensure the covariance matrix is symmetric and positive-definite.

## Related Charts

- [XY Chart](../../core/xy-chart/): When you only want a scatter of risk against return without the frontier.
- [Control Chart](../../quality/control-chart/): When risk is a process drifting out of limits rather than an asset mix.
- [Waterfall](../../category/waterfall/): When explaining how a portfolio return was built up contribution by contribution.

