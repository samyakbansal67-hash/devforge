# Handoff prompt

Paste everything below the line into Claude Code on your laptop as the first message.

---

I am continuing work on a website that was built in a previous Claude Code session.
Read `README.md`, `SETUP.md` and `index.html` before doing anything.

## The brand — get this exactly right

- **Company:** आरोग्य वर्धन / **Aarogya Vardhan** — a homemade Ayurvedic house that has been
  working in this field for many years.
- **Product:** राहत बाम / **Rahat Balm** — one product made and sold by Aarogya Vardhan.
- Company tagline: प्रकृति से प्राप्त, स्वास्थ्य का संवर्धन · "Homemade Ayurvedic"
- Product tagline: सर्दी-जुकाम और सिरदर्द में, राहत का एहसास। · "The Herbal Touch of Comfort"

Never write "Aarogya Vedas", "Raghya Vedas", "Aarogya Baam" or any other company name.
Never describe Rahat Balm as the brand or the company — it is a product of the company.
Some old product photos carry an outdated "आरोग्यबाम" label; ignore that text, it is wrong.

## What already exists

`index.html` is the complete site — HTML, CSS and JS inline, no build step, no dependencies.
Sections in order: top bar, nav, hero (3D jar), trust strip, Who is Aarogya Vardhan,
Why Aarogya Vardhan, the product, ingredients, benefits & uses, how to use, comparison,
testimonials, packs, showcase, CTA, FAQ, contact, footer. Plus a sticky mobile buy bar.

Design system, already set and derived from the company logo — do not replace it:
`#14301C` deep green, `#2F6B3C` leaf, `#5E9A6B` light leaf, `#7A5B2E` mortar brown,
`#FBF8EF` ivory ground, `#7E6110` text-safe gold, `#C9A227` decorative gold (never text).
Type: Fraunces (display), Tiro Devanagari Hindi (Hindi), Karla (body).
Full light and dark theme token sets. Motion is the subtle tier: 12px offset, 0.03s stagger.

Three design skills are in `.claude/skills/` and load automatically: `ui-ux-pro-max`
(searchable style/colour/type/UX database plus a pre-delivery checklist),
`web-interface-guidelines` (Vercel MUST/SHOULD/NEVER rules), `ui-design-workflow`.

## Task 1 — wire up the files I am adding

I am putting these in `assets/`:

| File | What it is | Where it goes |
| --- | --- | --- |
| `aarogya-vardhan-logo.png` | circular mortar-and-pestle emblem | nav, company section, footer |
| `aarogya-vardhan-workshop.jpg` | hands grinding herbs in a brass mortar | company section |
| `rahat-ingredients.jpg` | mint / eucalyptus / menthol / camphor flat-lay | band above the ingredient cards |
| `rahat-balm-jar.glb` | 3D model of the jar | hero, already wired |

The image slots already exist with `onerror` fallbacks. Confirm each one renders, then
remove the fallback once the real file is in place. Check the logo does not look cramped
at 42px in the nav — crop or pad the PNG if it needs it, and tell me if you do.

Regenerate the model JSON after cloning (see `SETUP.md` section 5) or point
`<model-viewer>` straight at the `.glb` if your server sends `model/gltf-binary`.

## Task 2 — fill the placeholders

Every unverified fact is marked with a dashed gold pill. Find them all with:

```bash
grep -n 'class="ph"' index.html
```

Ask me for each value rather than inventing one. Outstanding: price and jar size for all
three packs, full ingredient list, age guidance for children, shelf life and storage,
ordering/shipping/returns, email, WhatsApp number, city and state, real customer
testimonials, and the privacy/terms/shipping pages.

## Rules that must not be broken

1. **Invent nothing.** No ingredients, certifications, awards, customer counts, ratings,
   years of operation, or health claims. If I have not given you a value, it stays a marked
   placeholder. This is a health-adjacent product in India and false claims are a real
   legal risk, not a style preference.
2. **No medical claims.** The balm soothes and comforts. It does not treat, cure or prevent
   anything. Keep the disclaimers in the Uses section and the footer.
3. **Do not write testimonials.** Placeholders stay until I supply real reviews.
4. **Never put "Vaseline" on the site** — it is Unilever's trademark. If petroleum jelly is
   in the formula, call it petroleum jelly, and do not pair it with a "100% natural" claim.
5. **Verify, do not assert.** After any visual change, check 375 / 768 / 1024 / 1440px for
   horizontal scroll and overflow, check contrast in both themes, and keep tap targets at
   44px on mobile. Report what you measured.

## How I want you to work

Make the change, verify it, then tell me plainly what you did and what you could not do.
If something is blocked, say so rather than working around it silently. If you disagree
with something I ask for, say so once, then do it.

Start by reading the files, confirming the four assets are present and rendering, and
telling me what state the site is in.
