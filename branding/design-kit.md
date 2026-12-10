# Nuke design kit

<!-- tokens:colors -->
| Token | Brand name | Dark | Light | Use | Lowest contrast, dark | Lowest contrast, light |
| --- | --- | --- | --- | --- | --- | --- |
| `window` | Graphite | `#1C1F26` | `#F3F5F9` | window surface, header bar | – | – |
| `card` | Slate | `#252A33` | `#FFFFFF` | cards, secondary buttons, popups | – | – |
| `cardHover` | – | `#2C313B` | `#E9EDF5` | hovered row or secondary button | – | – |
| `field` | Abyss | `#15181F` | `#FFFFFF` | text fields, wells, tracks | – | – |
| `border` | Seam | `#343A46` | `#D3DAE6` | borders and separators | – | – |
| `text` | Frost | `#E8ECF4` | `#161A22` | text | 11.0 on cardHover | 14.9 on cardHover |
| `textMuted` | Mist | `#9AA3B2` | `#566072` | secondary text, quiet icons | 5.1 on cardHover | 5.4 on cardHover |
| `accent` | Ion Blue | `#1F6BFF` | `#1F6BFF` | the current thing: primary button, selection, focus ring, progress | 3.2 on card | 4.2 on window |
| `accentHover` | Ion Hover | `#3D82FF` | `#3D82FF` | accent while hovered | 4.0 on card | 3.3 on window |
| `accentPressed` | – | `#1A56D6` | `#1A56D6` | accent while pressed | – | – |
| `accentInk` | – | `#FFFFFF` | `#FFFFFF` | text and icons on the accent | 4.6 on accent | 4.6 on accent |
| `link` | Halo | `#9FE6FF` | `#1A56D6` | links, info icons, light accents | 9.5 on cardHover | 5.3 on cardHover |
| `danger` | Flare Red | `#E5484D` | `#E5484D` | error edges and tints (never body text) | 3.7 on card | 3.6 on window |
| `dangerText` | – | `#FF8A8E` | `#C2262E` | error text, destructive button label | 5.8 on cardHover | 5.0 on cardHover |
| `success` | – | `#3FD47F` | `#0F7A43` | done, connected | 6.8 on cardHover | 4.6 on cardHover |
| `warning` | – | `#FFC24D` | `#8A5300` | warnings, offline | 8.1 on cardHover | 5.4 on cardHover |
| `heroDayTop` | Ion Glow | `#1E4DFF` | `#1E4DFF` | hero card gradient, clear day (top) | – | – |
| `heroDayBottom` | Ion Field | `#0A2BD6` | `#0A2BD6` | hero card gradient, clear day (bottom) | – | – |
| `heroNightTop` | – | `#14309E` | `#14309E` | hero card gradient, night (top) | – | – |
| `heroNightBottom` | Ion Deep | `#04105E` | `#04105E` | hero card gradient, night (bottom) | – | – |
| `heroDullTop` | – | `#46587F` | `#46587F` | hero card gradient, overcast or wet (top) | – | – |
| `heroDullBottom` | – | `#273350` | `#273350` | hero card gradient, overcast or wet (bottom) | – | – |
| `heroInk` | – | `#FFFFFF` | `#FFFFFF` | text and icons on a hero card | 5.9 on heroDayTop | 5.9 on heroDayTop |
| `heroInkMuted` | – | `#DDE6FF` | `#DDE6FF` | secondary text on a hero card | 4.7 on heroDayTop | 4.7 on heroDayTop |
| `dataCold` | – | `#6CB2FF` | `#2F6BEA` | data: cold end of a range | 6.5 on card | 4.8 on card |
| `dataMild` | – | `#3FD47F` | `#139455` | data: middle of a range | 7.5 on card | 3.9 on card |
| `dataWarm` | – | `#FFC24D` | `#B87000` | data: warm | 9.0 on card | 3.9 on card |
| `dataHot` | – | `#FF6B70` | `#C9303A` | data: hot end of a range | 5.2 on card | 5.3 on card |
<!-- /tokens:colors -->
<!-- tokens:type -->
| Token | Size | Weight | Use |
| --- | --- | --- | --- |
| `fontDisplay` | 72 px | 300 | one big number per window |
| `fontTitle` | 24 px | 600 | page or hero title |
| `fontHeading` | 16 px | 600 | section and card headings, header bar |
| `fontBody` | 14 px | 400 | everything else |
| `fontCaption` | 12 px | 400 | secondary details, footers |
<!-- /tokens:type -->
<!-- tokens:spacing -->
| Token | px | Use |
| --- | --- | --- |
| `spaceXs` | 4 | icon to label, tight stacks |
| `spaceS` | 8 | between controls in a row |
| `spaceM` | 12 | between cards, inside rows |
| `spaceL` | 16 | card padding, window margin |
| `spaceXl` | 24 | between sections, wide window margin |
| `spaceXxl` | 32 | around empty states |
<!-- /tokens:spacing -->
<!-- tokens:radii -->
| Token | px | Use |
| --- | --- | --- |
| `radiusControl` | 8 | buttons, fields, rows |
| `radiusCard` | 12 | cards, banners, popups |
| `radiusWindow` | 14 | window corners (drawn by labwc) |
| `radiusHero` | 18 | hero cards; dock and launcher on the desktop |
<!-- /tokens:radii -->
<!-- tokens:motion -->
| Token | ms | Use |
| --- | --- | --- |
| `motionFast` | 90 | hover and press colour |
| `motionNormal` | 160 | switches, segments, popups |
| `motionSlow` | 260 | views and banners appearing |
<!-- /tokens:motion -->
