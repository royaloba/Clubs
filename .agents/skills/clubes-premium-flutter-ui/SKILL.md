---
name: clubes-premium-flutter-ui
description: Premium 2026 Flutter UI craft standard for Clubes. Enforces tactile surface hierarchy, crisp dark/light contrast, asymmetric leaf geometry, motion choreography, bundled raster art decoding, and budget-Android GPU safety (Mali-4xx / Redmi 13C).
---

# Clubes Premium Flutter UI Design System

Use this skill whenever designing, polishing, or refactoring any screen or widget in Clubes.

## 1. Visual Architecture & Surface Hierarchy

Build depth through **tonal surface steps and 1 px hairline borders**, never heavy muddy drop shadows or glass blurs.

- **Light Mode (Warm Studio Paper)**
  - Canvas (`bg`): `#F7F8FC` — soft off-white so pure-white cards pop effortlessly.
  - Elevated Card (`card` / `surface`): `#FFFFFF` with `1px` crisp border (`#E4E7F4`) and a feather-light single ambient shadow (`BoxShadow(color: Color(0x0A10142E), blurRadius: 16, offset: Offset(0, 4))`).
  - Subtle Tinted Container (`surfaceAlt`): `#EFF1FA` for chips, icon wells, and secondary bands.
- **Dark Mode (Deep Editorial Indigo-Slate)**
  - Canvas (`bg`): `#090A16` — deep low-glare indigo night, never flat `#000000`.
  - Surface (`surface`): `#121428` — navigation bars, sheets, input fills.
  - Elevated Card (`card`): `#191C34` — interactive cards with crisp `1px` top-lit border (`#282D50`) and zero heavy drop shadow.
  - Accent tints in dark mode sit at `14%–18%` alpha with a `30%` alpha hairline border so they glow softly without vibrating.

## 2. Signature Geometry & Brand Discipline

- **Leaf Radius (`C.leaf`)**: Asymmetric `topLeft: 18, topRight: 6, bottomLeft: 6, bottomRight: 18` is the primary card silhouette (`LeafCard`). Pair inner artwork frames with `BorderRadius.circular(14)` so corner tension feels intentional and architectural.
- **Form Inputs**: Use refined rounded rectangles (`BorderRadius.circular(14)` / `C.rMd`), never overly bulbous `999` pills on form text fields or multi-line boxes. Reserve full pills (`999`) for compact tags, filter chips, segmented pills, and primary CTA buttons.
- **Four Tones Only**: Electric Blue (`#1A68FF` / `#4A8BFF`), Vivid Pink (`#FF3B7B`), Solar Amber (`#F59E0B`), and Mint (`#10B981`). Use accent colors as **functional anchors** (primary CTA, active tab indicator, subject badge, live dot), keeping >= 85% of the viewport calm neutral ink and surface.

## 3. Typography & Micro-Hierarchy

- **Display (`Bricolage Grotesque`)**: Bold (`w700`–`w800`), tight tracking (`-0.4` to `-0.8`), tight line height (`1.08`–`1.18`) for screen titles, card headlines, and hero metrics.
- **Body & UI (`Figtree`)**: Clean, legible (`13.5–15px` body, `11.5–12.5px` captions/pills), with `tabularFigures()` on counts, timers, and progress readouts so numbers never jitter.
- **Contrast**: Always maintain `>= 4.5:1` contrast for primary and secondary body copy in both light and dark modes.

## 4. Visual Media & Offline-First Asset Craft

- **Real Bespoke Art Over Empty Boxes**: Starter clubs and key hero headers use bundled high-craft illustrations (`assets/images/...`) rendered via `Image.asset(..., fit: BoxFit.cover, cacheWidth: decodePx)` for instant 0 ms offline rendering.
- **Always Set `cacheWidth`**: Decode thumbnails at `2x` display width (e.g. `cacheWidth: 220` for an `80px` card thumbnail, `cacheWidth: 720` for a banner) so RAM usage stays tiny on 4 GB devices like the Redmi 13C.
- **Hero Continuity**: Link club cover art between `ClubCard` and `ClubDetailScreen` using `Hero(tag: 'club_art_${club.id}')` clipped to matching rounded geometry.

## 5. Tactile Motion & Navigation Polish

- **Signature Curve**: Use `C.ease` (`Cubic(0.2, 0.8, 0.2, 1.0)`) and fast, crisp durations (`180–260ms` for interactive state switches; `320ms` for page reveals).
- **Segmented Pill Navigation**: Bottom navigation and workspace tabs (`Path · Chat · Imagine · Assess`) use crisp `AnimatedContainer` active pills with subtle tinted fills and tactile `HapticFeedback.selectionClick()`.
- **No Spinners**: Use animated skeleton shimmers or purposeful motion (orbital rings, fluid waves) — never default `CircularProgressIndicator`.

## 6. Hard Performance Guardrails (Redmi 13C / Mali-4xx)

- **ZERO `BackdropFilter`** (too expensive on Mali GPUs; use translucent/solid tonal surfaces + crisp `1px` borders instead).
- **ZERO `InkSparkle`** (`InkRipple.splashFactory` only).
- Wrap custom painted cards that host `ListTile` / `InkWell` in `Material(type: MaterialType.transparency)` to keep ink ripples clipped and avoid Flutter 3.50 ancestor assertions.
- Keep touch targets at least `44x44dp` (ideally `48x48dp`) on all buttons, icon actions, and chips.
