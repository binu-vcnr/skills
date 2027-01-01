---
name: vcnr-frontend-design
description: VCNR's visual design rules for every web and mobile screen, in every project and on any stack (any web framework or styling approach, cross-platform or native mobile). Read BEFORE designing, styling or restyling any page, component, theme, landing page, dashboard or app screen. Covers a unique per-product design identity (never the generic AI look), design tokens, fluid type and space (clamp() on the web, scalable text on mobile), truly responsive and intrinsic layouts from 320 px to 2560 px, filling desktop width, a strict 4 px spacing grid with pixel-level uniformity, typography, colour in OKLCH with light and dark themes, purposeful motion, accessibility (WCAG 2.2 AA), the modern mobile app pattern (header band, raised hero card, floating tab bar, icon tiles and info rows, bundled fonts, one SVG icon set, no emoji) and the screenshot checks that prove it.
---

# VCNR frontend design

Every VCNR product must look like itself: designed, vibrant, fluid and alive,
never like a default template. These rules are acceptance criteria on any stack.
Engineering rules for the same screens (data, state, bundles) are in
`vcnr-frontend-engineering`; the 14 platform standards are in
`vcnr-engineering-standards`. A project's own CLAUDE.md or project skill names
the framework, styling approach and component library, and wins where it differs.

## 1. A unique identity per product, never the generic look

Before the first screen of a product (or a restyle), write a short **design
brief** in the repo (e.g. `docs/design/DESIGN-LANGUAGE.md`): audience, mood in
three words, one reference outside software (a magazine, a transit system, a
textile), the signature element, and the token set below. Every screen then
follows it.

**Banned, because they are what generated UIs default to:**
- Indigo, violet or purple-to-pink gradients on white; a stock "blue-500 primary".
- Inter, Roboto, Arial or the system face as the display face; one font for everything.
- Centred hero + three feature cards + logo strip + testimonial grid layouts.
- Every surface a white, heavily rounded, lightly shadowed, bordered card on a grey page.
- Glassmorphism or blurred blobs used as decoration with no meaning.
- Emoji as icons; a random mix of icon sets; icons at arbitrary sizes.
- Grey-on-grey text, washed-out pastels everywhere, or a dark mode that is just
  the light mode inverted.
- Placeholder copy ("Lorem", "Welcome to Dashboard", "Unlock your potential").

**Required instead:**
- **A signature element** used consistently: e.g. a distinctive header band, a
  shape language (notched corners, ribbons, tabs), a data-ink style for charts,
  or an illustration system. One per product, not a collage.
- **A deliberate type pairing:** a characterful display face (headings, numbers)
  and a highly legible text face, both self-hosted or bundled, with Indian-script
  fallbacks (Noto Sans Devanagari, Kannada, Tamil...) where the product ships them.
- **A named palette** with a dominant brand hue, a contrasting accent, and
  semantic colours (success, warning, danger, info) tuned to the palette, not
  the default values of a CSS framework or component library.
- **Hierarchy through scale and weight**, not through boxes: fewer borders, more
  rhythm, real contrast between a page title, a section and body text.
- **Vibrant and interactive:** colour-rich headers, meaningful illustration or
  data visuals, animated state changes. A screen that looks "plain and boring"
  fails review, on web and on mobile alike.

## 2. Tokens are the only source of style

All values come from tokens defined once: CSS custom properties on the web
(mapped into whatever the project styles with: utility-class theme, SCSS
variables, CSS modules, a component library theme), and one theme object on
mobile (e.g. a JS theme in React Native, `ThemeData` and theme extensions in
Flutter, asset catalogues and a theme type in Swift, a Compose `MaterialTheme`
or resources in Kotlin). Components never hold raw values.

| Token group | Rule |
|---|---|
| Colour | OKLCH values per theme (`--color-brand-500`...), light and dark sets, semantic aliases (`--surface`, `--surface-raised`, `--text`, `--text-muted`, `--border`, `--focus`). |
| Type | Fluid scale (section 3), named steps `--step--1` ... `--step-6`, line heights on the 4 px grid. |
| Space | Fluid 4 px based scale (section 4), `--space-3xs` ... `--space-3xl`, plus pair steps (`--space-s-m`). |
| Radius | 3-4 values max (e.g. 6, 10, 16, full), chosen to match the shape language. |
| Elevation | 3 levels max, tinted with the brand hue, not neutral black. |
| Motion | Durations 120 / 200 / 320 ms, two easings (standard, emphasised spring). |
| Z-index | Named layers (dropdown, sticky, overlay, modal, toast). |

- **No arbitrary values** in markup or styles: no one-off `13px` padding,
  `15px` text, raw hex like `#3b82f6`, or a spacing step the scale does not
  have. Lint for it where the stack allows.
- Before using a shared style name (a `btn-*`, `chip` or `input` class, a theme
  variant, a styled component), check it exists: many styling systems silently
  ignore an unknown name and the screen just looks broken.
- Theme per tenant or brand at runtime by swapping the token values; never
  hard-code a customer's colours, logo or name.

## 3. Fluid typography

- Type scales continuously between a min viewport (360 px) and a max (1440 px).
  On the web use `clamp()`, e.g. `--step-0: clamp(1rem, 0.95rem + 0.25vw, 1.125rem)`.
  Generate the scale (e.g. with a Utopia-style calculator: ratio ~1.2 at min,
  ~1.25-1.333 at max); do not hand-pick sizes per breakpoint. On native mobile,
  derive the same steps from the screen width class and always honour the
  platform's scalable text (Dynamic Type on iOS, font scale on Android, the
  text scale factor in Flutter).
- Always include a `rem` term on the web (and never disable text scaling on
  mobile) so text still scales with user zoom (WCAG 1.4.4).
- Body text 16 px minimum on mobile; measure 60-75 characters (`max-width: 70ch`).
- Line heights: 1.5 body, 1.2-1.3 headings, snapped so the line box is a
  multiple of 4 px. Numbers in tables use tabular figures
  (`font-variant-numeric: tabular-nums` on the web, the font feature on mobile).
- Indian number grouping (`en-IN`: 1,25,000) in every displayed amount.

## 4. Spacing: one 4 px grid, pixel-level uniformity

- Every margin, padding, gap, size and offset is a multiple of **4 px** (8 px for
  layout-level spacing). Fluid space tokens are clamps between grid values,
  e.g. `--space-m: clamp(1rem, 0.9rem + 0.5vw, 1.5rem)`.
- **Spacing is owned by layouts, not components:** a component has internal
  padding only; the gap between components comes from the parent's gap
  (stack, cluster, grid primitives). No margin on the outside of a component.
- **Same thing, same spacing, everywhere:** card padding, section gaps, form
  field gaps, table cell padding and page gutters are each ONE token used on
  every screen. A screen that invents its own gap is a defect.
- Proximity shows grouping: space inside a group < space between groups (e.g.
  label-to-field 4-8, field-to-field 16, section-to-section 32-48).
- Alignment: everything sits on a shared left edge and column grid; icons are
  optically centred with text (match icon size to line height: 16/20/24 px).
- Borders are 1 px hairlines from the `--border` token; never mix 1 and 2 px
  borders on the same component type.
- Touch targets at least 44x44 px (48 on Android), with at least 8 px between.

## 5. Truly responsive, intrinsic layouts

- Design mobile first, then let content decide: prefer intrinsic layouts
  (`grid-template-columns: repeat(auto-fit, minmax(min(18rem, 100%), 1fr))`,
  wrapping clusters, `clamp()` widths) over a fixed set of breakpoint hacks.
  On mobile, lay out from the available width (flex and wrap, adaptive
  layouts by size class) rather than per-device numbers.
- **Container queries** (or the platform's equivalent, such as layout builders
  that read the parent's constraints) for components that live in different
  widths (cards, sidebars, panels): a component adapts to its container, not
  to the viewport.
- Check widths: **320, 375, 414, 768, 1024, 1280, 1440, 1920, 2560**.
- **No horizontal scroll** at any width: tables become stacked labelled cards
  below tablet width; long words and codes wrap (`overflow-wrap: anywhere`).
- **Fill the desktop.** No narrow centre column with empty space left and right
  on wide screens: use multi-column card flows, side panels, wider grids, or a
  themed background. Content max width around 1600 px for data screens, with
  `70ch` measure kept for reading text.
- Use `dvh`/`svh` for full-height layouts on mobile web; respect safe-area
  insets on every phone target.
- Images: `srcset`/`sizes` (or resolution variants on mobile), aspect ratio set
  to avoid layout shift, modern formats (AVIF/WebP), lazy below the fold.

## 6. Colour, contrast and themes

- Build palettes in OKLCH so steps are perceptually even; check contrast:
  text 4.5:1, large text and UI parts 3:1 (WCAG 2.2 AA), in BOTH themes.
  Where a platform needs sRGB values, convert from the OKLCH source at build time.
- Dark mode is designed, not inverted: raised surfaces get lighter, brand hues
  are re-tuned for dark backgrounds, shadows become subtle glows or borders.
- Never convey meaning by colour alone (pair with icon or text).
- Respect the system colour scheme (`prefers-color-scheme` on the web, the OS
  appearance on mobile) and offer a manual switch.

## 7. Motion and interactivity

- Motion explains change: enter/exit, reorder, expand, success. 120-320 ms,
  springs for direct manipulation, staggered lists kept under ~400 ms total.
- Animate only transform and opacity (60 fps); no layout-thrashing animation.
- Every interactive element has hover (where a pointer exists), active (press),
  focus-visible and disabled states; pressed states give feedback (scale,
  ripple, haptic on mobile).
- Skeletons that match the final layout for loading; optimistic updates where safe.
- Reduced motion (`prefers-reduced-motion: reduce` on the web, the OS setting
  on mobile) turns motion into instant or fade-only.

## 8. Accessibility (WCAG 2.2 AA) is part of design

- Semantic elements first (button, a, nav, main, label on the web; the
  platform's native roles, labels and traits on mobile); ARIA or extra
  accessibility properties only to fill gaps.
- Visible focus ring from the `--focus` token, at least 2 px, 3:1 contrast;
  never remove the focus outline without a replacement.
- Full keyboard use, logical tab order, focus trapped in dialogs and returned
  after close; skip link on app shells. On mobile, a logical screen-reader order.
- Forms: visible labels (not placeholder-only), errors in text next to the field
  and announced, required marked.
- RTL ready where the product ships RTL languages: logical start/end properties
  (`margin-inline-start`, `padding-inline-end`, `inset-inline-start`, or the
  start/end variants of the styling system), never left/right.

## 9. Every state is designed

Each screen designs: loading (skeleton), empty (illustration + the next action),
error (what happened + retry, never a blank or a fake empty state), partial
data, long content (wrapping, truncation with tooltip), permission denied, and
offline (mobile). A failed load must never look like a legitimate empty list.

## 10. Uniform controls, announced state

What a uniformity audit enforced across a whole product, so it is right from
the first screen:

- **One field style.** 16 px text and a 44 px target on phones (smaller text
  makes iOS Safari zoom the page on focus), compact from tablet width up.
  Shared button styles (primary, secondary) own the size, so a button beside a
  field in a row matches the field's height.
- **Selected state is announced, not only coloured.** Tabs, filters and
  segmented choices carry `aria-pressed`, `aria-selected` or `aria-current`
  (the selected state or trait on mobile); a button that opens a panel carries
  `aria-expanded` (the expanded state on mobile).
- **Same component, same token.** One filled button style, one radius per
  component type (e.g. buttons and fields 8 px, cards 12 px), one page heading
  size, one page container with the standard gutters. No bespoke padding or
  narrow centred columns on a page.
- **Landmarks are named** when a page has two of a kind (an app navigation
  sidebar and a contents sidebar): `aria-label` on each.
- **Plain choices.** A select's empty option says what to do ("Choose a
  course"), never a bare "-". The main object's name (a course title, a record
  name) is a link to it.

## 11. Mobile apps: the modern pattern

Every VCNR phone app, whether React Native / Expo, Flutter or native Swift /
Kotlin, is built on this structure. The product's own brief still sets the hue,
the faces and the signature element, so two apps share the bones, never the
look. Build these pieces once as the app's shared UI kit.

**Frame**
- **Header band:** the darkest brand hue, full bleed, a 28 px rounded foot. Top
  row: a 44 px rounded-square menu (or back) button on a translucent tile, the
  avatar (initials on the accent colour) at the right. Then an uppercase eyebrow
  in the accent colour (date, section), a large display title (30 px, extra
  bold), one muted context line. A key figure sits at the right on the
  signature element. The band scrolls with the page (it lives inside the scroll
  view), so a card that rides up over its foot is never clipped.
- **Raised hero card:** the screen's one main job (punch, pay, apply) is a white
  card that overlaps the band's foot by about 56 px, with stronger tinted
  elevation, a large figure, a progress or status line, and ONE accent-filled
  primary button (52-56 px, icon plus verb) with square icon buttons beside it
  for the alternatives.
- **Floating tab bar:** a dark rounded bar (24 px radius, 68 px high) inset
  12 px from the edges and above the safe area. The current tab grows into an
  accent pill with icon and label; the others show their icon only, each with
  an accessible name. Every icon is drawn in the bar's colours, never the
  default text colour (a black glyph on a dark bar is invisible). Hide the bar
  while the keyboard is open.
- **More:** the person's card and a filter box inside the band, then every place
  as a 4-column icon grid on white group cards, each group with its own tint.

**Pieces**
- **Icons:** one line-icon set rendered as vector (SVG or the platform's vector
  format; e.g. Lucide, which ships for React Native, Flutter and as plain SVG),
  20-24 px, stroke 2. No emoji anywhere in the UI. Places sent by a server map
  to icon names on the client by key, with a neutral fallback for an unknown key.
- **Icon tiles:** a rounded square (30% radius) in a soft tint holding the icon
  in the deep shade of the same hue. Tints cycle brand, accent, success, info,
  danger, so a grid reads as groups.
- **Info rows** replace label-value tables: icon tile, small muted label over a
  semibold value, a hairline between rows, a chevron only when the row opens
  something. Group them on one white card under a display-face section title
  (Work, Contact, This phone).
- **Stat stubs:** key figures in small white cards with the signature element on
  the left, the figure in the display face, the label under it.
- **Request and record cards:** a date block or icon tile on the left, title and
  one line of detail, the status as a tinted pill, and the status tone repeated
  as the left stub so the list scans by colour and by text.
- **Notes:** a soft tinted panel with a tone icon, never a grey box.
- **Empty states:** an icon tile, a title and the next action. Never an emoji.

**Type and colour on a phone**
- Bundle both faces with the app (one font file per weight, declared through
  the stack's font mechanism: a font loader in Expo, the assets section in
  Flutter, the app bundle on iOS, font resources on Android) and route every
  text and text-input element through one wrapper or text theme that picks the
  family from the weight. Android does not synthesise weights for custom
  fonts, so each weight is its own family. Extra-bold (800) and anything marked
  display use the display face.
- Page background a light tint of the brand hue (not grey, not white); cards
  white; text near-black tinted with the brand hue; muted text that still
  passes 4.5:1.
- Body 15-16 px, captions never under 12 px, inputs 16 px. Touch targets 48 px.
- Pressed states scale to 0.94-0.98 and give a light haptic; reduced motion
  turns entrance animations off.

**Proof:** screenshots from a real phone of Today, a list, a detail, a form, the
profile and More, in light and dark, before the work is called done.

## 12. Proof before "done"

1. Screenshots at 375 px and 1440 px (plus 768 and 1920 for dashboards), light
   and dark. Look at them: spacing on the grid, edges aligned, no empty desktop
   gutters, nothing clipped or scrolling sideways.
2. Zoom to 200% (largest text size on mobile): still usable, no overlap.
3. Keyboard-only pass and an automated a11y scan (e.g. axe on the web, the
   platform's accessibility scanner on mobile) with zero serious issues.
4. Compare against the design brief: does this screen carry the signature
   element and the palette, or could it belong to any product? If any product,
   it is not done.
5. On mobile: check on a real device (screen capture), including animation.
6. Pass the measured uniformity audit and the click sweep (`vcnr-testing`
   section 9): one value per style across every route, and every button and
   link does what it says.
