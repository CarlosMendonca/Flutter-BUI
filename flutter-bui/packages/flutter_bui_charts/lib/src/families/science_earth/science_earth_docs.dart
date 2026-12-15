// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import '../../core/bui_chart_catalog_models.dart';

/// Complete editorial documentation metadata for all 14 charts in Slice 7
/// (`science_earth`), ported from `BUI/website/src/data/charts/<slug>.ts`.
abstract final class ScienceEarthDocs {
  static const BuiChartDocSpec efficientFrontier = BuiChartDocSpec(
    tagline:
        'Every portfolio you could build from your assets, with the best ones traced as a curve.',
    summary:
        'Plots long-only simulated portfolios colored by Sharpe ratio alongside the closed-form Markowitz efficient frontier, individual asset squares, the tangency max-Sharpe portfolio, and the Capital Market Line.',
    anatomy:
        'Horizontal axis is Risk (σ) in percent; vertical axis is Expected return in percent. Squares mark single assets, tinted dots show Dirichlet-sampled long-only portfolios, the solid curve traces the unconstrained minimum-variance frontier, and the dashed line from (0, r_f) passes through the red Max-Sharpe portfolio.',
    useWhen: <String>[
      'You are choosing weights for three to a dozen assets and want to see how much diversification buys.',
      'You want to show that a current mix sits inside the curve where the same return is available for less risk.',
      'You are comparing how changing an expected return or correlation assumption shifts the frontier.',
      'You want a feel for the shape of the risk-return opportunity rather than a single number.',
    ],
    avoidWhen: <String>[
      'Expected returns are noisy guesses with false confidence—the optimiser loads heavily onto optimistic inputs.',
      'You require a strictly constrained long-only frontier without shorting on the curve.',
      'You have hundreds of assets where covariance inversion becomes ill-conditioned and crowded.',
      'Your definition of risk is drawdown or tail risk rather than variance.',
    ],
    reading: <String>[
      'Find the leftmost point of the frontier: the global minimum-variance portfolio.',
      'Look at the squares: single assets far right of the curve carry uncompensated idiosyncratic risk.',
      'Follow the dashed Capital Market Line to the red tangency dot for the highest Sharpe ratio.',
      'Hover any cloud point to read its risk, expected return, and Sharpe ratio.',
    ],
    tips: <String>[
      'Keep returns, covariance, and riskFree in identical period units (e.g. annualised).',
      'Remember the closed-form curve allows negative weights while the random cloud is long-only.',
      'Ensure the covariance matrix is symmetric and positive-definite.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Portfolio return, risk, and Sharpe ratio',
        formula: 'μ_p = wᵀμ,   σ_p = √(wᵀΣw),   S = (μ_p − r_f) / σ_p',
        note:
            'Weights w sum to 1; off-diagonal entries of Σ drive diversification.',
      ),
      BuiChartMathBlock(
        name: 'Closed-form Markowitz frontier & tangency weights',
        formula:
            'A = 1ᵀΣ⁻¹μ, B = μᵀΣ⁻¹μ, C = 1ᵀΣ⁻¹1, D = BC − A²;  σ²(m) = (Cm² − 2Am + B) / D',
        note:
            'Evaluated at 101 targets from A/C up to 1.2 × max(μ); w_tan ∝ Σ⁻¹(μ − r_f·1).',
      ),
    ],
    story: BuiChartStory(
      who: 'Harry Markowitz',
      year: '1952',
      body:
          'Markowitz framed portfolio selection in 1952 by asking for the maximum expected return at each variance level, revealing the efficient frontier and earning a share of the 1990 Nobel Prize in Economics.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'xy-chart',
        why:
            'When you only want a scatter of risk against return without the frontier.',
      ),
      BuiChartRelatedRef(
        slug: 'control-chart',
        why:
            'When risk is a process drifting out of limits rather than an asset mix.',
      ),
      BuiChartRelatedRef(
        slug: 'waterfall',
        why:
            'When explaining how a portfolio return was built up contribution by contribution.',
      ),
    ],
  );

  static const BuiChartDocSpec phasePortrait = BuiChartDocSpec(
    tagline:
        'The arrows a differential equation draws on the plane, plus the paths that follow them.',
    summary:
        'Samples a 2D autonomous vector field on a uniform grid of normalized direction arrows and integrates forward trajectories from initial states via fourth-order Runge–Kutta.',
    anatomy:
        'Muted uniform-length grid arrows indicate local flow direction (gaps reveal equilibria), while bold colored curves with arrowheads trace RK4 trajectories from each starting coordinate.',
    useWhen: <String>[
      'You have a two-variable autonomous system such as predator–prey, a pendulum, or coupled oscillators.',
      'You are hunting for equilibria, limit cycles, or saddle separatrices across state space.',
      'You are teaching nodes, saddles, and spirals geometrically alongside eigenvalues.',
      'You want to compare how a parameter reshapes global state-space flow.',
    ],
    avoidWhen: <String>[
      'The system has three or more state variables where 2D projections cross ambiguously.',
      'You need exact values at specific timestamps—use a time-series chart instead.',
      'The ODE is stiff and requires implicit variable-step integration.',
      'The velocity field depends explicitly on time t.',
    ],
    reading: <String>[
      'Scan the arrow grid for convergence, rotation, or divergence.',
      'Look for holes in the arrow grid where zero velocity marks candidate equilibria.',
      'Follow bold trajectories: inward spirals mark stable foci, closed loops mark limit cycles.',
      'Compare nearby starts—rapid separation signals a saddle manifold.',
    ],
    tips: <String>[
      'Direction-field arrows are normalized to equal length; do not read speed from arrow length.',
      'Increase duration when slow systems leave stubby trajectories.',
      'Keep the field closure pure and deterministic.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Autonomous planar system',
        formula: 'dx/dt = f(x, y),   dy/dt = g(x, y)',
        note: 'Time-invariant velocity field F(z) = (f, g) on the state plane.',
      ),
      BuiChartMathBlock(
        name: 'Fourth-order Runge–Kutta (RK4)',
        formula: 'z_{n+1} = z_n + (h / 6)(k₁ + 2k₂ + 2k₃ + k₄)',
        note:
            'Integrated with fixed step h (default 0.01) until duration T or padded window exit.',
      ),
    ],
    story: BuiChartStory(
      who: 'Henri Poincaré',
      year: '1881',
      body:
          'Poincaré pioneered qualitative phase-space geometry in the 1880s when celestial mechanics resisted closed-form formulas, studying the topology of trajectories directly.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'quiver',
        why:
            'When arrows come from measured vectors whose magnitude also matters.',
      ),
      BuiChartRelatedRef(
        slug: 'poincare-map',
        why:
            'When reducing a sequence or periodic orbit to lagged return pairs.',
      ),
      BuiChartRelatedRef(
        slug: 'bifurcation',
        why:
            'When sweeping a parameter to watch attractors split or go chaotic.',
      ),
    ],
  );

  static const BuiChartDocSpec poincareMap = BuiChartDocSpec(
    tagline:
        'Each value plotted against the one that follows it, so the sequence draws its own rule.',
    summary:
        'Plots lagged pairs (x_n, x_{n+lag}) from an ordered sequence alongside the y = x identity diagonal and the SD1/SD2 covariance ellipse.',
    anatomy:
        'Horizontal axis shows x_n, vertical axis shows x_{n+lag}. The dashed y = x line marks zero beat-to-beat change, while the tilted ellipse summarizes short-term (SD1) vs long-term (SD2) dispersion.',
    useWhen: <String>[
      'You have an ordered sequence and want to tell steady, periodic, noisy, and chaotic regimes apart.',
      'You are analyzing heart-rate RR intervals or physiological beat-to-beat variability.',
      'You suspect a low-dimensional deterministic return map x_{n+1} = g(x_n).',
      'You want to compare recordings by cloud geometry rather than simple averages.',
    ],
    avoidWhen: <String>[
      'Row order is meaningless—use a Histogram instead.',
      'You need to see when a drift happened over wall-clock time.',
      'Observations are sampled at irregular, non-comparable intervals.',
    ],
    reading: <String>[
      'Points on the dashed diagonal did not change between step n and step n + lag.',
      'A comet stretched along the diagonal indicates strong step-to-step memory.',
      'Two mirrored clusters across the diagonal reveal a period-2 oscillation or ectopic pairs.',
      'Hover any point to inspect its lagged pair and SD1/SD2 spreads.',
    ],
    tips: <String>[
      'Shrink pointSize for long recordings with thousands of intervals.',
      'Try lag > 1 to probe slower periodicities or decorrelation.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Lagged return pairs',
        formula: '(x_n, x_{n+k}),   n = 0, 1, …, N − k − 1',
        note: 'Fixed points sit where x_{n+k} = x_n on the identity diagonal.',
      ),
      BuiChartMathBlock(
        name: 'Poincaré HRV descriptors',
        formula: 'SD1² = ½ Var(x_{n+k} − x_n),   SD2² = ½ Var(x_{n+k} + x_n)',
        note:
            'Cross-diagonal and along-diagonal semi-axes of the covariance ellipse.',
      ),
    ],
    story: BuiChartStory(
      who: 'Henri Poincaré & HRV Cardiology',
      year: '1890',
      body:
          'Adapted from Poincaré surface-of-section return maps into clinical cardiology, where overnight RR-interval return plots reveal arrhythmias and autonomic strain at a glance.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'phase-portrait',
        why:
            'When you have continuous differential equations rather than discrete samples.',
      ),
      BuiChartRelatedRef(
        slug: 'bifurcation',
        why: 'When sweeping a map parameter across regimes.',
      ),
      BuiChartRelatedRef(
        slug: 'xy-chart',
        why:
            'When plotting two distinct variables rather than a lagged self-pair.',
      ),
    ],
  );

  static const BuiChartDocSpec bifurcation = BuiChartDocSpec(
    tagline:
        'Where a repeated rule ends up, plotted for every value of its parameter.',
    summary:
        'Iterates a 1D parameterised map x_{n+1} = f(r, x_n) across a parameter sweep, discarding initial transients and plotting deduplicated long-run attractor states.',
    anatomy:
        'Horizontal axis sweeps the control parameter r; vertical axis plots settled orbit values x after discarding transient iterations. Single lines mark fixed points, forks mark period-doublings, and dense bands mark chaos.',
    useWhen: <String>[
      'You have a discrete-time map with a tunable growth rate, gain, or drive parameter.',
      'You want to pinpoint onset of oscillation, period-doubling cascades, and chaotic bands.',
      'You are searching for periodic stability windows embedded inside chaos.',
      'You are teaching nonlinear dynamics and universality.',
    ],
    avoidWhen: <String>[
      'Your system is continuous-time and has not been reduced to a Poincaré map.',
      'Evaluating a single map step is computationally expensive.',
      'You need Lyapunov exponents rather than attractor geometry.',
    ],
    reading: <String>[
      'Read from left to right: a single curve indicates a unique stable equilibrium.',
      'Each pitchfork split doubles the oscillation period (2, 4, 8, …).',
      'Shaded vertical fog marks chaotic bands weighted by invariant density.',
      'Clean white stripes inside the fog reveal periodic windows (such as period-3 near r ≈ 3.83).',
    ],
    tips: <String>[
      'Increase transient when orbits near bifurcation thresholds settle slowly.',
      'Raise steps to resolve narrow periodic windows.',
      'Pass parameters in order map(r, x).',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Iterated map & logistic archetype',
        formula: 'x_{n+1} = f(r, x_n) = r · x_n · (1 − x_n)',
        note:
            'Settled for transient steps, then sampled for keep steps and deduplicated.',
      ),
      BuiChartMathBlock(
        name: 'Feigenbaum universality ratio',
        formula: 'δ = lim_{k→∞} (r_k − r_{k−1}) / (r_{k+1} − r_k) ≈ 4.669',
        note:
            'Universal geometric convergence rate of period-doubling cascades.',
      ),
    ],
    story: BuiChartStory(
      who: 'Robert May & Mitchell Feigenbaum',
      year: '1976',
      body:
          'Robert May popularized the logistic bifurcation diagram in 1976 to show how simple ecological models generate chaos, shortly before Feigenbaum discovered its universal scaling constant.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'poincare-map',
        why: 'To inspect the return curve at one fixed parameter value.',
      ),
      BuiChartRelatedRef(
        slug: 'phase-portrait',
        why: 'For continuous two-variable flows at a fixed parameter.',
      ),
      BuiChartRelatedRef(
        slug: 'heatmap',
        why: 'For empirical 2D density data without an analytic map.',
      ),
    ],
  );

  static const BuiChartDocSpec rootLocus = BuiChartDocSpec(
    tagline:
        'The paths the closed-loop poles take across the complex plane as the feedback gain is turned up.',
    summary:
        'Solves D(s) + K·N(s) = 0 across feedback gain K using the Durand–Kerner complex polynomial solver and tracks each closed-loop pole branch across the s-plane.',
    anatomy:
        'Horizontal axis is Real (σ), vertical axis is Imaginary (jω), with a dashed stability line at Re = 0. Red × markers show open-loop poles (K = 0), green ○ rings show open-loop zeros, and colored curves trace each pole branch.',
    useWhen: <String>[
      'You are tuning feedback gain K and need to know where closed-loop poles cross into instability.',
      'You want to see how adding a lead or lag compensator bends pole trajectories.',
      'You want to judge damping and settling speed geometrically on the s-plane.',
      'You are teaching classical feedback control.',
    ],
    avoidWhen: <String>[
      'Your loop is dominated by pure transport delay without a rational Padé approximation.',
      'You are working directly from measured frequency response (use Nyquist or Bode instead).',
      'Polynomial degree exceeds ~20 where coefficient root-finding becomes ill-conditioned.',
    ],
    reading: <String>[
      'Locate open-loop × poles where branches start at K_min, and ○ zeros where finite branches terminate.',
      'Check whether all branches stay strictly left of the Re = 0 vertical axis for stability.',
      'Breakaway points from the real axis mark the transition from overdamped to oscillatory response.',
      'Hover any branch point to read Gain K and its exact complex pole coordinates.',
    ],
    tips: <String>[
      'Pass polynomial coefficients highest power first (e.g. [1, 3, 2] for s² + 3s + 2).',
      'Use a positive lower gain bound (e.g. 0.01) for logarithmic K spacing across decades.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Closed-loop characteristic equation',
        formula: '1 + K · N(s) / D(s) = 0   ⟺   D(s) + K · N(s) = 0',
        note:
            'Poles start at roots of D(s) and approach roots of N(s) or asymptotes as K → ∞.',
      ),
      BuiChartMathBlock(
        name: 'Durand–Kerner simultaneous iteration',
        formula:
            'z_i^{(k+1)} = z_i^{(k)} − p(z_i^{(k)}) / ∏_{j≠i} (z_i^{(k)} − z_j^{(k)})',
        note:
            'Converges cubically for distinct roots; greedy nearest-neighbor matching keeps branches continuous.',
      ),
    ],
    story: BuiChartStory(
      who: 'Walter R. Evans',
      year: '1948',
      body:
          'Walter Evans introduced root-locus analysis in 1948 so aircraft and servo engineers could sketch closed-loop stability across every gain without factoring polynomials by hand.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'smith-chart',
        why: 'Complex-plane RF impedance matching across frequency.',
      ),
      BuiChartRelatedRef(
        slug: 'phase-portrait',
        why: 'Nonlinear state-plane trajectories in time domain.',
      ),
      BuiChartRelatedRef(
        slug: 'oscilloscope',
        why: 'Inspecting the resulting closed-loop step or waveform response.',
      ),
    ],
  );

  static const BuiChartDocSpec quiver = BuiChartDocSpec(
    tagline:
        'A grid of little arrows showing which way a field points and how hard it pushes at each spot.',
    summary:
        'Draws 2D vectors (u, v) anchored at (x, y) with automatic cell-proportional scaling, proportional arrowheads, and 1:1 equal-aspect axes so angles remain true.',
    anatomy:
        'Each arrow starts at (x_i, y_i) and extends to (x_i + k·u_i, y_i + k·v_i). Equal unit scaling preserves true physical direction, while arrow length encodes field magnitude.',
    useWhen: <String>[
      'You have 2D velocity, wind, current, gradient, or electromagnetic field samples.',
      'Both direction and local strength matter—swirls, sources, sinks, and stagnation zones.',
      'Samples lie on a grid or reasonably even spatial scatter.',
    ],
    avoidWhen: <String>[
      'Only scalar magnitude matters—use a Heatmap or Contour plot instead.',
      'Thousands of irregular points overlap into an unreadable haystack.',
      'Horizontal and vertical components do not share comparable physical units.',
    ],
    reading: <String>[
      'Spot the longest arrows first—by default the peak vector spans 90% of one grid cell.',
      'Trace arrows head-to-tail to follow streamlines visually.',
      'Identify vortices (curling rings), sources/sinks, and quiet stagnation pockets.',
      'Hover any arrow tail to read position, components, and magnitude.',
    ],
    tips: <String>[
      'Keep equalAspect enabled whenever true vector angles matter.',
      'Adjust scale by factors of 2 if arrows look either too sparse or overlapping.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Automatic cell-fit scale factor',
        formula: 's = √(R_x · R_y / n),   k = 0.9 · s / max_i √(u_i² + v_i²)',
        note:
            'Scales the strongest vector to 90% of mean grid spacing s; arrowheads cap at 0.3s.',
      ),
    ],
    story: BuiChartStory(
      who: 'Edmond Halley & Fluid Mechanics',
      year: '1686',
      body:
          'Halley drew directional strokes for trade winds in 1686, establishing vector-arrow cartography that evolved into modern fluid and electromagnetic quiver plots.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'phase-portrait',
        why:
            'When vectors come from an ODE and you also want integrated trajectories.',
      ),
      BuiChartRelatedRef(
        slug: 'hodograph',
        why:
            'When plotting the tip of a vector changing with height or time from one origin.',
      ),
      BuiChartRelatedRef(
        slug: 'heatmap',
        why: 'When scalar intensity matters without directional arrows.',
      ),
    ],
  );

  static const BuiChartDocSpec hodograph = BuiChartDocSpec(
    tagline:
        'The tip of a wind vector traced from the ground upward, drawn on rings of speed around calm.',
    summary:
        'Plots vertical wind-vector components (u, v) from a common calm origin over concentric equal-speed rings, tinting each level by altitude.',
    anatomy:
        'Origin (0, 0) represents calm wind; concentric circles mark constant wind speed steps; the connected curve joins levels from ground upward with color encoding height.',
    useWhen: <String>[
      'You have wind or velocity vectors sampled across altitude or time.',
      'Vertical wind shear, veering, and storm helicity are the primary questions.',
      'You want a compact companion beside a Stüve or Tephigram sounding.',
    ],
    avoidWhen: <String>[
      'You need to read exact wind speeds against a linear altitude axis.',
      'Rows are unordered so joining points produces a meaningless tangle.',
      'Vectors are distributed across a 2D map rather than a vertical column (use Quiver).',
    ],
    reading: <String>[
      'Start at the lowest-altitude point and follow the curve upward through the color ramp.',
      'Distance from (0, 0) against the rings gives wind speed; bearing from (0, 0) gives motion direction.',
      'Clockwise curvature indicates veering winds with height; anticlockwise indicates backing.',
      'Hover any level dot for u, v, total speed, and height.',
    ],
    tips: <String>[
      'Convert meteorological "wind from" bearings into (u, v) motion components before plotting.',
      'Keep u and v in identical speed units (knots or m/s).',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Vector speed, azimuth, and ring spacing',
        formula: 's_i = √(u_i² + v_i²),   Δ = nice(s_max / 4),   r_n = n · Δ',
        note:
            'Equal X/Y scaling ensures every speed ring remains a true circle.',
      ),
    ],
    story: BuiChartStory(
      who: 'William Rowan Hamilton',
      year: '1846',
      body:
          'Hamilton coined the term hodograph in 1846 to show that planetary velocity vectors trace a circle under inverse-square gravity; severe-storm meteorologists later made it indispensable for wind-shear analysis.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'quiver',
        why: 'When vectors vary across 2D space rather than along height.',
      ),
      BuiChartRelatedRef(
        slug: 'tephigram',
        why:
            'Thermodynamic partner showing temperature and moisture of the same sounding.',
      ),
      BuiChartRelatedRef(
        slug: 'phase-portrait',
        why: 'State-space trajectories of dynamical equations.',
      ),
    ],
  );

  static const BuiChartDocSpec smithChart = BuiChartDocSpec(
    tagline:
        'Every possible impedance squeezed inside one circle, so matching an antenna becomes a walk instead of an algebra problem.',
    summary:
        'Maps complex load impedances Z = R + jX normalized by Z₀ onto the unit reflection-coefficient disc Γ = (z − 1)/(z + 1) over constant-resistance circles and constant-reactance arcs.',
    anatomy:
        'Center Γ = 0 is a perfect Z₀ match; outer rim |Γ| = 1 is total reflection; horizontal axis is pure resistance (inductive above, capacitive below); optional dashed admittance grid mirrors the impedance circles.',
    useWhen: <String>[
      'You have VNA or simulated impedance sweeps across frequency and want to assess matching.',
      'You are designing L/C/stub matching networks hopping between series impedance and shunt admittance.',
      'You are comparing antennas, filters, or transmission-line loads on a standard RF background.',
    ],
    avoidWhen: <String>[
      'Your audience is unfamiliar with RF engineering—plot return loss (|S₁₁| in dB) versus frequency instead.',
      'Active negative-resistance circuits push |Γ| > 1 outside the passive unit disc.',
    ],
    reading: <String>[
      'Check proximity to the center: closer to Γ = 0 means lower reflection and lower VSWR.',
      'Points above the horizontal axis are inductive (+jX); points below are capacitive (−jX).',
      'Rotating along a lossless transmission line traces a circle centered on Γ = 0.',
      'Hover any point to inspect Z, Re Γ, Im Γ, |Γ|, and VSWR.',
    ],
    tips: <String>[
      'Set impedance to match your actual system Z₀ (50 Ω, 75 Ω, 25 Ω).',
      'Sort sweep rows by frequency so connected segments follow the physical locus.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Bilinear reflection transform & VSWR',
        formula:
            'z = (R + jX)/Z₀,   Γ = (z − 1)/(z + 1),   VSWR = (1 + |Γ|)/(1 − |Γ|)',
        note: 'Maps Re(z) ≥ 0 conformally onto |Γ| ≤ 1.',
      ),
      BuiChartMathBlock(
        name: 'Constant-r circles & constant-x arcs',
        formula:
            'r-circle: center (r/(1+r), 0), radius 1/(1+r);   x-arc: center (1, 1/x), radius 1/|x|',
        note: 'Admittance grid reflects both families through the origin.',
      ),
    ],
    story: BuiChartStory(
      who: 'Phillip H. Smith',
      year: '1939',
      body:
          'Bell Labs engineer Phillip Smith invented the chart in 1939 to turn transmission-line algebra into graphical compass-and-straightedge geometry.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'root-locus',
        why: 'Complex s-plane pole trajectories for feedback loops.',
      ),
      BuiChartRelatedRef(
        slug: 'radiation-pattern',
        why:
            'Directional far-field gain once power leaves the matched feedline.',
      ),
      BuiChartRelatedRef(
        slug: 'eye-diagram',
        why: 'Time-domain signal integrity on high-speed serial links.',
      ),
    ],
  );

  static const BuiChartDocSpec ternary = BuiChartDocSpec(
    tagline:
        'Three parts that add up to a whole, plotted as a point inside a triangle.',
    summary:
        'Normalizes three non-negative components (a, b, c) to unit sum and projects them into an equilateral barycentric simplex with three-way percentage gridlines and interactive group legends.',
    anatomy:
        'Bottom-left corner is 100% A, bottom-right is 100% B, top apex is 100% C. Three families of parallel gridlines mark constant percentage shares.',
    useWhen: <String>[
      'Every observation is a three-part composition, blend, texture, or vote share.',
      'Linear mixing between two end-members matters—mixtures lie on the straight segment joining them.',
      'You want to spot compositional clusters across groups such as soil types, alloys, or regions.',
    ],
    avoidWhen: <String>[
      'You have four or more components—use Parallel Coordinates instead.',
      'Absolute totals matter as much as proportions (normalization discards row sums).',
      'Two components are nearly zero so all points pile into a single corner.',
    ],
    reading: <String>[
      'Points near a corner consist predominantly of that pure component.',
      'Follow the gridline parallel to the side opposite a corner to read that corner share.',
      'Linear streaks indicate binary mixing between two end-members.',
      'Hover any point for exact percentages; click legend items to isolate groups.',
    ],
    tips: <String>[
      'Raw counts work directly—each row is normalized automatically.',
      'Use divisions: 4 or 5 for a calmer 25%/20% grid on small thumbnails.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Simplex normalization & barycentric projection',
        formula:
            '(â, b̂, ĉ) = (a, b, c)/(a+b+c),   x = x₀ + s(b̂ + ½ĉ),   y = y₀ − s(√3/2)ĉ',
        note:
            'Maps â + b̂ + ĉ = 1 isometrically onto an equilateral triangle of side s.',
      ),
    ],
    story: BuiChartStory(
      who: 'J. Willard Gibbs & Soil Science',
      year: '1876',
      body:
          'Gibbs and Maxwell used barycentric triangles for thermodynamics and colorimetry in the 19th century before USDA soil scientists made the sand-silt-clay triangle a global field standard.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'ternary-contour',
        why:
            'Continuous response surface and contours across the entire simplex.',
      ),
      BuiChartRelatedRef(
        slug: 'piper',
        why:
            'Paired cation/anion ternary triangles plus a central hydrochemical diamond.',
      ),
      BuiChartRelatedRef(
        slug: 'waffle',
        why: 'Showing parts of a single whole without multi-sample comparison.',
      ),
    ],
  );

  static const BuiChartDocSpec ternaryContour = BuiChartDocSpec(
    tagline:
        'A colour map and contour lines over every possible three-part mixture, for a property you can compute but not afford to measure everywhere.',
    summary:
        'Evaluates a response function f(a, b, c) over a subdivided simplex lattice, shading n² micro-triangles via a scientific palette and tracing isolines by marching triangles.',
    anatomy:
        'Equilateral ternary simplex tiled into n² shaded triangular cells, overlaid with L equal-value contour lines, 10% composition rules, and a right-hand colorbar.',
    useWhen: <String>[
      'You have a thermodynamic, mixture-regression, or phase-diagram formula f(a, b, c).',
      'You want to locate optima, ridges, cliffs, or specification regions across all blends.',
      'You are designing three-component alloys, concretes, or chemical formulations.',
    ],
    avoidWhen: <String>[
      'You only have a few noisy lab points without a defensible surface model—use Ternary scatter.',
      'More than three components vary simultaneously.',
    ],
    reading: <String>[
      'Check the colorbar on the right to see the numeric range from low to high.',
      'Closely packed contour lines indicate a steep gradient; wide spacing indicates a flat plateau.',
      'Check pure-component values at the three corners first to sanity-check the model.',
      'Hover any triangular cell to read its evaluated surface value.',
    ],
    tips: <String>[
      'Guard log(0) or 0/0 at simplex boundaries where a, b, or c equals 0.',
      'Increase resolution (e.g. 60–80) for sharply curved surfaces.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Simplex lattice & marching-triangles isolines',
        formula:
            '(a, b, c) = (1 − (i+j)/n, j/n, i/n);   ℓ_k = f_min + k/(L+1)·(f_max − f_min)',
        note:
            'Linear edge interpolation connects opposite-signed triangle edge crossings.',
      ),
    ],
    story: BuiChartStory(
      who: 'Metallurgical Phase Diagrams',
      year: '1894',
      body:
          'Ternary liquidus and free-energy contour diagrams transformed alloy metallurgy in the late 1890s by mapping melting points across every three-metal blend.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'ternary',
        why: 'Plotting discrete measured mixture samples on the same triangle.',
      ),
      BuiChartRelatedRef(slug: 'heatmap', why: 'Rectangular 2D scalar fields.'),
      BuiChartRelatedRef(
        slug: 'stuve',
        why: 'Another domain chart built over a physical coordinate grid.',
      ),
    ],
  );

  static const BuiChartDocSpec piper = BuiChartDocSpec(
    tagline:
        'Six ions, three plots and one diamond: the fingerprint of a water sample, and a map of what it has mixed with.',
    summary:
        'Projects six major groundwater ions (Ca²⁺, Mg²⁺, Na⁺+K⁺ and HCO₃⁻, SO₄²⁻, Cl⁻ in meq/L) simultaneously onto a cation triangle, an anion triangle, and a central hydrochemical facies diamond.',
    anatomy:
        'Bottom-left ternary shows cation charge shares; bottom-right ternary shows anion charge shares; upper 45°-rotated diamond plots alkali share vs strong-acid share so freshwater, marine, gypsum, and alkali facies separate into four quadrants.',
    useWhen: <String>[
      'You have major-ion water chemistry analyses in charge-equivalent units (meq/L).',
      'You want to classify aquifer hydrochemical facies or detect seawater/brine mixing lines.',
      'You are tracking seasonal or flow-path evolution across monitoring wells.',
    ],
    avoidWhen: <String>[
      'Total dissolved solids (salinity magnitude) is the main story—Piper normalizes totals.',
      'Concentrations are still in raw mg/L and have not been divided by equivalent weights.',
      'Trace metals or nutrients rather than the six major ions drive the analysis.',
    ],
    reading: <String>[
      'Check cation dominance on the bottom-left and anion dominance on the bottom-right.',
      'Read overall water type in the diamond: bottom = Ca-HCO₃ fresh, top = Na-Cl brine, left = Ca-SO₄/Cl.',
      'Collinear points across all three panels indicate conservative two-endmember mixing.',
      'Hover any dot to highlight all three projections of that sample and inspect all six ion shares.',
    ],
    tips: <String>[
      'Convert mg/L to meq/L using equivalent weights (Ca 20.04, Mg 12.15, Na 22.99, HCO₃ 61.02, SO₄ 48.03, Cl 35.45).',
      'Combine Na⁺ + K⁺ and HCO₃⁻ + CO₃²⁻ before passing values.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Charge normalization & diamond projection',
        formula:
            'u = Na / (Ca+Mg+Na),  v = (SO₄+Cl) / (HCO₃+SO₄+Cl);  x = x₀ + ½s(u−v),  y = y₀ − (√3/2)s(u+v)',
        note:
            'Projects cation and anion ternary coordinates along parallel grid rays into the central diamond.',
      ),
    ],
    story: BuiChartStory(
      who: 'Arthur M. Piper (USGS)',
      year: '1944',
      body:
          'USGS hydrogeologist Arthur Piper published the trilinear diagram in 1944, giving groundwater scientists a geometric fingerprint where Conservative mixing plots as straight lines.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'ternary',
        why: 'Single three-component simplex used for each lower triangle.',
      ),
      BuiChartRelatedRef(
        slug: 'stuve',
        why:
            'Atmospheric counterpart embedding physical laws in chart coordinates.',
      ),
      BuiChartRelatedRef(
        slug: 'choropleth',
        why: 'Mapping spatial distribution of aquifer metrics across regions.',
      ),
    ],
  );

  static const BuiChartDocSpec stuve = BuiChartDocSpec(
    tagline:
        'A weather balloon’s temperature and dew point against pressure, on a grid where dry air rises along straight lines.',
    summary:
        'Plots vertical atmospheric soundings (pressure, temperature, dew point) on (T, −p^0.2857) coordinates over isobars, isotherms, straight dry adiabats, curved moist pseudo-adiabats, and saturation mixing-ratio lines.',
    anatomy:
        'Horizontal axis is temperature (°C); vertical axis is pressure p^κ from 1050 to 100 hPa. Red profile is environmental temperature, green profile is dew point, overlaid on thermodynamic reference lines.',
    useWhen: <String>[
      'You have radiosonde or model soundings and want to judge atmospheric stability, inversions, and cloud base.',
      'You want straight dry adiabats and horizontal isobars for clear teaching and parcel tracing.',
      'You are comparing boundary-layer mixing depth and convective lids.',
    ],
    avoidWhen: <String>[
      'You need enclosed parcel loop areas to equal exact CAPE/CIN energy—use Tephigram instead.',
      'You want wind speed and shear—pair with a Hodograph.',
    ],
    reading: <String>[
      'Where red temperature and green dew point converge, relative humidity nears 100% (cloud layers).',
      'Compare environmental lapse rate with dry adiabats: steeper cooling is absolutely unstable; warming upward is an inversion lid.',
      'Follow the surface dry adiabat to the surface dew-point mixing-ratio line to locate LCL cloud base.',
      'Hover any pressure level to read Temperature, Dew point, Mixing ratio, and θ.',
    ],
    tips: <String>[
      'Supply pressure in hPa and temperatures in °C.',
      'Narrow pressureRange (e.g. 1050–500 hPa) to inspect boundary-layer inversions in detail.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Poisson potential temperature & Stüve coordinates',
        formula:
            'θ = (T + 273.15)(1000 / p)^0.2857,   x = T_C,   y = −p^0.2857',
        note: 'Constant-θ dry adiabats are exact straight lines on (T, p^κ).',
      ),
      BuiChartMathBlock(
        name: 'Bolton saturation vapour pressure & mixing ratio',
        formula:
            'e_s(T) = 6.112 · exp(17.67T / (T + 243.5)),   w_s = 0.622 · e_s / (p − e_s)',
        note:
            'Used for mixing-ratio lines and midpoint integration of saturated adiabats.',
      ),
    ],
    story: BuiChartStory(
      who: 'Georg Stüve',
      year: '1927',
      body:
          'German meteorologist Georg Stüve introduced the p^0.286 coordinate in 1927 so forecasters could plot dry adiabatic parcel ascents with a straightedge.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'tephigram',
        why:
            'Equal-area thermodynamic diagram where loop area equals CAPE/CIN energy.',
      ),
      BuiChartRelatedRef(
        slug: 'hodograph',
        why: 'Companion wind-shear profile for the same sounding.',
      ),
      BuiChartRelatedRef(
        slug: 'ternary-contour',
        why: 'Physical contour surfaces on custom scientific coordinates.',
      ),
    ],
  );

  static const BuiChartDocSpec tephigram = BuiChartDocSpec(
    tagline:
        'A sounding on a grid of temperature against entropy, where equal areas stand for equal energy.',
    summary:
        'Plots atmospheric soundings on 45°-rotated (T, ln θ) temperature–entropy coordinates with isotropic scaling so enclosed parcel loops directly represent convective energy (CAPE/CIN).',
    anatomy:
        'Isotherms slope up-right (+45°), dry adiabats slope up-left (−45°) at right angles, gently curved isobars run nearly horizontal, and red/green curves trace environmental temperature and dew point.',
    useWhen: <String>[
      'You want enclosed areas between a lifted parcel and environment to be strictly proportional to energy (CAPE and CIN).',
      'You work in meteorology or atmospheric physics teaching thermodynamic work cycles.',
      'You want dry adiabats, moist adiabats, and mixing-ratio lines on an orthogonal T–ln θ grid.',
    ],
    avoidWhen: <String>[
      'You prefer horizontal straight isotherms and vertical T axes—use Stüve instead.',
      'You want wind vectors—place a Hodograph alongside.',
    ],
    reading: <String>[
      'Small separation between red temperature and green dew point indicates moist/cloud layers.',
      'Lift a surface parcel up the dry adiabat (−45°) until it meets the surface mixing-ratio line (LCL), then follow the moist adiabat.',
      'Regions where the parcel curve lies warmer (rightward) than the red environment curve represent positive CAPE.',
      'Hover any pressure level to read T, Td, w_s, and θ.',
    ],
    tips: <String>[
      'Widen temperatureRange (e.g. −60 to 20 °C) for polar or high-tropopause winter soundings.',
      'Both axes share an identical pixel scale so geometric area preserves ∮ T ds.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Rotated temperature–entropy coordinates',
        formula:
            'a = T_K,  b = 273.15 · ln θ;   x = (a + b)/√2,   y = (b − a)/√2',
        note:
            'Orthogonal 45° rotation keeps isotherms ⊥ dry adiabats and preserves area ∮ T d(ln θ).',
      ),
    ],
    story: BuiChartStory(
      who: 'Sir Napier Shaw',
      year: '1915',
      body:
          'British meteorologist Napier Shaw developed the T-φ-gram in 1915 for the UK Met Office so forecasters could read convective storm energy directly from shaded diagram area.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'stuve',
        why: 'Simpler straight-isobar / straight-adiabat sounding diagram.',
      ),
      BuiChartRelatedRef(
        slug: 'hodograph',
        why:
            'Wind-shear companion determining storm organization alongside CAPE.',
      ),
      BuiChartRelatedRef(
        slug: 'ternary-contour',
        why: 'Thermodynamic surfaces over compositional space.',
      ),
    ],
  );

  static const BuiChartDocSpec choropleth = BuiChartDocSpec(
    tagline:
        'A map with each region filled in a colour that stands for its value.',
    summary:
        'Joins numeric values to named multi-ring region polygons under Equirectangular, Mercator, or Plane projections, shading matched regions via a scientific palette and marking missing regions neutrally.',
    anatomy:
        'Uniform-aspect projected polygon map on the left with crisp region borders, neutral fill for unmatched/NaN regions, hover tooltips, wheel/drag zoom, and an optional vertical colorbar on the right.',
    useWhen: <String>[
      'You have normalized rates, percentages, or indices per geographic or schematic region.',
      'Spatial clusters, regional gradients, or missing-reporting gaps are the central story.',
      'You want tile maps (US states), hex-district grids, or world projections with zero external GIS dependencies.',
    ],
    avoidWhen: <String>[
      'Values are unnormalized raw counts that merely mirror population size.',
      'Exact rank comparison matters more than geography—use a Lollipop or Bar chart.',
    ],
    reading: <String>[
      'Check the colorbar endpoints first to orient low vs high tones.',
      'Scan neighboring regions for spatial gradients or sharp border discontinuities.',
      'Grey cells denote missing data ("No data"), never zero.',
      'Hover any polygon to read its exact region name and formatted value.',
    ],
    tips: <String>[
      'Normalize counts into per-capita rates or percentages before mapping.',
      'Pass an explicit range (e.g. (-10, 10) or (0, 100)) when comparing maps or centering diverging schemes.',
    ],
    math: <BuiChartMathBlock>[
      BuiChartMathBlock(
        name: 'Mercator projection & aspect-preserving fit',
        formula:
            'y′ = ln tan(π/4 + φ/2),  φ ∈ [−85°, 85°];   k = min(W/Δx, H/Δy)',
        note:
            'Equirectangular and Plane keep (x, y) linear; single scale k preserves polygon proportions.',
      ),
    ],
    story: BuiChartStory(
      who: 'Baron Charles Dupin',
      year: '1826',
      body:
          'French engineer Charles Dupin shaded French departments by literacy rate in 1826, creating the first thematic statistical map.',
    ),
    related: <BuiChartRelatedRef>[
      BuiChartRelatedRef(
        slug: 'heatmap',
        why:
            'When two dimensions form a regular Cartesian matrix rather than polygons.',
      ),
      BuiChartRelatedRef(
        slug: 'mekko',
        why:
            'When region weight and internal breakdown matter more than map shape.',
      ),
      BuiChartRelatedRef(
        slug: 'waffle',
        why: 'Unit-count proportions without geographic distortion.',
      ),
    ],
  );
}
