# Brand

The Little Arms logo is a close-up of a T. rex torso and its two little arms, in Rex's gradient. It's flat on purpose; no outlines, shading or gloss.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="brand/little-arms-lockup-dark.svg">
  <img alt="Little Arms" src="brand/little-arms-lockup-light.svg" width="400">
</picture>

## Files

<img alt="App icon" src="../packaging/icons/little-arms.svg" width="128"> <img alt="Mark" src="../packaging/icons/little-arms-mark.svg" width="128">

| File | Use it for |
| --- | --- |
| `packaging/icons/little-arms.svg` | The app icon. The dark tile is part of it. PKGBUILD installs it as the hicolor `little-arms` icon. |
| `packaging/icons/little-arms-mark.svg` | The mark on its own, on a transparent background. Inside the app (welcome, About) and anywhere a tile would look out of place. |
| `docs/brand/little-arms-lockup-dark.svg`, `-light.svg` | Mark and name side by side. `dark` goes on dark backgrounds, `light` on light ones. |
| `docs/brand/little-arms-stacked-dark.svg`, `-light.svg` | Mark above the name, for welcome and About screens. |

## Colour

The gradient runs bottom-left to top-right.

| Hex | Role |
| --- | --- |
| `#4fd4f8` | Cyan, gradient start |
| `#a35cf6` | Violet |
| `#e65ac0` | Pink |
| `#ff7e3a` | Orange |
| `#ffd84a` | Yellow, gradient end |
| `#14111f` | App icon tile |
| `#2a0b4a` | Claws |

## Type

The name is Adwaita Sans Bold with -0.02em tracking. The lockup files have the text converted to outlines, so they don't need the font installed. In the app, set headings in the system UI font in bold, the same way Rex does.

## Rules

- Keep it flat. No outlines, drop shadows or 3D shading.
- Don't darken or desaturate the gradient; it goes muddy fast.
- The gap line that separates the near arm from the chest is a cut-out, so it shows whatever is behind the mark. That's expected.
- Every SVG here has to render the same in librsvg, resvg and QtSvg. Check with `magick compare -metric RMSE a.png b.png null:`; anything under 0.01 is fine.

## Rebuilding

The app icon and mark are the source; edit them directly. The lockups are generated from the mark:

```sh
uv run scripts/brand-lockups.py
```

It needs resvg, ImageMagick and Adwaita Sans.
