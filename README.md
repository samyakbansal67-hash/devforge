# Rahat Balm — website

A single-file, dependency-free website for **Rahat Balm** (राहत), a homemade herbal balm.

- `index.html` — the entire site (HTML + CSS + JS inline). No build step.
- `assets/` — drop your product photography here.

Open `index.html` in a browser, or serve it: `npx serve .`

## Swapping the illustration for real photography

The hero and showcase currently use a hand-built SVG illustration of the jar so the page is
complete out of the box. To use real photos, replace each `<svg>` inside these two blocks:

| Location | Selector | Recommended image |
| --- | --- | --- |
| Hero | `.jar > svg` | `assets/rahat-hero.png` — jar on a warm surface, 1400×1600, transparent or paper background |
| Showcase | `.show svg` | `assets/rahat-jar.png` — straight-on pack shot, 1200×1600, transparent background |

Replace with:

```html
<img src="assets/rahat-hero.png" alt="Rahat Balm jar with mint and eucalyptus" width="1400" height="1600">
```

`img { max-width: 100%; display: block }` is already set globally, so it will scale correctly.

## Placeholders to fill before going live

Every unverified item is marked on the page with a dashed gold `Placeholder` pill. Search the
file for `class="ph"` to find them all:

- Price, jar size, batch size, city/state
- Full ingredient list and proportions (Ingredients section + FAQ)
- Age guidance for children
- Shelf life and storage
- Ordering, shipping and returns
- Email, WhatsApp number
- Real customer testimonials (the three cards in `#reviews`)
- Privacy / Terms / Shipping legal pages

## Things deliberately not claimed

No medical, curative or guaranteed-outcome claims appear anywhere. No certifications, awards,
customer counts or ratings are stated. The product is described as a herbal comfort product for
external use, with a disclaimer in the Uses section and in the footer.

## Wiring up

- **Buy buttons** — `#shop` and the CTA point at `#contact`. Point them at your store or payment link.
- **Contact form** — front-end only; the submit handler validates and shows a message. Connect it
  to your form handler (Formspree, Google Forms, your own endpoint) in the `<script>` at the bottom.
