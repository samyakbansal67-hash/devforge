# Aarogya Vardhan — website

A single-file, dependency-free website for **आरोग्य वर्धन / Aarogya Vardhan**, a homemade Ayurvedic
company, and its product **राहत बाम / Rahat Balm**.

## Brand architecture (do not confuse these)

| | Hindi | English | Role |
| --- | --- | --- | --- |
| Company | आरोग्य वर्धन | Aarogya Vardhan | The maker. Owns the logo, the seal, the copyright, the disclaimer. |
| Product | राहत बाम | Rahat Balm | One product made and sold by Aarogya Vardhan. |

Company tagline: *प्रकृति से प्राप्त, स्वास्थ्य का संवर्धन* · "Homemade Ayurvedic"
Product tagline: *सर्दी-जुकाम और सिरदर्द में, राहत का एहसास।* · "The Herbal Touch of Comfort"

Never use "Aarogya Vedas", "Raghya Vedas", or any other company name. Never describe Rahat Balm
as the brand or company — it is a product of Aarogya Vardhan.

- `index.html` — the entire site (HTML + CSS + JS inline). No build step.
- `assets/` — drop your product photography here.

Open `index.html` in a browser, or serve it: `npx serve .`

## Swapping the illustration for real photography

The hero and showcase currently use a hand-built SVG illustration of the jar so the page is
complete out of the box. To use real photos, replace each `<svg>` inside these two blocks:

| Location | Selector | Recommended image |
| --- | --- | --- |
| Hero | `.jar > svg` | `assets/rahat-hero.png` — jar on a warm surface, 1400×1600, transparent or paper background |
| Company crest | `<symbol id="crest">` | `assets/aarogya-vardhan-logo.png` — replace the inline `<use href="#crest"/>` with an `<img>` |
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

## Installed skills

`.claude/skills/` carries three design skills used to build and audit this site:

| Skill | Source | Used for |
| --- | --- | --- |
| `ui-ux-pro-max` | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | Searchable style / palette / typography / UX database + pre-delivery checklist |
| `web-interface-guidelines` | [vercel-labs/web-interface-guidelines](https://github.com/vercel-labs/web-interface-guidelines) | MUST/SHOULD/NEVER rules for accessibility, touch, forms, motion, performance |
| `ui-design-workflow` | ui-ux-pro-max-skill `design` skill | Structured design workflow |

Query the database directly:

```bash
python3 .claude/skills/ui-ux-pro-max/scripts/search.py "<query>" --domain style
python3 .claude/skills/ui-ux-pro-max/scripts/search.py "<query>" --design-system
```

Domains: `style`, `color`, `typography`, `ux`, `landing`, `product`, `icons`, `chart`, `gsap`, `stack`.

### Audit results recorded

- Contrast measured in both themes. `--muted` and `--gold` were darkened to `#63675A` and
  `#7E6110` so all body and label text clears WCAG AA 4.5:1 on both the paper and panel surfaces.
  `--gold-bright` (`#C9A227`) is decorative only — rules and marks, never text.
- Verified at 375 / 768 / 1024 / 1440px: no horizontal scroll, no overflowing containers.
- Tap targets meet the ≥24px baseline and ≥44px on mobile.
- `color-scheme` declared per theme; `touch-action: manipulation` and tap highlight set.
