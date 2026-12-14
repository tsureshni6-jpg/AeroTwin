# Login-page-5 — Matte Plum Kinetic Portal

A self-contained, zero-green split-screen authentication UI featuring an unbroken `580ms` GPU diagonal curtain sweep between **Sign In** and **Create Account**, paired with **Matte Plum (`#6A528F`)** and **Warm Off-White (`#FAF8F5`)**.

## Highlights

- **Compositor-Only Diagonal Sweep (`580ms`):** A `200%`-width `skewX(9deg)` curtain translates smoothly on the GPU (`translate3d`) without mid-sweep velocity pauses, `filter: blur`, or forced reflows, swapping `data-mode` and `inert` invisibly at `275ms` while `isSwitching` guards against rapid-click desync.
- **Unified Matte Editorial Palette:** `#FAF8F5` Warm Off-White backdrop, `#FFFFFF` card, soft recessed `#F8F7FA` inputs, `#141218` ink, `#6A528F` Plum (`#775E9F` → `#543F78` curtain depth), and isolated `#DC2626` / `#B91C1C` missing-field errors.
- **Typography & Micro-Interactions:** `Bricolage Grotesque` display titles paired with `Archivo` controls, `ACCESS · 01` / `ACCESS · 02` editorial curtain framing, `Google` & `GitHub` quick-action buttons, directional arrow glides on hover, and honest `"Demo preview"` notices.
- **Accessible & Responsive:** Post-interaction validation (never firing on untouched mode switches), `required` Sign In / `minlength="8"` Sign Up, static SVG password visibility toggles (`aria-pressed`), `align-content: start` on short/mobile screens (`< 768px` / `<= 700px` height), a synced `560ms` WAAPI mobile wipe, and a strict `0.01ms` `prefers-reduced-motion: reduce` mode.

## Files Included

- `index.html` — Complete standalone portal.

