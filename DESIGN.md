---
name: Academic Vitality
colors:
  surface: '#faf8fe'
  surface-dim: '#dbd9df'
  surface-bright: '#faf8fe'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f4f3f8'
  surface-container: '#efedf3'
  surface-container-high: '#e9e7ed'
  surface-container-highest: '#e3e2e7'
  on-surface: '#1a1b1f'
  on-surface-variant: '#594136'
  inverse-surface: '#2f3034'
  inverse-on-surface: '#f1f0f6'
  outline: '#8d7164'
  outline-variant: '#e2bfb0'
  surface-tint: '#9f4200'
  primary: '#9f4200'
  on-primary: '#ffffff'
  primary-container: '#ff6d00'
  on-primary-container: '#582100'
  inverse-primary: '#ffb692'
  secondary: '#5f5e5e'
  on-secondary: '#ffffff'
  secondary-container: '#e2dfde'
  on-secondary-container: '#636262'
  tertiary: '#5d5e60'
  on-tertiary: '#ffffff'
  tertiary-container: '#999a9c'
  on-tertiary-container: '#303234'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdbcb'
  primary-fixed-dim: '#ffb692'
  on-primary-fixed: '#341100'
  on-primary-fixed-variant: '#7a3000'
  secondary-fixed: '#e5e2e1'
  secondary-fixed-dim: '#c8c6c5'
  on-secondary-fixed: '#1c1b1b'
  on-secondary-fixed-variant: '#474746'
  tertiary-fixed: '#e2e2e4'
  tertiary-fixed-dim: '#c6c6c8'
  on-tertiary-fixed: '#1a1c1d'
  on-tertiary-fixed-variant: '#454749'
  background: '#faf8fe'
  on-background: '#1a1b1f'
  surface-variant: '#e3e2e7'
typography:
  headline-xl:
    fontFamily: Be Vietnam Pro
    fontSize: 40px
    fontWeight: '700'
    lineHeight: 48px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Be Vietnam Pro
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.01em
  headline-lg-mobile:
    fontFamily: Be Vietnam Pro
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
  headline-md:
    fontFamily: Be Vietnam Pro
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  body-lg:
    fontFamily: Be Vietnam Pro
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Be Vietnam Pro
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-md:
    fontFamily: Be Vietnam Pro
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-sm:
    fontFamily: Be Vietnam Pro
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 4px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  container-margin: 24px
  gutter: 16px
---

## Brand & Style

The design system is centered on the concept of "Academic Vitality"—blending the rigorous professionalism of higher education with the energetic, forward-thinking spirit of the modern student experience. The personality is confident, accessible, and structured. 

The visual style follows a **Corporate Modern** aesthetic. It prioritizes clarity and efficiency through a clean light-mode interface, while using high-contrast brand accents to guide user attention. The system utilizes generous whitespace, clear information hierarchy, and a soft-edged geometric language to remain approachable while maintaining institutional authority.

## Colors

The palette is anchored by a vibrant orange primary color, derived from institutional heritage. This color is reserved for high-priority actions, active semantic states, and progress indicators. 

- **Primary (#ff6d00):** Used for primary buttons, active navigation states, checkmarks, and progress bars.
- **Secondary (#1a1a1a):** Used for primary text and high-emphasis headings to ensure maximum legibility.
- **Surface / Tertiary (#f5f5f7):** A cool neutral used for page backgrounds and subtle section containers.
- **Neutral (#6e6e73):** Used for secondary body text, icons, and placeholder elements.
- **Semantic Accents:** Success (Green), Warning (Amber), and Error (Red) states should be adjusted in saturation to match the intensity of the primary orange.

## Typography

This design system uses **Be Vietnam Pro** across all levels to provide a cohesive, professional, and contemporary feel. The type system is optimized for the Vietnamese language, ensuring proper diacritic placement and legibility at all scales.

Headlines use a tighter letter spacing and heavier weights to project confidence. Body copy is set with generous line heights to ensure long-form academic content remains readable. Labels and small metadata use a medium weight to maintain clarity against the vibrant primary color accents.

## Layout & Spacing

The system employs a **Fluid Grid** model based on a 4px baseline. 

- **Desktop:** 12-column grid with 24px margins and 24px gutters.
- **Tablet:** 8-column grid with 24px margins and 16px gutters.
- **Mobile:** 4-column grid with 16px margins and 12px gutters.

Spacing follows a linear scale. Content blocks should primarily use `lg` (24px) for internal padding to maintain the "airy" feel of the modern style. Component stacking should utilize `md` (16px) for standard vertical rhythm.

## Elevation & Depth

Visual hierarchy is established using **Tonal Layers** and extremely soft **Ambient Shadows**. 

Surfaces are generally flat and white, but depth is created by placing cards on a tertiary-colored background (#f5f5f7). When an element requires elevation (such as a floating action button or an active modal), use a high-spread, low-opacity shadow (Color: #ff6d00 at 8% opacity for primary elements, or Black at 4% for neutral elements). This "tinted shadow" technique reinforces the brand color while maintaining a clean, modern look.

## Shapes

The shape language is defined by a consistent 16px radius for primary containers, creating a friendly and modern silhouette.

- **Cards/Modals:** 16px (rounded-xl)
- **Buttons/Inputs:** 8px (rounded-lg)
- **Chips/Badges:** Pill-shaped (fully rounded)

This hierarchy of roundedness ensures that larger structural elements feel soft and integrated, while interactive components feel precise and tactile.

## Components

### Buttons
- **Primary:** Background #ff6d00, Text #ffffff, 8px radius.
- **Secondary:** Border 1px #ff6d00, Text #ff6d00, no background.
- **Tertiary:** Text #ff6d00, no border or background.

### Input Fields
- Border 1px #e0e0e0, 8px radius. On focus, the border shifts to #ff6d00 with a 2px outer glow in the same color at 10% opacity. Labels should always be visible above the field.

### Cards
- White background, 16px radius, subtle 1px border (#eeeeee) or a soft ambient shadow. Internal padding should be at least 24px.

### Chips & Badges
- Used for status labels or categories. Background should be a 10% opacity tint of the primary orange with #ff6d00 text for "active" or "highlight" states.

### Lists
- Clean separators using #eeeeee. Active list items should use a left-hand "indicator bar" 4px wide in the primary orange color.

### Progress Bars
- Track: #f0f0f0, Indicator: #ff6d00. Ensure smooth transitions for loading states.