# App redesign (feat/app-redesign) — progress

Branch `feat/app-redesign` from `fix/app-scale` (3eb4a4b), worktree `moa_app_wt/app-redesign`.
Plan: `moa_mobileapp/docs/redesign/MASTER_PLAN.md` (P8 then P9). Gap list: PARITY.md on `docs/app-redesign-parity`.

## P8 — theme, tokens, golden harness

- [x] Tokens pinned: `tokens/dc/tokens.json` (@moa/dc, moa_web 0cce6f6) + `tokens/app/tokens.app.json` (Figma-only values)
- [x] Fonts: DM Sans opsz 14 (cut from the bundled variable font, wght axis kept), IBM Plex Mono 400/500/600, licences
- [x] Generator `tool/tokens/generate.dart` → `lib/core/design/tokens.g.dart` + staleness test
- [x] ThemeData light/dark (`MoaTheme`) + `MoaColors`/`MoaShadows` ThemeExtensions, ThemeMode.system (legacy look kept in both modes until P9, see Q1)
- [ ] Golden harness + primitives (button, search field, chip, card, tab bar)
- [ ] Figma refs + `tool/pixel/pixel_compare.py`
- [ ] SCREENS.md

## Facts found

- Figma phone frames are **393x852** (iOS) and **412x915** (Android, section K), not 390x844. No tablet frames on page 420:1621. The golden harness uses 393x852 and 412x915.
- DM Sans variable font's default opsz is 9; @moa/dc renders at opsz 14, so the app ships a pinned opsz-14 cut (family `DMSans14`).
- App buttons in Figma (Mobile Button 516:3759) use Bebas Neue 20/18, not DM Sans.

## Questions for the owner

- **Q1 Dark mode before screens are converted.** `ThemeMode.system` is on, but both `theme` and `darkTheme` are still the legacy ThemeData (with light/dark redesign tokens attached), so screens not yet redesigned never render half-dark. Converted screens wrap in `MoaThemeScope`. Default: swap the app to `MoaTheme.light()/dark()` as the last P9 step, before the one store release. OK?
- **Q2 App-only tokens upstream.** 22 colours, 8 sizes, 8 shadows and 10 type styles the app's Figma components use are not in @moa/dc `tokens.json` (list: `tokens/app/tokens.app.json`). Default: keep them app-side; propose moving them into @moa/dc so the app copies one file. OK?
- **Q3 Muted grey vs Figma.** Figma's `color/text/muted` is still #636b78; the app uses #6b7280 (owner decision). Golden-vs-Figma diffs on muted text are expected and accepted.
