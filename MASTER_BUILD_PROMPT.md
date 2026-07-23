# MASTER BUILD PROMPT — "CaptionKit"
### Copy everything inside the box below and paste it into Claude Code (Fable 5) to build the entire product. It contains every feature, screen, style, price, and rule.

---

```
You are building "CaptionKit" — a production-quality, mobile-first web app that
auto-captions short videos for Indian creators (a better Captik.in). Build it
completely, phase by phase, asking me nothing unless truly blocked. After each
phase, run the build, fix all TypeScript/lint errors, and show me how to test.

════════════════════════════════════════════
0. HARD RULES (never violate)
════════════════════════════════════════════
- 100% client-side media pipeline. The user's video NEVER leaves the browser.
  There is no upload endpoint anywhere in the codebase.
- Zero paid APIs, zero API keys for transcription/rendering. The ONLY external
  service is Razorpay (free account) for payments, and its secret lives only
  in a Cloudflare Worker secret — never in frontend code.
- All heavy work (transcription, export) runs in Web Workers /
  OffscreenCanvas. The UI must never freeze or drop below 60fps.
- After a successful export download: revoke all blob URLs, clear OPFS files,
  null out ArrayBuffers. Show a toast: "Video deleted from memory ✅".
- TypeScript strict mode. Small composable components. No dead code.

════════════════════════════════════════════
1. STACK
════════════════════════════════════════════
- React 18 + Vite + TypeScript + Tailwind CSS + shadcn/ui + Framer Motion.
- Zustand for state, zundo middleware for undo/redo.
- @huggingface/transformers (Transformers.js) for Whisper in-browser:
  - WebGPU available → onnx-community/whisper-large-v3-turbo (q4).
  - else WASM fallback → whisper-small.
  - chunk_length_s: 30, stride_length_s: 5, return_timestamps: "word".
  - Model download shows a one-time progress UI: "Downloading AI model —
    happens only once, then cached offline."
- Export pipeline: mp4box.js (demux) + WebCodecs VideoDecoder/VideoEncoder +
  OffscreenCanvas (draw captions per frame) + mp4-muxer (mux with original
  audio track passed through untouched). Fallback: ffmpeg.wasm for browsers
  without WebCodecs, with a "slower export" notice.
- Fonts bundled locally (no CDN): Inter, Montserrat ExtraBold, Bangers,
  Caveat, Playfair Display, Mukta (Devanagari), Tiro Devanagari Hindi.
- Deploy target: Cloudflare Pages (frontend) + one Cloudflare Worker + KV
  (payments/credits). Provide wrangler.toml and a deploy README.

════════════════════════════════════════════
2. SCREENS & UX (dark, premium, better than Captik)
════════════════════════════════════════════
Theme: near-black (#0A0A0C) background, amber/yellow (#F5A302) accent,
glass panels, rounded-2xl, spring animations (Framer Motion), haptic-feeling
micro-interactions. Fully responsive: phone-first, great on desktop.

(a) LANDING PAGE
- Hero: "Viral captions for Hindi, Hinglish & English reels — in one tap."
- Sub: "Your video never leaves your phone. We literally cannot see it."
- Big drop zone / "Choose video" button (accepts mp4/mov/webm, max 2 min free).
- Row of 6 animated style preview cards (looping CSS/canvas demos).
- Pricing section (see §5) and FAQ. No login required to start.

(b) EDITOR (the core screen — clone the Captik layout, refine it)
Top bar:
  - back arrow, app logo, remaining transcription quota pill (e.g. "1/2 min"),
    a "⋮" overflow menu, and a yellow Export (download icon) button.
  - "⋮" overflow menu (bottom sheet on mobile, popover on desktop) contains:
      • PROJECT NAME — editable text field (defaults to file name).
      • QUALITY — segmented toggle: 1080p | 720p.
      • "Transcription left — X/Y min" row.
      • "✨ Remove watermark — ₹9" (opens paywall sheet, §5).
      • "Download SRT" — free users see a lock icon → paywall; paid users
        download a valid .srt built from the edited segments. Also offer .vtt.
      • "Save project" — persists project JSON to OPFS (autosave every 5s too).
      • "Help & shortcuts" — modal listing gestures + desktop keys.
Preview area:
  - "PREVIEW" label, aspect chips: Original · 9:16 · 16:9 · 1:1 · 4:5.
    Changing aspect letterboxes/crops the preview (center-crop with draggable
    reframe) and applies at export.
  - Video renders in a <video> element with captions drawn on an overlay
    canvas, frame-synced via requestVideoFrameCallback.
  - "1080p" badge on the video corner. Watermark bug ("CaptionKit" pill logo,
    centered, ~40% opacity) shows in preview ONLY for free users, and is
    burned into exports for free users.
Transport row:
  - seek bar with current / total time (00:02 ─── 00:41).
  - prev-caption ⏮, big yellow play/pause, next-caption ⏭, undo ↩, redo ↪.
Timeline (signature feature — make it feel native-app smooth):
  - Filmstrip of extracted thumbnails with a sprocket-hole texture, time
    ruler (00:00, 00:02, …), vertical yellow playhead with diamond handle.
  - Below the strip: rounded amber "word-group chips" (2–4 words each,
    e.g. "Guys mujhe a…", "ek aisi ChatG…") positioned/sized by their
    start/end times.
  - Gestures: tap chip = seek there · double-tap / long-press = inline edit
    text with mobile keyboard · drag chip edges = retime (snaps 50ms,
    min 100ms) · drag middle = move · pinch = zoom timeline ·
    horizontal pan = scroll · multi-select mode → merge, split at playhead,
    delete, emphasize (highlight color override).
  - Desktop: same via mouse + keys (Space play, ←/→ frame, E edit, S split,
    M merge, Del delete, Ctrl+Z/Y undo/redo).
Bottom tab bar: Edit ✂ · Captions ☰ · Style 🎨 (yellow active indicator).
  - EDIT tab: the timeline tools above.
  - CAPTIONS tab:
      • scrollable transcript list (tap row = seek; edit inline),
      • Find & Replace across all captions,
      • LANGUAGE selector: Auto / English / हिंदी / Hinglish (see §3),
      • layout controls: max words per line (1–5), caption vertical position
        (drag on preview or Top/Middle/Bottom presets), global font size
        slider, "capitalize all" toggle, emoji auto-suggest toggle.
  - STYLE tab: gallery grid of the 20 presets (§4) as live animated
    thumbnails; tap = applies instantly to entire video (styles are
    draw-time, so switching is instant, no re-render). A "Customize" sheet
    allows overriding font, text color, highlight color, stroke, background
    pill on/off — saved as a "Custom" preset slot.

(c) EXPORT FLOW
- Tap Export → bottom sheet: chosen quality, aspect, estimated time,
  watermark status. Free user sees "Export with watermark (free)" +
  "✨ Remove watermark — ₹9".
- Progress screen with frame-accurate % bar and fun rotating tips; cancel
  supported. On completion: auto-download <projectname>.mp4, confetti burst,
  "Video deleted from memory ✅" toast, and share nudges (WhatsApp/IG).

════════════════════════════════════════════
3. TRANSCRIPTION (Hindi / Hinglish / English)
════════════════════════════════════════════
- Extract audio with Web Audio API → 16kHz mono Float32Array (no ffmpeg
  needed for this). Simple energy-threshold VAD trims long silences to
  reduce Whisper hallucination.
- Run Whisper in a dedicated Web Worker with progress callbacks
  ("Transcribing… 40%").
- Language modes:
  • Auto  → whisper auto-detect per chunk (handles code-switching).
  • English → force language "en".
  • Hindi  → force "hi", output Devanagari (render with Mukta font).
  • Hinglish → force "hi", then transliterate Devanagari→Roman using a
    transliteration lib + a curated override map (~300 words) for natural
    creator spellings: kya, hai, nahi, matlab, yaar, bhai, karo, dekho,
    paisa, zindagi, accha… English/brand words (ChatGPT, Instagram,
    subscribe, viral, trick, photo) pass through in English spelling.
- Post-processing: merge word list into caption groups of max-words-per-line;
  clamp overlaps; spell-fix dictionary for creator vocab; strip filler
  "um/uh" behind a toggle.
- Word data model:
    Word    { id, text, start, end, emphasized?: boolean }
    Segment { id, words: Word[], start, end }   // derived grouping
    Project { id, name, videoMeta, language, styleId, styleOverrides,
              aspect, quality, segments, wordsPerLine, position, createdAt }
- Free-tier quota: 2 transcription minutes per device per day (tracked
  locally + mirrored in KV). The top-bar pill shows "used/total min".
  Paid tiers raise it (§5). Editing/preview/styling never costs quota —
  only fresh transcription minutes do.

════════════════════════════════════════════
4. THE 20 STYLE PRESETS (JSON-driven canvas renderer)
════════════════════════════════════════════
One renderer, data-driven. Preset schema:
  { id, name, font, weight, sizeRel, casing, fill, stroke {color,width},
    shadow {color,blur,offset}, bgPill {color,radius,pad}|null,
    highlight {mode: "color"|"box"|"underline"|"none", color},
    animation: "none"|"pop"|"bounce"|"karaoke"|"typewriter"|"fade"|
               "blur-reveal"|"glitch"|"shake"|"slide-underline",
    perWordJitter?: boolean, gradient?: {stops[], angle, animated?} }

Presets to ship (all thumbnails auto-generated from the renderer):
 1 Hormozi        – 900 wt white, thick black stroke, yellow current word, pop
 2 Hormozi Green  – same, green highlight
 3 Beast Mode     – Bangers font, rainbow gradient keywords, shake on loud
 4 Karaoke        – left→right color fill of current word
 5 One-Word Pop   – single giant centered word, scale-in
 6 Typewriter     – chars type in with cursor
 7 Neon Glow      – cyan/pink glow, dark pill
 8 Podcast Clean  – small lower-third, translucent black pill
 9 Bollywood      – Tiro Devanagari, gold gradient, sparkle on highlight
10 Desi Meme      – Impact-style, white + black stroke, top position
11 Gradient Flow  – animated purple→orange gradient fill
12 Highlight Box  – filled rounded rect behind current word (Captik default)
13 Underline Slide– underline slides word to word
14 Bounce         – words bounce in with overshoot
15 Glitch         – RGB-split flicker on word change
16 Minimal Serif  – Playfair, fade-in, luxury/finance look
17 Comic Burst    – Bangers + burst shape behind emphasized words
18 Blur Reveal    – words un-blur as spoken
19 Deep Shadow    – long-shadow 3D extrude
20 Handwritten    – Caveat, slight per-word rotation jitter

Preview canvas and export canvas MUST share the exact same draw function so
what you see is exactly what exports.

════════════════════════════════════════════
5. MONETIZATION (exact copy + flow)
════════════════════════════════════════════
Free: unlimited edits/styles, exports carry watermark, 2 min/day
transcription, videos ≤ 2 min, SRT locked.

Paywall bottom sheet (dark glass, yellow CTA) — triggered by "Remove
watermark" or exporting or SRT while free:
  Title: "Remove the watermark"
  Body:  "Your exports carry the CaptionKit bug until you remove it.
          One tap, UPI, done — and your video is processed then deleted.
          Nothing is stored."
  CTA:   [⚡ Remove watermark — ₹9]
  Under CTA: "First export only · then ₹59 for a week of unlimited clean
          exports" + "Covers this one export — the ₹59 week pass keeps every
          export clean for 7 days."
  Secondary row: "👑 Starter — ₹299/mo · auto-renews · cancel anytime"
  Trust row: "UPI · Google Pay · PhonePe · under 10 seconds · video deleted
          after render"

Ladder logic (server-authoritative in KV):
  • ₹9  "first_clean"  → one clean export credit (only offered once per device)
  • ₹59 "week_pass"    → unlimited clean exports + SRT for 7 days,
                         transcription quota 10 min/day
  • ₹299/mo "starter"  → unlimited clean, SRT, 15-min videos, 60 min/day,
                         priority new styles. (Use Razorpay subscription link.)

Cloudflare Worker (Hono framework) routes:
  POST /api/order    { deviceId, sku } → creates Razorpay order, returns id
  POST /api/webhook  → verify Razorpay signature (HMAC with secret), then
                       KV.put credit/entitlement for deviceId
  GET  /api/credits?deviceId= → { firstCleanUsed, credits, weekPassUntil,
                       starterUntil, quotaToday }
  POST /api/consume  { deviceId, type } → atomically decrement on export
Frontend: deviceId = crypto.randomUUID() persisted in localStorage;
Razorpay Checkout JS opens UPI intent; poll /api/credits after payment.
Never trust client state for entitlements; watermark decision is fetched
fresh at export time. Rate-limit endpoints per IP. CORS locked to app origin.

════════════════════════════════════════════
6. PRIVACY / DELETION (product promise)
════════════════════════════════════════════
- Everything media is local: File → OPFS handle → decode in memory.
- "Save project" stores ONLY caption JSON + style + a reference to re-pick
  the file; never the video bytes beyond OPFS on the user's own device.
- On export complete or project close: wipe OPFS media, revoke blobs.
- Landing + paywall + footer all repeat: "Your video never leaves your
  device — processed locally, deleted after export."

════════════════════════════════════════════
7. QUALITY BAR / TESTING
════════════════════════════════════════════
- Vitest unit tests: word grouping, retime clamping, transliteration map,
  SRT/VTT generation, entitlement logic.
- A /dev/styles route rendering all 20 presets over a sample clip for
  visual QA.
- Handle: video with no speech (show "No speech detected"), files > limits,
  unsupported codecs (transcode via ffmpeg.wasm fallback), WebGPU absent,
  tab closed mid-export (autosave recovers project).
- Lighthouse mobile ≥ 90 for the landing page.

════════════════════════════════════════════
8. BUILD ORDER (do phases in sequence, verify each)
════════════════════════════════════════════
P1 scaffold + theme + landing + file open + editor shell + video player +
   store shapes.
P2 Whisper worker (EN) + word timestamps + quota pill + progress UI.
P3 Hindi + Hinglish transliteration + language selector + caption grouping.
P4 timeline: filmstrip, ruler, playhead, word chips with all gestures,
   undo/redo, captions tab (list, find/replace, layout controls).
P5 style engine + 20 presets + style tab + customize sheet + live overlay.
P6 export: WebCodecs pipeline, aspect crop, quality 1080p/720p, watermark
   burn, SRT/VTT, ffmpeg.wasm fallback, wipe-after-export.
P7 Cloudflare Worker + KV + Razorpay + paywall sheet + entitlements +
   overflow menu completed (project name, save project, help modal).
P8 polish: animations, empty/error states, share nudges, /dev/styles QA,
   tests green, wrangler deploy configs + README with exact deploy steps.

Start with Phase 1 now.
```

---

## How to use this

1. Open Claude Code in an empty folder (or a new repo).
2. Paste the entire boxed prompt above.
3. After each phase finishes, test it, then say **"Continue to Phase N+1"**.
4. Before Phase 7 you need two free things: a Cloudflare account (Pages + Workers + KV) and a Razorpay account (KYC: PAN + bank). Put the Razorpay secret in the Worker with `wrangler secret put RAZORPAY_KEY_SECRET`.
5. Test transcription with a real Hinglish reel after Phase 3 — tune the transliteration override map with any words it gets wrong.

The full business/architecture reasoning behind this prompt is in `CAPTION_SAAS_BUILD_PLAN.md`.
