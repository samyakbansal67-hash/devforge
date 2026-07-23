# MASTER BUILD PROMPT — "CaptionKit"
### FINAL stack: client-side AI (free, no keys) + Cloudflare Pages (hosting) + **Supabase** (auth/db/webhooks) + **Razorpay** (UPI, INR) + **Gumroad** (international cards)
### Copy everything in the box below into Claude Code (Fable 5). It contains every screen, feature, style, language, price and rule. Build it phase by phase.

---

```
You are building "CaptionKit" — a production-quality, mobile-first web app that
auto-captions short videos for Indian creators (a Captik.in competitor with a
better UI). Build it completely, phase by phase, asking me nothing unless truly
blocked. After each phase: run the build, fix all TypeScript/lint errors, and
tell me how to test it.

════════════════════════════════════════════
0. HARD RULES (never violate)
════════════════════════════════════════════
- 100% client-side media pipeline. The user's video NEVER leaves the browser.
  No upload endpoint exists anywhere. Marketing line (use it everywhere):
  "Your footage is processed, rendered and deleted — nothing lives on our
  servers."
- Transcription and rendering use ZERO paid APIs and ZERO API keys — AI models
  run in the user's browser. The only external services are Supabase (free
  tier), Razorpay and Gumroad (free accounts; secrets live ONLY in Supabase
  Edge Function secrets, never in frontend code).
- All heavy work (transcription, export) runs in Web Workers / OffscreenCanvas.
  UI never freezes, target 60fps.
- After export download or project close: revoke blob URLs, clear OPFS media,
  null ArrayBuffers. Toast: "Video deleted from memory ✅".
- TypeScript strict. Small composable components. Vitest for logic.

════════════════════════════════════════════
1. STACK
════════════════════════════════════════════
- React 18 + Vite + TypeScript + Tailwind CSS + shadcn/ui + Framer Motion.
- Zustand (+ zundo for undo/redo) for editor state.
- TRANSCRIPTION (in-browser, free): @huggingface/transformers running
  Whisper ONNX in a Web Worker:
    • WebGPU → onnx-community/whisper-large-v3-turbo (q4)
    • fallback WASM → whisper-small
    • chunk_length_s 30, stride_length_s 5, return_timestamps "word"
    • one-time model download UI: "Downloading AI model — only once,
      then cached offline."
- EXPORT (in-browser, free): mp4box.js demux → WebCodecs VideoDecoder →
  OffscreenCanvas caption drawing → WebCodecs VideoEncoder → mp4-muxer
  (original audio passed through). ffmpeg.wasm as fallback for browsers
  without WebCodecs, with "slower export" notice. Quality: 720p / 1080p,
  4K on Editor+ plan (only when source ≥ 4K; warn about device RAM).
- AI HOOK GENERATOR (in-browser, free): WebLLM running Qwen2.5-1.5B-Instruct
  (or similar small model) locally — rewrites the first 30s transcript into
  3 hook options + a shooting brief. Lazy-download only when user opens it.
- BACKEND: Supabase (free tier)
    • Auth: email magic link + Google OAuth. App is usable WITHOUT login;
      login required only to buy/restore entitlements across devices.
    • Postgres tables:
        profiles(user_id, email, created_at)
        devices(device_id uuid, user_id nullable, created_at)
        entitlements(id, user_id/device_id, sku, status, expires_at,
                     source: 'razorpay'|'gumroad', payment_ref)
        usage(id, device_id, minutes_used, period_start)
        payments(id, provider, provider_ref, sku, amount_inr, status, raw)
      RLS: users/devices can read only their own rows; writes only via
      Edge Functions with service role.
    • Edge Functions (Deno):
        create-razorpay-order   { deviceId|userId, sku } → order id
        razorpay-webhook        verify HMAC signature → upsert entitlement
        gumroad-webhook         verify seller ping → upsert entitlement
        get-entitlements        → { firstCleanUsed, weekPassUntil, plan,
                                    planUntil, minutesLeft, maxQuality }
        consume-export / consume-minutes → atomic decrement
- PAYMENTS:
    • Razorpay Checkout (INR / UPI / cards / netbanking) for all Indian
      pricing. Support BOTH one-time payments (₹9, ₹59, pay-once monthly)
      and subscriptions (auto-renew ₹299/₹499/₹999, UPI Autopay).
    • Gumroad products mirror Starter/Editor/Pro in USD for international
      users ($4.99/$7.99/$14.99); gumroad-webhook grants the same
      entitlements. Show Gumroad option only when locale is non-Indian.
- HOSTING: Cloudflare Pages (frontend). Supabase hosts the functions/db.
  Provide deploy README: wrangler/pages config, supabase CLI migrations,
  secret setup (RAZORPAY_KEY_SECRET, GUMROAD_SELLER_ID).
- Fonts bundled locally (no CDN): Inter, Montserrat ExtraBold, Bangers,
  Caveat, Playfair Display + Indian scripts: Mukta (Devanagari),
  Tiro Devanagari Hindi, Baloo 2, Hind Madurai (Tamil), Hind Siliguri
  (Bengali), Hind Guntur (Telugu), Mukta Mahee (Gurmukhi), Baloo Tamma 2
  (Kannada), Manjari (Malayalam), Mukta Vaani (Gujarati), Baloo Bhaina 2
  (Odia). Captions must never render as boxes in any supported script.

════════════════════════════════════════════
2. LANGUAGES & SCRIPTS (the core differentiator)
════════════════════════════════════════════
Positioning: "Captions that get Hinglish right." Most tools are trained on
American English and mangle code-mixed speech; we run models tuned for it
and make every word editable.

- 22 Indian languages via Whisper: Hindi, Bengali, Tamil, Telugu, Marathi,
  Gujarati, Kannada, Malayalam, Punjabi, Odia, Urdu, Assamese, plus
  English and Auto-detect (code-switch aware). Expose the top 10 + English
  prominently; rest behind "More languages".
- THREE SCRIPTS FROM ONE TAKE (switch per project, one click, same timings):
    • Roman (Hinglish): transcribe language:"hi" (or detected lang) →
      transliterate native→Roman via @indic-transliteration/sanscript +
      a curated ~300-word creator-spelling override map (kya, hai, nahi,
      matlab, yaar, bhai, karo, dekho, zindagi, accha…). English/brand
      words (ChatGPT, Instagram, subscribe, viral, trick) keep English
      spelling.
    • Native script: Whisper native output (Devanagari, Tamil, Bangla…).
    • English translation: Whisper task:"translate" pass — word timings
      re-aligned proportionally to the original segments.
  Script switching is instant (all three computed once, cached on the
  project). Show the landing-page demo table:
      Speaker: "Basically yeh feature try karo, it actually works"
      Roman:   Basically yeh feature try karo, it actually works
      Native:  बेसिकली ये फीचर ट्राय करो, इट एक्चुअली वर्क्स
      English: Basically, try this feature. It actually works.
- Word-level force-alignment: every word carries start/end from Whisper's
  word timestamps; highlights land on the syllable. User can drag any word
  on the timeline if they disagree.
- Accuracy hardening: energy-threshold VAD before Whisper, overlap-merge at
  chunk edges, creator-vocab spell-fix dictionary, optional filler-word
  ("um/uh/matlab") strip toggle. Market as "99% accuracy, every word
  editable" — never "zero errors".

════════════════════════════════════════════
3. SCREENS & UX (dark, premium — better than Captik)
════════════════════════════════════════════
Theme: near-black #0A0A0C, amber #F5A302 accent, glass panels, rounded-2xl,
spring animations. Phone-first, excellent on desktop.

(a) LANDING
- Hero: "Captions that get Hinglish right." Sub: "Transcribes Hindi,
  Hinglish and 20+ Indian languages, lets you edit every word, exports up
  to 4K — and your video never leaves your device."
- CTA "Try it free" + "See the styles". Note: "No card needed · first
  watermark-free export ₹9".
- Stat row: 99% accuracy · 30+ styles · 22 languages · 4K export.
- Sections: Hinglish demo table (above) · language chips (हि தமி বাং తెలు
  ਪੰਜ EN) · animated style gallery · comparison table vs "typical caption
  tools" · pricing (§6) · FAQ · footer (Privacy/Terms/Support).

(b) EDITOR (core screen — Captik layout, refined)
Top bar: back, logo, quota pill ("1/2 min"), ⋮ overflow, yellow Export btn.
  ⋮ overflow (bottom sheet on mobile):
    • PROJECT NAME editable field (defaults to file name)
    • QUALITY segmented: 720p | 1080p | 4K(Editor+ only, else lock icon)
    • "Transcription left — X/Y min"
    • "✨ Remove watermark — ₹9" → paywall sheet (§6)
    • "Download SRT" (free on all plans, built from edited segments; also
      offer .vtt)
    • "Save project" (OPFS autosave every 5s as well)
    • "Help & shortcuts" modal (gestures + desktop keys)
Preview: PREVIEW label; aspect chips Original · 9:16 · 16:9 · 1:1 · 4:5
  (center-crop with draggable reframe, applied at export); <video> with
  caption overlay canvas synced via requestVideoFrameCallback; quality
  badge; watermark bug ("CaptionKit" pill, ~40% opacity) in preview and
  burned into exports for free users only.
Transport: seek bar 00:02───00:41 · prev-caption ⏮ · big yellow play ·
  next-caption ⏭ · undo ↩ redo ↪.
Timeline (make it feel native-app smooth):
  - filmstrip thumbnails with sprocket texture, time ruler, yellow playhead
    with diamond handle.
  - amber word-group chips (2–4 words, e.g. "Guys mujhe a…",
    "ek aisi ChatG…") sized by start/end.
  - gestures: tap=seek · long-press/double-tap=inline text edit ·
    drag edges=retime (50ms snap, 100ms min) · drag middle=move ·
    pinch=zoom · pan=scroll · multi-select → merge / split at playhead /
    delete / emphasize (per-word color override).
  - desktop keys: Space play, ←/→ frame, E edit, S split, M merge, Del,
    Ctrl+Z/Y.
Bottom tabs: Edit ✂ · Captions ☰ · Style 🎨
  - CAPTIONS tab: transcript list (tap=seek, inline edit) · Find & Replace ·
    LANGUAGE selector (Auto/EN/22 languages) · SCRIPT toggle
    (Roman/Native/English) · max words per line 1–5 · caption position
    (drag or Top/Middle/Bottom) · global size slider · capitalize toggle ·
    filler-strip toggle.
  - STYLE tab: gallery of 20+ presets (§4) as live animated thumbnails;
    tap = instant apply (draw-time styling, no re-render). "Customize"
    sheet: font, text color, highlight color, stroke, bg pill, shadow —
    saved to a Custom slot. Per-word overrides: tap word in preview →
    recolor / emphasize / resize that word only.

(c) HOOK GENERATOR (⚡ tab or button in editor)
  - Takes the first 30s transcript → local LLM produces 3 rewritten hooks
    + a 3-line shooting brief (e.g. "Yaar tune socha nahi hoga, 5 second
    mein…"). Copy buttons. Clearly labeled "runs on your device".

(d) EXPORT FLOW
  - Export sheet: quality, aspect, est. time, watermark status. Free user:
    "Export with watermark (free)" + "✨ Remove watermark — ₹9".
  - Progress: frame-accurate %, rotating tips, cancellable. Done:
    auto-download <projectname>.mp4, confetti, "Video deleted from
    memory ✅", WhatsApp/IG share nudges.

════════════════════════════════════════════
4. CAPTION STYLES (20 at launch, JSON-driven, one canvas renderer)
════════════════════════════════════════════
Preset schema:
  { id, name, font, weight, sizeRel, casing, fill, stroke{color,width},
    shadow{color,blur,offset}, bgPill{color,radius,pad}|null,
    highlight{mode:"color"|"box"|"underline"|"none", color},
    animation:"none"|"pop"|"bounce"|"karaoke"|"typewriter"|"fade"|
              "blur-reveal"|"glitch"|"shake"|"slide-underline",
    perWordJitter?, gradient?{stops[],angle,animated?} }

Ship (names chosen to match trends): 1 Hormozi · 2 Hormozi Green ·
3 Beast Mode · 4 Karaoke · 5 Word Pop (one giant word) · 6 Typewriter ·
7 Deep Glow (neon) · 8 Podcast Clean · 9 Delhi (Devanagari gold, sparkle) ·
10 Desi Meme (Impact, top) · 11 Prism (animated gradient) ·
12 Highlighted (box behind current word — the Captik default look) ·
13 Underline Slide · 14 Bubble (rounded pill per word, bounce) ·
15 Glitch · 16 Minimal Serif · 17 Comic Burst · 18 Blur Reveal ·
19 Deep Shadow (3D extrude) · 20 Handwritten (Caveat, jitter).
Preview canvas and export canvas share the SAME draw function —
what you see is exactly what exports. /dev/styles route renders all
presets over a sample clip for visual QA.

════════════════════════════════════════════
5. FREE TIER & QUOTAS (server-authoritative via Supabase)
════════════════════════════════════════════
Free: unlimited watermarked exports · 2 min transcription/month ·
all styles · SRT download · 1080p. Editing/styling/preview never costs
quota — only fresh transcription minutes do. Quota tracked per device
(uuid in localStorage) and merged into the account on login.

════════════════════════════════════════════
6. PRICING (exact copy — INR via Razorpay, USD mirror via Gumroad)
════════════════════════════════════════════
Tagline: "Pay per video. Or own the pipeline." + "No storage plans. Your
footage is processed, rendered and deleted."

• FIRST EXPORT OFFER — ₹9 (one per user):
  Paywall sheet copy:
    Title: "Remove the watermark"
    Body: "Your exports carry the CaptionKit bug until you remove it.
           One tap, UPI, done — and your video is processed then deleted.
           Nothing is stored."
    CTA:  [⚡ Remove watermark — ₹9]
    Under: "First export only · then ₹59 for a week of unlimited clean
           exports"
    Secondary: "👑 Starter — ₹299/mo · auto-renews · cancel anytime"
    Trust: "UPI · Google Pay · PhonePe · under 10 seconds · video deleted
           after render"
• WEEK PASS — ₹59 / 7 days: unlimited clean exports · 12 min
  transcription · 1080p · all styles. One-time UPI, no mandate.
• STARTER — ₹299/mo: unlimited clean exports · 60 min/mo · SRT ·
  5 custom fonts · 1080p. Two ways to pay: "Pay ₹299 once · 30 days ·
  no auto-renew" (default, most people pick this) OR "Auto-renew ₹299/mo".
• EDITOR — ₹499/mo (Most popular): 3 hrs/mo · up to 4K export ·
  10 custom fonts. Same pay-once / auto-renew choice.
• PRO — ₹999/mo: 8 hrs/mo · 4K · 30 custom fonts · 3 devices ·
  UPI Autopay.
• Yearly toggle: 12% off all monthly plans.
• Gumroad (auto-shown to non-Indian visitors): Starter $4.99 ·
  Editor $7.99 · Pro $14.99; webhook grants identical entitlements.
Footer line: "All prices in INR · No subscription? ₹9 first export, then
₹59 for a week · Cancel anytime · Payments via Razorpay (UPI, cards,
netbanking)".

Entitlement enforcement: watermark decision + quality cap + minutes are
fetched fresh from get-entitlements at transcription and export time.
Never trust client state. Custom fonts = user-uploaded .ttf/.woff2 stored
locally (count-limited by plan).

════════════════════════════════════════════
7. PRIVACY / DELETION (product promise, repeat everywhere)
════════════════════════════════════════════
- Media local only: File → OPFS → memory. "Save project" stores caption
  JSON + style only. Supabase stores only auth, payments, entitlements,
  minutes — never media, never transcripts.
- On export/close: wipe OPFS media, revoke blobs.
- Privacy page + landing + paywall all state: "Your video never leaves
  your device — processed locally, deleted after export."

════════════════════════════════════════════
8. QUALITY BAR / EDGE CASES
════════════════════════════════════════════
- Vitest: word grouping, retime clamping, transliteration map, SRT/VTT
  generation, entitlement logic, quota math.
- Handle: no speech detected · unsupported codec (ffmpeg.wasm transcode) ·
  no WebGPU (WASM path + notice) · low RAM (auto whisper-small) · tab
  closed mid-export (OPFS autosave recovers) · Safari/iOS (fallback path +
  "best on Chrome" hint) · offline after model cached (fully works).
- Lighthouse mobile ≥ 90 on landing.

════════════════════════════════════════════
9. BUILD ORDER (verify each phase before next)
════════════════════════════════════════════
P1  Scaffold + theme + landing page + file open + editor shell + player +
    store shapes (Word{id,text,start,end,emphasized}, Segment, Project).
P2  Whisper worker (EN) + word timestamps + progress UI + quota pill.
P3  22 languages + three-script engine (Roman/Native/English translate) +
    language & script UI + caption grouping + accuracy post-pass.
P4  Timeline: filmstrip, ruler, playhead, word chips + all gestures,
    undo/redo, Captions tab (list, find/replace, layout controls).
P5  Style engine + 20 presets + Style tab + Customize + per-word overrides.
P6  Export: WebCodecs pipeline, aspects, 720/1080/4K, watermark burn,
    SRT/VTT, ffmpeg.wasm fallback, wipe-after-export.
P7  Supabase: schema + RLS + auth + Edge Functions + Razorpay checkout +
    Gumroad webhook + paywall sheets + pricing page + entitlements wiring.
P8  Hook generator (WebLLM) + polish + /dev/styles QA + tests green +
    deploy configs (Cloudflare Pages + supabase migrations) + README.

Start with Phase 1 now.
```

---

## Setup you need before Phase 7 (all free to create)

1. **Supabase** — new project; run the migrations Claude generates; `supabase secrets set RAZORPAY_KEY_SECRET=… GUMROAD_SELLER_ID=…`.
2. **Razorpay** — free account (KYC: PAN + bank); create the SKUs (₹9, ₹59, ₹299, ₹499, ₹999 one-time + subscription plans); point webhook to the `razorpay-webhook` Edge Function URL.
3. **Gumroad** — free account; create Starter/Editor/Pro products; set ping/webhook to the `gumroad-webhook` function.
4. **Cloudflare Pages** — connect the repo, build command `npm run build`, add your domain.

Then paste the boxed prompt into Claude Code and go phase by phase ("Continue to Phase 2" …). Test with a real Hinglish reel after Phase 3 and feed any wrong words into the transliteration override map.

Full business/architecture reasoning: `CAPTION_SAAS_BUILD_PLAN.md`.
