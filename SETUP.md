# Continue this project on your laptop

Everything lives in this repo — the site, the 3D model, the design skills, the docs.
Clone it and Claude Code picks up exactly where the web session left off.

## 1. Clone

Open a terminal on your laptop:

```bash
git clone https://github.com/samyakbansal67-hash/devforge.git
cd devforge
git checkout claude/bold-curie-rr5mic
```

That branch has all the work. `main` is still the old DevForge project — ignore it.

## 2. Open in VS Code

```bash
code .
```

Then open the Claude Code panel. It reads `.claude/skills/` automatically, so
`ui-ux-pro-max`, `web-interface-guidelines` and `ui-design-workflow` are available
immediately — nothing to install.

## 3. See the site

```bash
npx serve .
```

Open the URL it prints. Use a server, not a double-click — the 3D jar is fetched
over HTTP and `file://` blocks it.

## 4. Add your images

Drop these into `assets/` with these exact filenames and they appear with no code change:

| File | Image |
| --- | --- |
| `aarogya-vardhan-logo.png` | the circular mortar-and-pestle emblem |
| `aarogya-vardhan-workshop.jpg` | hands grinding herbs in the brass mortar |
| `rahat-ingredients.jpg` | mint / eucalyptus / menthol / camphor flat-lay |

Until a file exists the page degrades cleanly: the logo shows a built-in SVG crest,
the two photos remove themselves. No broken images either way.

## 5. Regenerate the 3D model JSON

`assets/rahat-balm-jar.glb` is committed. The page loads a base64 JSON copy of it,
which is gitignored because it is large and derived. Recreate it once after cloning:

```bash
python3 -c "
import base64, json
raw = open('assets/rahat-balm-jar.glb','rb').read()
json.dump({'format':'glb','name':'rahat-balm-jar','b64':base64.b64encode(raw).decode()},
          open('assets/rahat-balm-jar.json','w'))
print('ok')
"
```

If you self-host on a server that serves `.glb` with the `model/gltf-binary` type, you
can skip the JSON entirely and set the model source directly instead:

```html
<model-viewer class="mv" id="jar3d" src="assets/rahat-balm-jar.glb" ...>
```

...and delete the `fetch('assets/rahat-balm-jar.json')` block at the bottom of `index.html`.

## 6. Tell Claude Code where you are

First message in the new session:

> Read README.md and SETUP.md. We are building the Aarogya Vardhan website —
> आरोग्य वर्धन is the company, राहत बाम / Rahat Balm is its product. Continue from
> the branch `claude/bold-curie-rr5mic`.

## What is where

```
index.html                    the entire site — HTML, CSS, JS inline, no build step
assets/rahat-balm-jar.glb     the 3D jar model
assets/README.md              image filenames and fallback behaviour
docs/3d-jar-prompt.md         prompt used to generate the 3D model, plus variants
.claude/skills/               ui-ux-pro-max, web-interface-guidelines, ui-design-workflow
README.md                     brand architecture, placeholders, audit results
```

## Still outstanding

- 18 marked placeholders — search `index.html` for `class="ph"`
- Price and jar size for the three packs
- The three images above
- Real customer testimonials
- Wiring the buy buttons to a payment link and the contact form to an inbox
