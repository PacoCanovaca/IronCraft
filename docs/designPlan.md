# Design Plan

## Colors

### Primary Colors

- **Brand color (`brand`):** Neon green `#76E630` — Primary buttons (CTA), active progress indicators, and key brand accents.
- **Text on brand (`onBrand`):** Deep black `#0A0B0A` — Mandatory for text and icons placed on `brand` backgrounds to ensure legibility.
- **Main background (`background`):** Charcoal black `#0B0C0B` — Base screen background (softened from pure black to reduce visual fatigue on OLED screens).
- **Primary text (`textPrimary`):** Soft white `#F4F6F5` — Headings, exercise names, and primary data.
- **Surface background (`surface`):** Dark graphite `#141615` — Navigation bars, modals, and base containers.

### Other Colors

- **Brand hover color (`brandHover`):** Vibrant green `#62C924` — *Hover* or pressed state for brand buttons and interactive elements.
- **Card background (`card`):** Charcoal gray `#1C1F1D` — Routine cards, workout blocks, and form inputs.
- **Borders, dividers, and separators (`border`):** Subtle graphite gray `#2B302D` — Divider lines and subtle card outlines.
- **Secondary text (`textSecondary`):** Neutral gray `#9CA39F` — Subtitles, muscle groups, sets/reps labels, and metadata.

### Semantic Colors

- **Error (`error`):** Coral red `#FF4D4F` — Validation errors, destructive actions (routine deletion), and critical alerts.
- **Warning (`warning`):** Amber `#FFB020` — Timer warnings (final seconds of an EMOM/Tabata) and rest alerts.
- **Info (`info`):** Sky blue `#38BDF8` — Informational badges, rest indicators, and visual differentiation of supersets or circuits.

---

## Typography

- **Display / Headings family (`Display` / `Headings`):** **Outfit**, aimed at conveying an athletic, geometric, and contemporary look in screen headers, routine names, and section titles without cluttering the interface.
- **Primary family (`Body` / `UI`):** **Inter**, selected as the legibility standard in mobile and web applications for exercise lists, buttons, forms, and supporting text on small screens.
- **Secondary family (`Mono` / Metrics):** **JetBrains Mono** for numeric and technical elements —such as timers (EMOM, AMRAP, Tabata), weights (`100 kg`), and sets and reps (`4 x 12`)— to reinforce athletic precision and fast readability between sets.
- *Technical note for Flutter:* Apply `FontFeature.tabularFigures()` to all dynamic counters and timers so digits maintain a fixed width and do not shift horizontally as they change every second.