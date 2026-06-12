# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

"에코 씨앗 성향 테스트" — a Korean interactive personality quiz built for the **에코 페스티벌 (Eco Festival)** booth. Visitors answer 6 questions and receive an "eco plant card" result. The experience is gamified with a **finite inventory**: each of the 6 plant types has limited stock, so the booth can hand out a bounded number of each result. Goal is experiential education about circular resources (순환자원).

The whole app is a **single static `index.html`** — inline `<style>` and inline `<script>`, no framework, no build step, no dependencies, no package.json, not a git repo. Everything lives in one file plus image/font assets in the project root.

## Running & deploying

There is no build. To preview, serve the directory as static files (do not rely on `file://` — the `localStorage` inventory and relative asset paths work, but use a server to mirror production):

```bash
python3 -m http.server 8000   # then open http://localhost:8000
```

Deployment target is **Docker Compose** serving these static files (e.g. nginx with the project root as web root). When adding the Docker setup, the container only needs to serve `index.html` + the referenced assets — no runtime, no app server.

Use the **playwright** (or chrome-devtools) MCP tools to verify interactions and catch visual regressions after any change. Always re-walk the full flow: start → 6 questions → result, plus the tie-breaker and sold-out paths (see below).

**Primary device is an iPad in landscape (가로 거치), so test at 1024×768 first.** At ≥820px the hero/result use the 2-column layout (same as desktop); below 820px they stack. Still spot-check desktop (1440) and a phone width (≤620) so the answer/meta grids collapse correctly.

## Architecture (the parts that span the file)

**Screen-based SPA.** Five `<section class="screen">` elements (`startScreen`, `quizScreen`, `hiddenScreen`, `resultScreen`, `inventoryScreen`). `showScreen(name)` toggles the single `.active` class. The `screens` and `els` objects near the top of the script cache all DOM references — add new screens/elements there.

**Quiz data is data-driven.** `types` (6 plant objects: bean/carrot/sunflower/tomato/lettuce/basil) and `questions` (6 questions, each answer maps to a type) drive everything. Each question awards +1 to the chosen type's score. To change copy/questions/results, edit these objects — do not touch render logic.

**Tie-breaker flow.** After 6 questions, if multiple types tie for the max score, `hiddenScreen` shows one extra "히든 문제" whose answers are the tied types' `hidden` strings. This path is easy to forget when testing.

**Inventory is the core mechanic — handle with care.**
- Persisted in `localStorage` under key `eco-seed-inventory-v1`. **Bumping this key resets every visitor's stock** — only do it intentionally.
- `TOTAL_PER_TYPE = 9` × 6 types = **54 total**. `TOTAL_PER_TYPE` is the single source of truth: a derived `TOTAL_RESULTS` const drives the inventory counts and the sold-out message, so changing `TOTAL_PER_TYPE` is enough (no hardcoded "54" left to sync). The inventory-screen count cards ship with `-` placeholders that `renderStatus()` fills on load.
- `showResult()` decrements stock. If the preferred type is sold out, `getAvailableType()` falls back to the next-best available type (and the result shows a "재고 소진" notice). If *all* types are sold out, it renders the sold-out screen instead of a card.
- **Tie-break ↔ sold-out interaction:** when the user resolves a tie on `hiddenScreen`, the picked type gets `scores[type] += 1` before `showResult()`, so if that pick is sold out the score-based fallback still respects their choice.
- Resetting stock is a user action (재고 초기화 button on the inventory screen).
- **The inventory/stock screen is ADMIN-ONLY and must stay hidden from visitors.** There is no visible button to it. Entry is a **2-second long-press on the tomato mark** (`#inventoryToggle`, now a decorative `<span aria-hidden>` with `pointerdown`→2000ms timer in the script). A normal tap does nothing. Don't reintroduce a tap/click handler or a labeled button — that would expose the stock + 재고 초기화 controls to participants.
- **Double-tap guard:** `chooseAnswer()` and the tie-break handler are gated by `tapAllowed()` (a ~300ms lock), so a fast double-tap on a kiosk can't double-count a choice / mis-decrement stock. Synchronous test loops that click answers with no delay will be blocked — space taps ≥300ms when scripting the flow.

## Known gotchas

- **Global color override:** `body, body * { color: var(--soft-text) !important; }`. Every text color is forced to `--ink` (#111) with `!important`. Any attempt to color text will silently fail unless you account for this rule — change it deliberately, not by adding more specific selectors. (Note: this is why the result-card `h2`'s intended white fill renders as heavy black outlined text — that's expected, not a bug.)
- **Local assets:** `tomato-mark.jpg` (decorative mark), `character-photo.jpg` (start character), and **self-hosted subset fonts** in `assets/fonts/YESMyoungjo-{Regular,Bold}.subset.woff2` (~78KB total, only the glyphs this booth uses — regenerate with `python3 -m fontTools.subset <full.woff> --text-file=index.html --flavor=woff2` if copy changes add new characters). `@font-face` lists the woff2 first with the jsDelivr CDN `.woff` as fallback; the two woff2 are `<link rel="preload">`ed. The Dockerfile COPYs `assets/`. Any new asset must keep an ASCII, space-free filename and its `src` updated in lockstep.
- **`_archive/` holds removed orphans** (old `다운로드 (15/16/17).jpg`, both `character-cutout-*.png`, the `Gemini_Generated_Image_*.png`, the local `fonts/` BareunDotum TTFs). They are NOT referenced and must not ship in the Docker web root — leave them in `_archive/` or delete.
- **Dead code was removed (2026-06):** the dormant `.version-reference`/`.version-clean` blocks, the CSS-drawn `.retro-character`, the unused `.type-icon` set, the never-wired `.tomato-open`/`.result-gate` "gate" interaction, and the two debug header toggle buttons (이전 토마토 / 그림 캐릭터) are all gone. The start character is the photo (`character-photo.jpg`); the result seed is the emoji (`type.icon`) inside `.result-seed`. Don't reintroduce these.

## Working conventions for this project

- **Incremental, regression-safe changes.** This is a live booth exhibit; features are added gradually. Before any change, analyze it from multiple angles and confirm existing flows (quiz, tie-break, inventory decrement, sold-out, reset) still work.
- **Use the `frontend-design` plugin for design work, but do not introduce un-requested styling** — specifically avoid Claude-Code-default aesthetics (e.g. arbitrary background-color choices). Match the existing neo-brutalist look (thick `--ink` borders, hard offset `box-shadow`s, the `--green`/`--yellow`/`--tomato` palette in `:root`) and change only what was asked.
