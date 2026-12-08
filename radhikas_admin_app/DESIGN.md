---
name: Verdant Trade Systems
colors:
  surface: '#f4faff'
  surface-dim: '#cfdce4'
  surface-bright: '#f4faff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#e9f6fd'
  surface-container: '#e3f0f8'
  surface-container-high: '#ddeaf2'
  surface-container-highest: '#d7e4ec'
  on-surface: '#111d23'
  on-surface-variant: '#3f4a3c'
  inverse-surface: '#263238'
  inverse-on-surface: '#e6f3fb'
  outline: '#6f7a6b'
  outline-variant: '#becab9'
  surface-tint: '#006e1c'
  primary: '#006e1c'
  on-primary: '#ffffff'
  primary-container: '#4bae4f'
  on-primary-container: '#003b0b'
  inverse-primary: '#78dc77'
  secondary: '#7a5649'
  on-secondary: '#ffffff'
  secondary-container: '#fdcdbc'
  on-secondary-container: '#795548'
  tertiary: '#1b6d24'
  on-tertiary: '#ffffff'
  tertiary-container: '#5cab5a'
  on-tertiary-container: '#003b0a'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#94f990'
  primary-fixed-dim: '#78dc77'
  on-primary-fixed: '#002204'
  on-primary-fixed-variant: '#005313'
  secondary-fixed: '#ffdbcf'
  secondary-fixed-dim: '#ebbcac'
  on-secondary-fixed: '#2e150b'
  on-secondary-fixed-variant: '#603f33'
  tertiary-fixed: '#a3f69c'
  tertiary-fixed-dim: '#88d982'
  on-tertiary-fixed: '#002204'
  on-tertiary-fixed-variant: '#005312'
  background: '#f4faff'
  on-background: '#111d23'
  surface-variant: '#d7e4ec'
typography:
  headline-lg:
    fontFamily: Hanken Grotesk
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-md:
    fontFamily: Hanken Grotesk
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Hanken Grotesk
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  body-lg:
    fontFamily: Hanken Grotesk
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Hanken Grotesk
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Hanken Grotesk
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  label-caps:
    fontFamily: Hanken Grotesk
    fontSize: 11px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.05em
  data-mono:
    fontFamily: JetBrains Mono
    fontSize: 13px
    fontWeight: '500'
    lineHeight: 18px
  headline-lg-mobile:
    fontFamily: Hanken Grotesk
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  unit: 4px
  gutter-sm: 8px
  gutter-md: 16px
  margin-mobile: 16px
  margin-desktop: 32px
  stack-sm: 4px
  stack-md: 12px
  stack-lg: 24px
---

## Brand & Style

The brand personality is grounded, reliable, and growth-oriented, reflecting the agricultural and international trade roots of the source material. It balances the vitality of a fresh green palette with the utilitarian precision required for high-stakes inventory and POS management.

The design system utilizes a **Corporate / Modern** style with a focus on **Systematic Functionalism**. It prioritizes high information density, rapid scanning of data tables, and clear visual hierarchies to ensure efficiency in fast-paced retail or warehouse environments. The aesthetic is clean and professional, using subtle tonal layering to organize complex interfaces without visual clutter.

## Colors

The palette is derived directly from the brand logo, optimized for digital legibility.

- **Primary Green (#4BAE4F):** Used for primary actions, branding elements, and active states. It signals growth and positivity.
- **Earth Secondary (#795548):** A sturdy brown used for subtle accents, secondary navigation categories, or specialized "Trade" related features.
- **Functional Grays:** A range of high-contrast neutrals (from #263238 deep charcoal to #F8F9FA off-white) ensures that data-heavy tables remain readable under varying lighting conditions.
- **Semantic Indicators:** 
    - **Success:** Deep Forest Green for "In Stock" or "Completed."
    - **Warning:** Amber for "Low Stock" or "Pending."
    - **Error:** Robust Red for "Out of Stock" or "Payment Declined."

## Typography

This design system uses **Hanken Grotesk** as its primary typeface for its exceptional clarity and modern, sharp terminals which feel professional yet contemporary. 

To support the technical nature of inventory management (SKUs, serial numbers, and price lists), **JetBrains Mono** is introduced for tabular data and identifiers. This ensures that characters like '0' and 'O' or '1' and 'l' are never confused during high-speed POS operations.

- **Headlines:** Bold and tight for clear section anchoring.
- **Body:** Standardized for maximum readability in forms and descriptions.
- **Labels:** Uppercase tracking used for table headers to distinguish from content.
- **Data Mono:** Specifically for numeric values and product codes.

## Layout & Spacing

The system employs a **Fluid Grid** model based on a 4px baseline unit, ensuring all elements align to a consistent rhythmic scale. 

### Mobile (Default)
- **Margin:** 16px safe area on left/right.
- **Columns:** 4-column layout for forms; single column for lists.
- **Gutter:** 8px or 12px for tight data grouping.

### Tablet & Desktop
- **Columns:** 12-column grid.
- **Sidebars:** Fixed-width navigation (240px) to maximize the "working area" for tables.
- **Reflow:** Inventory tables utilize horizontal scrolling on mobile while expanding to full width on desktop, prioritizing the visibility of "Quantity" and "Price" columns.

## Elevation & Depth

Visual hierarchy is established through **Tonal Layers** rather than heavy shadows, maintaining a clean, "flat-plus" professional look.

- **Base Layer:** The lowest level (#F8F9FA) used for the main background.
- **Surface Layer:** White (#FFFFFF) cards or containers used to group related information (e.g., a single order's details).
- **Interactive Elevation:** A very subtle, 4% opacity black shadow with a 2px blur is applied only to floating action buttons (FABs) or active dropdowns to indicate they sit above the content.
- **Dividers:** 1px borders in a soft gray (#E0E0E0) are preferred over shadows to separate list items, maintaining a high-density, organized appearance.

## Shapes

The design system uses a **Soft (1)** roundedness profile. This choice balances the "organic" feel of the brand logo's tree with the "precision" expected of a business tool.

- **Buttons & Inputs:** 0.25rem (4px) corner radius. This creates a professional, sharp look that still feels modern and accessible.
- **Cards & Modals:** 0.5rem (8px) for larger containers to clearly define grouped data.
- **Tags/Chips:** 1rem (full pill) to differentiate these interactive metadata elements from square-ish buttons.

## Components

### Buttons
- **Primary:** Solid #4BAE4F with white text. High emphasis for "Complete Sale" or "Add Stock."
- **Secondary:** Outlined in #795548 for less urgent actions like "Print Receipt."
- **Ghost:** No background, #263238 text for "Cancel" or "Go Back."

### Inputs & Tables
- **Text Fields:** 1px border (#CFD8DC) with a focus state of 2px #4BAE4F. Labels are persistent and use the `body-sm` style.
- **Data Tables:** Alternate row striping (Zebra striping) using #F1F3F4 for complex inventory lists. Numeric columns are right-aligned using `data-mono`.

### Feedback & Status
- **Stock Badges:** Small chips with low-opacity backgrounds and high-opacity text (e.g., Light Red background with Dark Red text for "Out of Stock").
- **POS Totals:** Large, high-contrast display area at the bottom of the screen using `headline-md` and `data-mono` for the final price.

### Selection Controls
- **Checkboxes:** Square with 2px radius, filling with Primary Green when active.
- **Lists:** High-density list items (48px height) for mobile scanning, featuring a leading icon or thumbnail and a trailing "chevron" or "action" button.