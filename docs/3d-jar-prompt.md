# 3D model prompt — balm jar for the hero section

Attach the product photo as reference alongside this prompt.

## Primary prompt

Create a photorealistic 3D model of a small wide-mouth cosmetic glass jar containing herbal
balm, matching the attached reference photograph exactly.

GEOMETRY
- Squat cylindrical apothecary jar, wider than it is tall. Outer diameter 68 mm, total height
  58 mm. Wall thickness 3.5 mm. Heavy pressed-glass base 8 mm thick with a subtle concave
  punt underneath.
- Straight vertical side walls with a very slight outward taper toward the rim (about 1.5 degrees).
- Wide opening: inner mouth diameter 54 mm. A rolled, rounded thickened rim 4 mm tall that
  flares outward slightly, with a smooth bullnose top edge — not a sharp cut edge.
- Interior wall meets the base with a 6 mm fillet, not a hard corner.
- Jar shown OPEN, no lid.
- Balm fill sits about 6 mm below the rim, with a soft irregular mounded peak rising in the
  centre roughly 10 mm above the fill line — the natural swirl left when balm is scooped and
  set. Surface is soft and slightly glossy, with gentle ridges, not a smooth dome.
- Clean quad topology, subdivision-ready, real-world scale in millimetres, Z-up, origin at the
  centre of the base so it sits flat on the ground plane.

MATERIALS
1. Glass body — clear, colourless, physically based. Transmission 1.0, IOR 1.52, roughness
   0.04, thin-film absorption giving a faint cool green tint that deepens at thick edges and
   the base. Visible caustics through the base. No frosting.
2. Balm — warm off-white cream, base colour #F4EEDA. Subsurface scattering with a shallow
   radius (about 2 mm) and warm ivory scatter tint, so light passing through the glass gives
   the balm a soft waxy glow. Roughness 0.34, low specular. Slightly more translucent at the
   thin edges where it meets the glass wall.
3. Label — matte printed paper wrapped around the lower two-thirds of the jar, from 8 mm above
   the base to 14 mm below the rim. Roughness 0.85, no gloss, very slight paper grain normal
   map, 0.15 mm thickness so it reads as applied rather than painted on. A barely visible seam
   at the back. Artwork is a pale ivory-to-soft-green gradient with dark green botanical leaf
   illustrations clustering at the left and right edges, and centred type in this order:

     आरोग्य वर्धन              (small, dark green, company, at the top)
     ——— thin gold rule ———
     राहत बाम                  (large, near-black green, the product name)
     RAHAT BALM               (small caps, letter-spaced, mid green)
     ——— thin gold rule ———
     सर्दी-जुकाम और सिरदर्द में, राहत का एहसास।
     The Herbal Touch of Comfort   (italic serif, grey-green)

   IMPORTANT: ignore the product name printed on the reference photograph — that label is
   outdated. Use the text above. Take only proportions, layout and botanical style from the photo.
   Keep the label as a replaceable UV-mapped texture slot so the artwork can be swapped without
   touching the model.
4. Reference the attached photo for jar proportions, label placement and balm colour only.

LIGHTING
- Soft studio setup. Large rectangular key light at 45 degrees front-left and slightly above,
  broad enough to draw a long soft vertical highlight down the left side of the glass.
- Dimmer fill from front-right at roughly one-third key intensity to keep the right edge readable.
- A narrow rim light behind and above to separate the rim and catch the glass edge.
- Neutral warm white, about 5200K. Warm ivory studio HDRI for reflections, low intensity, so
  the glass picks up soft gradients rather than a busy environment.
- Soft contact shadow directly beneath the jar. No harsh cast shadows.

CAMERA
- 85 mm equivalent lens, low perspective distortion.
- Three-quarter view from about 12 degrees above the rim — high enough to see the balm surface
  and the inner wall, low enough that the jar reads as standing, not looked down on.
- Jar centred, filling roughly 70 percent of frame height.

OUTPUT
- Transparent background, no ground plane, no props, no text overlays.
- Clean and product-catalogue accurate, not stylised or cartoon.

## Export settings for the website

| Need | Format | Notes |
| --- | --- | --- |
| Interactive hero | `.glb` | Draco-compressed, under 4 MB. Textures 2048×2048 max, KTX2 if available. |
| Static fallback | `.png` | 1400×1750, transparent, for reduced-motion and no-WebGL viewers. |
| Turntable | `.webm` / `.mp4` | 4 s loop, 360 degrees, 30 fps, transparent if the format allows. |

## Turntable variant

Add to the primary prompt: Render a 360-degree turntable, 120 frames, jar rotating on its
vertical axis at a constant rate, camera and lighting locked. The label should pass fully
through frame so the front artwork is readable between frames 0 and 30.

## Cutaway variant (for an ingredients section)

Add to the primary prompt: Render a vertical cross-section cut through the jar's centre axis,
near half removed, showing the glass wall thickness, the balm body inside, and the base punt.
Cut faces shaded flat matte grey-green. Keep the front half fully intact and photorealistic.

## Integration notes

- The hero currently uses an inline SVG in `.jar`. Replace that `<svg>` with either an `<img>`
  pointing at the PNG, or a `<model-viewer>`/three.js canvas loading the GLB with the PNG as
  the `poster`.
- In a published Artifact, three.js must load from cdnjs and the `.glb` must ship as a
  supporting file — external asset hosts are blocked by the CSP.
- Honour `prefers-reduced-motion`: no autorotation for those viewers, show the PNG instead.
