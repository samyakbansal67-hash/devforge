# CaptionKit — Complete Build Plan
### A Captik.in-style auto-caption SaaS — ₹0 running cost, no paid API keys, everything processed locally in the browser

> Goal: same features as captik.in (auto captions for Hindi / Hinglish / English videos, timeline editor, trending styles, watermark + paid removal) with a **better UI**, built entirely with **Claude (Fable 5)** writing the code, hosted on **Cloudflare's free tier**, and with **zero server-side video processing** — the video never leaves the user's device, so "delete after export" is automatic.

---

## 1. The one big idea that makes it free

Captik-style apps normally upload your video to a server, run a paid speech-to-text API (OpenAI Whisper API, Deepgram, AssemblyAI — all need API keys and cost money per minute), burn the captions in with FFmpeg on the server, and store the file. That costs money on every single video.

**We flip it: everything runs inside the user's browser.**

| Step | How Captik-style apps do it | How we do it (free) |
|---|---|---|
| Transcription | Paid cloud API (needs key) | **Whisper AI model running in the browser** via Transformers.js (WebGPU) — the model file is downloaded once and cached, inference is free forever |
| Caption rendering | Server FFmpeg | **Canvas overlay + WebCodecs** in the browser |
| Export to MP4 | Server FFmpeg | **WebCodecs hardware encoder + mp4-muxer** in the browser |
| Storage | Cloud bucket (costs money) | **Never stored.** File stays in browser memory / OPFS, wiped on export — true privacy |
| Hosting | VPS / AWS | **Cloudflare Pages** (free, unlimited bandwidth for static sites) |
| Unlock check (watermark) | Backend server | **Cloudflare Worker + KV** (free tier: 100,000 requests/day) |

Result: whether 10 users or 10,000 users caption videos, your infra bill is **₹0**. The only thing that ever touches your server is a tiny "has this user paid?" check.

### One honest correction to the plan
There is exactly **one** place a key is unavoidable: **taking payments**. UPI/card payments legally must go through a payment gateway (Razorpay / Cashfree / PhonePe PG). Opening a Razorpay account is **free** and the key is free — you only pay their ~2% cut *when you earn money*. So the product is still ₹0 to build and run; the payment key is free to get. There is no legal way to charge ₹9 without a gateway.

Everything else — transcription, captioning, export — genuinely needs **no API key at all**.

---

## 2. Tech stack (exact, all free)

| Layer | Choice | Why |
|---|---|---|
| Framework | **React 18 + Vite + TypeScript** | Fast dev, huge ecosystem, Claude writes it fluently |
| Styling | **Tailwind CSS + shadcn/ui + Framer Motion** | Modern dark UI better than Captik, smooth animations |
| State | **Zustand** | Simple store for editor state (segments, styles, playhead) |
| Transcription | **@huggingface/transformers (Transformers.js)** running `onnx-community/whisper-large-v3-turbo` (WebGPU) with `whisper-small` fallback (WASM) | Free, in-browser, supports Hindi + English + code-switched Hinglish, **word-level timestamps** |
| Audio extract | **Web Audio API** (`decodeAudioData` → 16 kHz mono Float32) | No FFmpeg needed just to get audio |
| Video decode/encode | **WebCodecs API** (`VideoDecoder`/`VideoEncoder`) + **mp4box.js** (demux) + **mp4-muxer** (mux) | Hardware-speed export in browser, no server |
| Caption drawing | **Canvas 2D** (captions drawn per-frame over video frames) | Pixel-perfect styles, karaoke word highlight |
| Fallback export | **ffmpeg.wasm** (only for old browsers) | Slower but works everywhere |
| Local files | **OPFS (Origin Private File System)** + in-memory | Nothing uploaded; auto-wiped |
| Hosting | **Cloudflare Pages** | Free static hosting, global CDN, custom domain |
| Micro-backend | **Cloudflare Workers + KV** (one worker, 3 routes) | Payment verify + export-credit ledger, free tier |
| Payments | **Razorpay Payment Links / Checkout** (free account) | UPI ₹9 payments, webhooks to the Worker |
| Auth (light) | Device ID + optional email magic link via Worker | No Firebase needed for v1 |
| Analytics | **Cloudflare Web Analytics** | Free, cookieless |

**Browser requirement:** Chrome/Edge/Brave on desktop & Android (WebGPU + WebCodecs). Safari/iOS gets the WASM + ffmpeg.wasm fallback (slower). Show a "use Chrome for fastest export" hint.

---

## 3. Architecture

```
┌────────────────────────── USER'S BROWSER (everything happens here) ──────────────────────────┐
│                                                                                              │
│  Upload video (stays local) ──► Web Audio: extract 16kHz mono audio                          │
│                                        │                                                     │
│                                        ▼                                                     │
│                    Whisper (Transformers.js, WebGPU, cached model)                           │
│                    → segments + WORD-level timestamps                                        │
│                    → language auto-detect (hi / en / mixed)                                  │
│                                        │                                                     │
│                                        ▼                                                     │
│   TIMELINE EDITOR  ◄──────────  caption store (Zustand)  ──────────►  STYLE ENGINE           │
│   drag word edges, edit text,                                        20 presets, live        │
│   split/merge, playhead sync                                         preview on canvas       │
│                                        │                                                     │
│                                        ▼                                                     │
│   EXPORT: WebCodecs decode ► draw frame + captions (+watermark if unpaid) on canvas          │
│           ► WebCodecs encode ► mp4-muxer ► download .mp4                                     │
│                                        │                                                     │
│                                        ▼                                                     │
│   after download: revoke blob URLs, clear OPFS, wipe memory  ✅ "video deleted"              │
└──────────────────────────────────────────────────────────────────────────────────────────────┘
                                         │  (only tiny JSON, never video)
                                         ▼
┌────────────── CLOUDFLARE (free) ──────────────┐
│ Pages  → serves the app (static)              │
│ Worker → POST /order   (create Razorpay link) │
│          POST /webhook (Razorpay confirms pay)│
│          GET  /credits (device unlock status) │
│ KV     → deviceId → { paidExports, tier }     │
└───────────────────────────────────────────────┘
```

---

## 4. Transcription: getting Hindi / Hinglish / English right

This is the make-or-break feature. Plan:

1. **Model:** `whisper-large-v3-turbo` (ONNX, ~800 MB q4 quantized, cached after first load) on WebGPU. Devices without WebGPU fall back to `whisper-small` (~250 MB). Show a one-time "Downloading AI model… (only once)" progress bar.
2. **Word timestamps:** Transformers.js supports `return_timestamps: "word"` — this gives the per-word timing needed for karaoke-style highlighting and the draggable timeline chips (exactly like Captik's orange word blocks).
3. **Language modes (user picks, default Auto):**
   - **Auto** — Whisper detects language per 30-sec chunk; handles code-switching.
   - **English** — force `language: "en"`.
   - **Hindi (हिंदी)** — force `language: "hi"`, output in Devanagari.
   - **Hinglish** — transcribe with `language: "hi"`, then run a Devanagari→Roman transliteration pass (small JS library, e.g. `@indic-transliteration/sanscript`, with a custom word-map for common words: *kya, hai, nahi, matlab, yaar, bhai…*). English words inside the speech pass through untouched. This gives the "ek aisi ChatGPT trick…" style Roman-Hindi captions creators actually want.
4. **Accuracy tricks (the "no errors" part, honestly):**
   - Chunked inference (30 s windows, 5 s stride) with overlap-merge — prevents cut words at chunk edges.
   - VAD (silence trimming via simple energy threshold) before Whisper — fewer hallucinated words on silent parts.
   - A post-pass dictionary for creator vocabulary (ChatGPT, Instagram, YouTube, subscribe, viral…) fixing common Whisper misspellings.
   - **Reality check:** no ASR on earth is 100% error-free — that's exactly why the timeline editor exists. Our promise in UI: "~95%+ accurate, tap any word to fix in one click." That's the same reality Captik lives with.
5. All of this runs in a **Web Worker** so the UI never freezes.

---

## 5. Editor UX (same features as Captik, better UI)

**Screens:** Landing → Editor → Export/Paywall.

Editor layout (mobile-first, like the screenshots but cleaner):

- **Top bar:** back, project name, remaining free minutes, Export button.
- **Preview:** video with live caption overlay; aspect chips `Original · 9:16 · 16:9 · 1:1 · 4:5` (crop/pad handled at export).
- **Transport:** play/pause, prev/next caption, undo/redo.
- **Timeline (the Captik signature, improved):**
  - Filmstrip thumbnails + time ruler.
  - **Word chips** below the strip — tap to seek, tap-and-hold to edit text inline, drag chip edges to retime, pinch to zoom timeline, swipe between segments.
  - Multi-select words → merge / split / delete / emphasize (color pop).
- **Bottom tabs:** `Edit · Captions · Style` (same trio, better icons and spring animations).
  - **Captions tab:** full transcript list, search & replace, language switch (Auto/EN/HI/Hinglish re-render is instant since transliteration is local), font size, position (top/middle/bottom draggable), max words per line (1–5 for the "one word pop" trend).
  - **Style tab:** the 20 preset gallery (below), each shown as a live animated thumbnail; one tap applies instantly to the whole video.

**Better-than-Captik touches:** glassmorphism dark theme, 120fps-feel springs (Framer Motion), instant style switching (no re-render — styles are draw-time), keyboard shortcuts on desktop, drag-and-drop upload, auto-save project to OPFS so a refresh doesn't lose work.

---

## 6. The 20 trending caption style presets

Each preset = JSON (font, weight, size, fill, stroke, shadow, background, animation, highlight rule, casing). All drawn on canvas, so one engine powers all 20.

| # | Preset | Look |
|---|---|---|
| 1 | **Hormozi** | Bold white, thick black stroke, current word in yellow, slight scale-pop |
| 2 | **Hormozi Green** | Same but green highlight + emoji auto-boost |
| 3 | **MrBeast** | Huge Komika/Obelix-style font, rainbow gradient on key words, shake on loud words |
| 4 | **Karaoke** | Word-by-word color fill left→right |
| 5 | **One-Word Pop** | One giant centered word at a time, scale-in |
| 6 | **Typewriter** | Characters type in with cursor |
| 7 | **Neon Glow** | Cyan/pink neon with outer glow, dark backdrop pill |
| 8 | **Podcast Clean** | Small lower-third, semi-transparent black pill, white text |
| 9 | **Bollywood** | Devanagari-friendly bold font (Mukta/Tiro Devanagari), gold gradient, sparkle on highlight |
| 10 | **Desi Meme** | Impact-style white with black stroke, top position |
| 11 | **Gradient Fill** | Animated purple→orange gradient text |
| 12 | **Highlight Box** | Current word gets a filled rounded rectangle behind it (Captik default look) |
| 13 | **Underline Slide** | Animated underline slides word to word |
| 14 | **Bounce** | Each word bounces in with overshoot |
| 15 | **Glitch** | RGB-split glitch flicker on word change |
| 16 | **Minimal Serif** | Elegant serif, fade-in, for luxury/finance content |
| 17 | **Comic Burst** | Comic font with burst shape behind emphasized words |
| 18 | **Blur Reveal** | Words un-blur as spoken |
| 19 | **Shadow Deep** | Long-shadow 3D extrude text |
| 20 | **Handwritten** | Marker font with slight rotation jitter per word |

Fonts: Google Fonts (free, self-hosted in the bundle — includes Devanagari families so Hindi never shows boxes). Ship 12 at launch, A/B the rest.

---

## 7. Watermark + pricing ladder (₹9 → ₹59 → …)

**Watermark:** a semi-transparent logo drawn on the canvas **only at export time** for unpaid exports. Preview is always watermark-free (feels premium, converts better).

**Pricing ladder (your model):**

| Step | Offer | Price |
|---|---|---|
| Free forever | Unlimited captioning + export **with watermark**, ≤ 2 min videos | ₹0 |
| First unlock | **First watermark-free export** (hook offer) | **₹9** |
| Pack | 10 watermark-free exports | **₹59** |
| Monthly | Unlimited watermark-free + 15-min videos + priority styles | **₹199/mo** |
| Yearly | Same, 2 months free | ₹1,999/yr |

**Flow:** Export tap → if no credits, paywall sheet → Razorpay Checkout (UPI) ₹9 → Razorpay webhook hits the Cloudflare Worker → Worker verifies signature, adds credit to `KV[deviceId]` → app polls `/credits`, sees credit, exports clean, decrements credit.

**Anti-abuse (keep it proportionate):** deviceId = random UUID in localStorage + soft fingerprint; credits are server-side in KV so devtools can't fake them; the watermark branch runs inside the export worker code. A determined dev can bypass any client-side gate — at ₹9 that's fine; don't over-engineer.

---

## 8. Privacy promise (your selling point)

- Video is opened via `<input type="file">` → stays as a local `File`/OPFS handle. **No upload ever happens** — there isn't even an upload endpoint.
- After export completes: `URL.revokeObjectURL()`, clear OPFS project files, drop references.
- Put it on the landing page: **"Your video never leaves your phone. We literally cannot see it."** No other Indian caption tool can honestly say this — it's your #1 differentiator, and it's *why* the product is free to run.

---

## 9. Build phases (with Claude Fable 5 doing the coding)

| Phase | Deliverable | Est. sessions |
|---|---|---|
| 1 | Vite+React+Tailwind shell, landing page, file open, video player | 1 |
| 2 | Audio extraction + Whisper worker + word timestamps (EN) | 1–2 |
| 3 | Hindi + Hinglish transliteration mode | 1 |
| 4 | Timeline UI: filmstrip, word chips, edit/retime/split/merge, undo | 2 |
| 5 | Style engine + 12 presets + live canvas preview | 2 |
| 6 | WebCodecs export + mp4-muxer + watermark + ffmpeg.wasm fallback | 2 |
| 7 | Cloudflare Worker (order/webhook/credits) + Razorpay + paywall UI | 1 |
| 8 | Aspect ratios, OPFS autosave, wipe-after-export, polish, deploy to Pages | 1 |

Roughly **10–12 focused Claude sessions** to a launchable v1.

---

## 10. Master prompt (paste this into Claude Code to start Phase 1)

```
You are building "CaptionKit", a 100% client-side auto-captioning web app
(a better Captik.in / Captions.ai for Indian creators). Non-negotiable rules:

ARCHITECTURE
- React 18 + Vite + TypeScript + Tailwind + shadcn/ui + Framer Motion + Zustand.
- NO backend for video/audio. The video file never leaves the browser.
- Transcription: @huggingface/transformers running whisper-large-v3-turbo ONNX
  on WebGPU (fallback whisper-small on WASM), inside a Web Worker,
  with return_timestamps:"word", chunked 30s windows with 5s stride.
- Language modes: Auto, English, Hindi (Devanagari), Hinglish
  (transcribe hi → transliterate to Roman with a custom common-words map).
- Export: WebCodecs VideoDecoder/VideoEncoder + mp4box.js demux + mp4-muxer,
  captions drawn per-frame on an OffscreenCanvas; ffmpeg.wasm only as fallback.
- Watermark drawn at export time unless the device has credits
  (checked via a Cloudflare Worker + KV; Razorpay ₹9 first unlock, ₹59 for 10).
- After export: revoke blobs, clear OPFS, wipe all video data.

UX (mobile-first, dark, premium)
- Screens: Landing → Editor → Export sheet.
- Editor: video preview with live caption overlay; aspect chips
  Original/9:16/16:9/1:1/4:5; transport bar; zoomable timeline with filmstrip
  and draggable word chips (tap=seek, hold=edit text, drag edge=retime,
  multi-select=merge/split/delete); bottom tabs Edit/Captions/Style.
- Style tab: preset gallery of caption styles defined as JSON
  (font, size, fill, stroke, shadow, bg pill, animation, highlight rule),
  applied instantly at draw time. Start with: Hormozi, MrBeast, Karaoke,
  One-Word Pop, Neon Glow, Highlight Box, Bollywood (Devanagari font),
  Podcast Clean, Bounce, Typewriter, Gradient Fill, Minimal Serif.
- Bundle Google fonts locally, including Devanagari (Mukta, Tiro Devanagari).

QUALITY BAR
- The UI must never freeze: all heavy work in Workers.
- Word-level karaoke highlight must be frame-accurate in preview and export.
- Autosave project state (captions, style, edits) to OPFS.
- TypeScript strict; small composable components; Zustand store for
  segments/words/style/playhead; undo/redo via zundo.

Start with Phase 1: project scaffold, landing page with drag-and-drop video
open, editor shell with video player and empty timeline, and the Zustand
store shapes for Word{ text, start, end }, Segment, StylePreset. Then stop
and show me the plan for Phase 2 (Whisper worker).
```

Then continue phase by phase ("Now do Phase 2…"), testing on a real Hindi/Hinglish reel after Phase 3.

---

## 11. Honest limitations to design around

1. **"100% no errors" is impossible** for any ASR (including Captik's paid APIs). Our answer: best local model + Hinglish post-processing + one-tap word editing. Market it as "smartest Hinglish captions with instant fixing", never "zero errors".
2. **First load downloads the model** (~250–800 MB, once, then cached). Show clear progress + "happens only once".
3. **iOS Safari** lacks WebGPU/WebCodecs maturity → slower WASM path. Recommend Chrome/Android/desktop at launch; iOS improves over time.
4. **Old/low-RAM phones** may struggle with large-v3-turbo → auto-pick whisper-small there (slightly lower accuracy, still good).
5. **Payments need a free Razorpay account** (KYC: PAN + bank account). Zero cost until you earn.
6. Long videos (>15 min) in-browser are heavy — cap free tier at 2 min, paid at 15 min for v1.

---

## 12. Launch checklist

- [ ] Domain on Cloudflare (e.g. `captionkit.in`), Pages project connected to this repo
- [ ] Worker deployed with `RAZORPAY_KEY_SECRET` as a Worker secret (never in frontend)
- [ ] Razorpay account + webhook → `https://api.captionkit.in/webhook`
- [ ] Test matrix: Hindi reel, Hinglish vlog, English short — on Android Chrome + desktop
- [ ] Landing page: "Video never leaves your phone" + 3 style demo videos
- [ ] Free tier limits wired (2 min, watermark)
- [ ] Cloudflare Web Analytics snippet
