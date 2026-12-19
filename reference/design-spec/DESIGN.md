# Design reference

Source: https://supabase.com/dashboard/project/orsarmmwvjkltpditpnt
Page: Arijitsharmawebs's Project \| ArijitRishabh \| Supabase

Measured from 307 rendered elements at 1482 x 767px. This is a sample of the current document and state, not the original design source.

## Color palette

Only observed CSS colors are listed. Usage labels describe where a color was found. Hex is an sRGB preview; retain the original CSS value for its color space and transparency.

Usage | Original CSS value | sRGB hex | Observed root properties | Occurrences
--- | --- | --- | --- | ---
Text | oklch(0.95 0.00275 157.5) | #EDEFEE |  | 38
Text | oklch(0.798 0.00275 157.5) | #BCBDBC |  | 34
Text | oklch(0.684 0.00275 157.5) | #989A99 |  | 20
Surface | oklch(0.95 0.00275 157.5 / 0.0328947) | #EDEFEE08 |  | 10
Surface | oklch(0.215 0.0025 157.5) | #181A19 |  | 6
Surface | oklch(0.19 0.0025 157.5) | #131413 |  | 2
Surface | oklch(0.55 0.14 25) | #B54A46 |  | 1
Surface | rgb(29, 20, 18) | #1D1412 |  | 1
Surface | oklch(0.95 0.00275 157.5 / 0.0493421) | #EDEFEE0D |  | 1
Border | oklch(0.95 0.001485 157.5 / 0.075125) | #EEEFEE13 |  | 9
Border | oklch(0.95 0.001375 157.5 / 0.134738) | #EEEFEE22 |  | 4
Border | rgb(127, 35, 21) | #7F2315 |  | 1
Gradient | rgba(255, 255, 255, 0.016) | #FFFFFF04 |  | 10
Gradient | rgba(0, 0, 0, 0.01) | #00000003 |  | 10
Icon | oklch(0.684 0.00275 157.5) | #989A99 |  | 47
Icon | oklch(0.95 0.00275 157.5) | #EDEFEE |  | 10
Icon | oklch(0.798 0.00275 157.5) | #BCBDBC |  | 4
Icon | oklch(0.95 0.001375 157.5 / 0.174031) | #EEEFEE2C |  | 3
Icon | rgb(133, 224, 186) | #85E0BA | --color-brand-600 | 2

## Typography

Role | Family | Size | Weight | Line height | Tracking | Text transform
--- | --- | --- | --- | --- | --- | ---
Heading | Manrope, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif | 28px | 600 | 33.6px | -0.7px | none
Subheading | "Source Code Pro", "Office Code Pro", Menlo, monospace | 12px | 600 | 16px | normal | uppercase
Body | Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif | 15px | 450 | 22.5px | normal | none
Small text | Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif | 13px | 450 | 18.5714px | normal | none
Button | Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif | 12px | 500 | 16px | normal | none

## Spacing

Value | Occurrences
--- | ---
2px | 2
3px | 2
4px | 28
5px | 1
6px | 23
8px | 59
10px | 22
12px | 2
16px | 48

## Layout gaps

Value | Occurrences
--- | ---
4px | 4
8px | 46
12px | 1
24px | 2
32px | 2

## Corner radii

Value | Occurrences
--- | ---
5.33333px | 12
8px | 96
10.6667px | 24
2.68435e+07px | 40

## Shadows

Value | Occurrences
--- | ---
rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0.2) 0px 1px 3px 0px, rgba(255, 255, 255, 0.04) 0px 1px 0px 0px inset, rgba(0, 0, 0, 0.06) 0px 0px 0px 1px inset, rgba(0, 0, 0, 0.06) 0px -1px 0px 0px inset, rgba(255, 255, 255, 0.1) 0px 0px 0px 1px inset | 10
rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px | 8
rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0.05) 0px 1px 2px 0px | 6

## Motion durations

Value | Occurrences
--- | ---
0.2s | 21
0.15s | 19

## Motion easing

Value | Occurrences
--- | ---
cubic-bezier(0.22, 1, 0.36, 1) | 21
cubic-bezier(0.4, 0, 0.2, 1) | 19

### Accessible keyframe names

- spin
- drawLine
- fadeIn
- fadeOut
- overlayContentShow
- overlayContentHide
- dropdownFadeIn
- dropdownFadeOut
- fadeInOverlayBg
- fadeOutOverlayBg
- slideDown
- slideUp

## Component recipes

Computed styles for the captured state. Selectors identify sampled elements; text and placeholders come from the page. Form values are excluded. These style specimens do not reconstruct child markup or uncaptured interaction states.

### Button 1

Observed text or placeholder: Connect

```css
button.relative.inline-flex {
  align-items: center;
  backdrop-filter: none;
  background-color: oklch(0.95 0.00275 157.5 / 0.0328947);
  background-image: linear-gradient(rgba(255, 255, 255, 0.016), rgba(0, 0, 0, 0.01));
  border-bottom-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-bottom-style: solid;
  border-bottom-width: 0px;
  border-left-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-left-style: solid;
  border-left-width: 0px;
  border-radius: 2.68435e+07px;
  border-right-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-right-style: solid;
  border-right-width: 0px;
  border-top-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-top-style: solid;
  border-top-width: 0px;
  box-shadow: rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0.2) 0px 1px 3px 0px, rgba(255, 255, 255, 0.04) 0px 1px 0px 0px inset, rgba(0, 0, 0, 0.06) 0px 0px 0px 1px inset, rgba(0, 0, 0, 0.06) 0px -1px 0px 0px inset, rgba(255, 255, 255, 0.1) 0px 0px 0px 1px inset;
  color: oklch(0.95 0.00275 157.5);
  display: flex;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 12px;
  font-weight: 500;
  gap: normal;
  justify-content: center;
  letter-spacing: normal;
  line-height: 16px;
  opacity: 1;
  padding-bottom: 4px;
  padding-left: 10px;
  padding-right: 10px;
  padding-top: 4px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1

### Button 2

Observed text or placeholder: Feedback

```css
button.relative.inline-flex {
  align-items: center;
  backdrop-filter: none;
  background-color: rgba(0, 0, 0, 0);
  background-image: none;
  border-bottom-color: rgba(0, 0, 0, 0);
  border-bottom-style: solid;
  border-bottom-width: 0.8px;
  border-left-color: rgba(0, 0, 0, 0);
  border-left-style: solid;
  border-left-width: 0.8px;
  border-radius: 2.68435e+07px;
  border-right-color: rgba(0, 0, 0, 0);
  border-right-style: solid;
  border-right-width: 0.8px;
  border-top-color: rgba(0, 0, 0, 0);
  border-top-style: solid;
  border-top-width: 0.8px;
  box-shadow: rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px;
  color: oklch(0.798 0.00275 157.5);
  display: flex;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 12px;
  font-weight: 500;
  gap: normal;
  justify-content: center;
  letter-spacing: normal;
  line-height: 16px;
  opacity: 1;
  padding-bottom: 4px;
  padding-left: 10px;
  padding-right: 10px;
  padding-top: 4px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1

### Button 3

Observed text or placeholder: Search... Ctrl K

```css
button.px-4.py-2 {
  align-items: center;
  backdrop-filter: none;
  background-color: rgba(0, 0, 0, 0);
  background-image: none;
  border-bottom-color: oklch(0.95 0.001375 157.5 / 0.134738);
  border-bottom-style: solid;
  border-bottom-width: 0.8px;
  border-left-color: oklch(0.95 0.001375 157.5 / 0.134738);
  border-left-style: solid;
  border-left-width: 0.8px;
  border-radius: 2.68435e+07px;
  border-right-color: oklch(0.95 0.001375 157.5 / 0.134738);
  border-right-style: solid;
  border-right-width: 0.8px;
  border-top-color: oklch(0.95 0.001375 157.5 / 0.134738);
  border-top-style: solid;
  border-top-width: 0.8px;
  box-shadow: none;
  color: oklch(0.684 0.00275 157.5);
  display: flex;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 13px;
  font-weight: 450;
  gap: normal;
  justify-content: space-between;
  letter-spacing: normal;
  line-height: 18.5714px;
  opacity: 1;
  padding-bottom: 8px;
  padding-left: 8px;
  padding-right: 4px;
  padding-top: 8px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1

### Card 1

Observed text or placeholder: POSTGRES 2 WARNINGS 0 ERRORS 0 Dec 19, 12:09pm Dec 19, 1:09pm

```css
div.overflow-hidden.rounded-lg {
  align-items: normal;
  backdrop-filter: none;
  background-color: oklch(0.215 0.0025 157.5);
  background-image: none;
  border-bottom-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-bottom-style: solid;
  border-bottom-width: 0.8px;
  border-left-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-left-style: solid;
  border-left-width: 0.8px;
  border-radius: 10.6667px;
  border-right-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-right-style: solid;
  border-right-width: 0.8px;
  border-top-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-top-style: solid;
  border-top-width: 0.8px;
  box-shadow: rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0) 0px 0px 0px 0px, rgba(0, 0, 0, 0.05) 0px 1px 2px 0px;
  color: oklch(0.95 0.00275 157.5);
  display: flex;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 15px;
  font-weight: 450;
  gap: normal;
  justify-content: normal;
  letter-spacing: normal;
  line-height: 22.5px;
  opacity: 1;
  padding-bottom: 0px;
  padding-left: 0px;
  padding-right: 0px;
  padding-top: 0px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1
3 | oklch(0.19 0.0025 157.5) | none | 1

### Card 2

Observed text or placeholder: POSTGRES 2 WARNINGS 0 ERRORS 0

```css
div.py-4.px-\(--card-padding-x\) {
  align-items: flow-end;
  backdrop-filter: none;
  background-color: rgba(0, 0, 0, 0);
  background-image: none;
  border-bottom-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-bottom-style: solid;
  border-bottom-width: 0px;
  border-left-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-left-style: solid;
  border-left-width: 0px;
  border-radius: 0px;
  border-right-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-right-style: solid;
  border-right-width: 0px;
  border-top-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-top-style: solid;
  border-top-width: 0px;
  box-shadow: none;
  color: oklch(0.95 0.00275 157.5);
  display: flex;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 15px;
  font-weight: 450;
  gap: 8px;
  justify-content: space-between;
  letter-spacing: normal;
  line-height: 22.5px;
  opacity: 1;
  padding-bottom: 0px;
  padding-left: 16px;
  padding-right: 16px;
  padding-top: 16px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1
3 | oklch(0.19 0.0025 157.5) | none | 1
4 | oklch(0.215 0.0025 157.5) | none | 1

### Card 3

Observed text or placeholder: Dec 19, 12:09pm Dec 19, 1:09pm

```css
div.border-b.last\:border-none {
  align-items: normal;
  backdrop-filter: none;
  background-color: rgba(0, 0, 0, 0);
  background-image: none;
  border-bottom-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-bottom-style: none;
  border-bottom-width: 0px;
  border-left-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-left-style: none;
  border-left-width: 0px;
  border-radius: 0px;
  border-right-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-right-style: none;
  border-right-width: 0px;
  border-top-color: oklch(0.95 0.001485 157.5 / 0.075125);
  border-top-style: none;
  border-top-width: 0px;
  box-shadow: none;
  color: oklch(0.95 0.00275 157.5);
  display: block;
  font-family: Inter, system-ui, "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 15px;
  font-weight: 450;
  gap: normal;
  justify-content: normal;
  letter-spacing: normal;
  line-height: 22.5px;
  opacity: 1;
  padding-bottom: 16px;
  padding-left: 16px;
  padding-right: 16px;
  padding-top: 16px;
  text-transform: none;
}
```

Ancestor backgrounds (outermost first):

Layer | Background color | Background image | Opacity
--- | --- | --- | ---
1 | oklch(0.19 0.0025 157.5) | none | 1
2 | oklch(0.19 0.0025 157.5) | none | 1
3 | oklch(0.19 0.0025 157.5) | none | 1
4 | oklch(0.215 0.0025 157.5) | none | 1

## Layout measurements

Element | Width | Display | Columns | Gap | Padding (T R B L)
--- | --- | --- | --- | --- | ---
header | 1482px | flex | none | normal | 0px 0px 0px 0px
main | 1434px | block | none | normal | 0px 0px 0px 0px
main | 1434px | flex | none | normal | 0px 0px 0px 0px

## Responsive conditions

- `(prefers-color-scheme: dark)`
- `(hover: hover)`
- `(forced-colors: active)`
- `(width &gt;= 480px)`
- `(width &gt;= 40rem)`
- `(width &gt;= 48rem)`
- `(width &gt;= 64rem)`
- `(width &gt;= 80rem)`
- `(width &gt;= 96rem)`
- `(prefers-reduced-motion: no-preference)`
- `(prefers-reduced-motion: reduce)`
- `not all and (width &gt;= 48rem)`
- `(hover: none)`
- `(prefers-color-scheme: light)`
- `(hover: none) and (pointer: coarse)`
- `(max-width: 600px)`
- `(prefers-reduced-motion)`

## CSS custom properties

Names and values read from the root element; no new token names or ramps were generated.

Property | Value
--- | ---
--font-family-body | Inter
--colors-slate-light-alpha-200 | #05294d08
--colors-slate-dark-300 | 192deg 7.2% 13.5%
--color-prettylights-syntax-markup-deleted-bg | #67060c
--color-pink-500 | #501b3f
--color-orange-600 | #5f2a06
--button-fill-hover-delta | .04
--background-dialog-default | oklch(from oklch(.19 calc(.005 * .5) calc(157.5 + 0)) calc(l + .025 * 1.5) c h)
--secondary-400 | 248.3deg 54.5% 25.9%
--color-orange-800 | #943e00
--color-prettylights-syntax-markup-inserted-bg | #033a16
--color-violet-1100 | #9e8cfc
--color-prettylights-syntax-brackethighlighter-angle | #8b949e
--colors-slate-light-alpha-1000 | #00101b82
--color-blue-700 | #0a4481
--color-purple-800 | #7938b2
--color-brand-600 | hsl(154.9deg 59.5% 70%)
--ease-in | cubic-bezier(.4, 0, 1, 1)
--brand-hue-reference | 157.5
--tw-inset-ring-shadow | 0 0 #0000
--text-base--line-height | calc(1.5 / 1)
--control | oklch(1 0 0 / calc(calc(calc(.025 / max(calc(.95 - .19), calc(calc(.95 - .19) * -1))) * 1) * .65))
--hue | 157.5
--colors-gray-dark-alpha-200 | #ffffff08
--tw-enter-scale | 1
--color-gray-300 | #232323
--color-prettylights-syntax-markup-ignored-bg | #1158c7
--info-foreground | oklch(from oklch(.7 .14 clamp(272, calc(288 + (157.5 - 157.5) * .15), 302)) clamp(.12, calc((.62 - l) * 100), .99) calc(c * .08) h)
--color-accent-emphasis | #1f6feb
--tracking-wider | .05em
--font-mono | "Source Code Pro", "Office Code Pro", Menlo, monospace
--color-amber-300 | #341c00
--color-gray-500 | #2e2e2e
--colors-gray-light-alpha-200 | #00000008
--spacing-scale | 2px
--colors-slate-dark-800 | 206.7deg 5.6% 31.6%
--color-brand-300 | hsl(155.1deg 100% 8%)
--color-green-500 | #133929
--popover | oklch(from oklch(.19 calc(.005 * .5) calc(157.5 + 0)) calc(l + .025 * 1.5) c h)
--elevation-3 | 2
--chart-status-success-muted | hsl(154.9deg 100% 19.2%)
--tw-inset-shadow | 0 0 #0000
--ease-enter | cubic-bezier(.16, 1, .3, 1)
--color-white | #fff
--chart-7-fill | #133929
--borderradius-lg | 8px
--color-gray-400 | #282828
--colors-gray-light-900 | 0deg 0% 56.1%
--tw-shadow-alpha | 100%
--colors-gray-light-400 | 0deg 0% 92.9%
--color-slate-400 | #26292b
--color-crimson-900 | #e93d82
--color-prettylights-syntax-storage-modifier-import | #c9d1d9
--radius-sm | .333333rem
--borderwidth-md | 4px
--color-blue-400 | #102a4c
--chart-4-fill | #32275f
--color-slate-1100 | #9ba1a6
--animate-panel-slide-right-out | panelSlideRightOut .2s cubic-bezier(.87, 0, .13, 1)
--background-surface-75 | oklch(from oklch(.19 calc(.005 * .5) calc(157.5 + 0)) calc(l + .025 * 1) c h)

## Capture coverage

- 1 stylesheet(s) could not be inspected. Computed styles are still measured.
- Sampling excludes hidden elements and Sitepeel tools. Offscreen rendered elements may be included. Counts refer to the sample, not the entire website.
- Colors are CSS values, not a screenshot pixel palette. Images, compositing and gradients can affect their visible appearance.
- Hover, focus, active states, other viewport sizes, iframe documents and shadow trees need separate captures.
- No inferred brand personality, invented colors, placeholder copy or unobserved code is presented as a page measurement.
