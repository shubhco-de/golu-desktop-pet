# Golu 🐾 — Desktop Pet for Mac

Original chibi desktop pet (inspired by the desktop-pet format, not a copy of
any existing character). Golu lives at the bottom of your screen: walks, sits,
sleeps, dances, talks in Hindi speech bubbles, and reacts when you drag,
throw, or click him. No Dock icon — control him from the 🐾 menu-bar icon.

## Requirements (Shubh's Mac M5, 16GB RAM / 512GB — more than enough)
- macOS 13 (Ventura) or newer — M5 Macs ship newer, fine.
- To build: Xcode Command Line Tools (`xcode-select --install`, free, ~1-2GB)
  OR full Xcode from the App Store (free, bigger). Command Line Tools is enough.
- RAM/disk used by the app itself: a few MB. No GPU needed. No internet needed.
- Optional for public release later: Apple Developer account ($99/yr) for
  signing + notarization so other people can open it without warnings.

## Run it (on the Mac)
```bash
cd golu-desktop-pet
bash scripts/build-mac.sh
open dist/GoluPet.app
```
First launch of an unsigned app: **right-click GoluPet.app → Open → Open**.
If macOS still blocks: System Settings → Privacy & Security → "Open Anyway".

Dev run without packaging: `swift run` (from this folder; sprites load from
`Resources/sprites`).

## What he does (MVP)
- Walks left/right along the Dock/floor, sits, sleeps, dances, idles — on his own
- Drag him anywhere; throw him and gravity + bounce bring him down ("Phurr. Badtameezi! 😤")
- Click him: he reacts/dances
- Random Hindi bubbles: "Kaam karo, Shubh!", "Paani piya?", "Hook strong rakho!"
- Menu-bar 🐾: talk, dance, sleep/wake, size small/large, quit
- Always on top, follows across Spaces/fullscreen, transparent background

## Repo / framework
Per Shubh's tool framework: this folder is its own GitHub repo
(`shubhco-de/golu-desktop-pet`, private). `.github/workflows/build-mac.yml`
generates the sprites and builds `GoluPet-mac.zip` on GitHub's Mac runners on
every push to `main` — download it from the Actions tab, no local Xcode
needed. (Vercel/Supabase don't apply: native Mac app, no backend.)

## Sprites
Original character drawn programmatically: `python3 scripts/make_sprites.py`
regenerates all 8 poses in `Resources/sprites/` (idle, walk1, walk2, sit,
fall, dance, angry, sleep). Swap in AI-generated art later by replacing the
PNGs with same names (transparent, ~160x160 or larger square).

## Next ideas
- Sit on top of the active window's edge
- Voice (macOS TTS), reminders ("paani piya?" every hour)
- More poses/outfits, Adstra-purple hoodie variants, festival outfits
- AI chat bubble; viral product angle: "Golu — desktop bhai"
