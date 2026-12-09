# App redesign (feat/app-redesign) — progress

Branch `feat/app-redesign` from `fix/app-scale` (3eb4a4b), worktree `moa_app_wt/app-redesign`.
Plan: `moa_mobileapp/docs/redesign/MASTER_PLAN.md` (P8 then P9). Gap list: PARITY.md on `docs/app-redesign-parity`.

## P8 — theme, tokens, golden harness

- [x] Tokens pinned: `tokens/dc/tokens.json` (@moa/dc, moa_web 0cce6f6) + `tokens/app/tokens.app.json` (Figma-only values)
- [x] Fonts: DM Sans (variable, family `DMSansOpsz`, `FontVariation('opsz', size)` on every MoaType style since 14 Dec; was an opsz-14 cut), IBM Plex Mono 400/500/600, licences
- [x] Generator `tool/tokens/generate.dart` → `lib/core/design/tokens.g.dart` + staleness test
- [x] ThemeData light/dark (`MoaTheme`) + `MoaColors`/`MoaShadows` ThemeExtensions, ThemeMode.system (legacy look kept in both modes until P9, see Q1)
- [x] Golden harness `test/goldens/harness.dart` (frame size at 1x, light/dark, fonts loaded, real shadows, frozen clock 11 Dec 2026 10:15) + primitives in `lib/core/design/widgets`: MoaButton, MoaChip, MoaSearchField, MoaNextEventCard, MoaTabBar (iOS), MoaIcon; 22 goldens
- [x] Figma refs at 1x in `test/figma_refs` (15 PNGs, 168 KB) + `tool/pixel/pixel_compare.py` / `compare_goldens.sh` (club script + alpha flattening, small-image offsets, exact-colour check)
- [x] SCREENS.md: 119 frames + 117 dark = 236 rows, waits-on-backend from PARITY.md §1; primitives table with results

### Golden vs Figma (mean diff, bar 2.0)
Buttons 5.7–6.5, chips 4.9 / 8.4, search 3.6–5.0, next-event card 3.4 / 3.0 (dark), tab bar 2.3 / 1.3 (dark).
No tile off by more than ±1 px; borders, fills and radii match to the pixel; main colours exact. The rest is text
rasterisation (Figma vs Skia), which weighs most on small components. Next: try the compare on whole screens in P9
(text is a smaller share there), and decide Q4.

### How a screen pass goes (as done for H1)
1. Outline the frame with use_figma (children, auto-layout, texts); build missing DS pieces in `lib/core/design/widgets`.
2. A view widget that takes plain data (golden uses Figma's copy), a page that feeds it from the repositories.
3. `get_screenshot` the light and dark frames at maxDimension = frame height, save under `test/figma_refs/screen-<id>-*.png`; masks for status bar and pictures go in `test/figma_refs/masks.txt` (then blank them in the ref to keep it small).
4. Golden at the full frame size; `tool/pixel/compare_goldens.sh` until PASS; SCREENS.md row; commit.

### Resume here (14 Dec, after opsz, batch 8, T1 on route; f941942)
- Done this run: DM Sans at opsz = size (bf77540; every screen still passes, light avg 1.59 → 1.51, dark 1.87 → 1.82; MoaTag widths now a plain ceil); backend batch 8 wired, waits on deploy (a3f7a9b; section below); T1 on the Tickets tab + Saved tab (f941942). 60 / 236 done in code.
- Rule now: any `copyWith(fontSize:` / `fontVariations:` on a sans style ends in `.opsz` (scratchpad/p9/opsz.py adds it).
- Next, in order: T3 My ticket (+T3A Android) with paid self-cancel T6/T7 (B4#4 `GET/POST /tickets/cancel/{token}`; Q12 copy), T2 empty, T4 offline, T5 past (restyle PastEventsPage), T8–T10 certificates; explore (city list, B5#1, optional "Use my location"); profile (B4#8 leaderboard opt-out, #9 Download my data); email sign-in (B4#5); H2 on `GET /threads/feed/following` (B5#9); community; the rest.
- Open gap: `/events/list` rows carry no amount or ticket type (T1 rows say "Paid"/"Free").
- New this run: moa_feedback.dart (MoaIntroCard, MoaQuestionProgress, MoaScaleGrid, MoaChoiceCard, MoaSwitch, MoaSwitchCard, MoaCertificateArt), MoaStickyActions `backLabel`/`onBack`/`primaryIcon`, `moaSpacedSpan` (drop trailing letter spacing so Figma-fitting Bebas lines don't wrap), MoaEventRow `placeIcon`/`trailing`, tickets_view.dart (MoaTicketNextCard, TicketsView, TicketsGroup), icon eyeOff; scratch helpers tiles.py (worst tiles + bands) and vruns.py (vertical ink runs ref vs golden) in scratchpad/p9.
- Reusable now: MoaFormPage/MoaStepHeader/MoaTextField/MoaChoiceChips (moa_form.dart), MoaResultScaffold (public, `title` for a back bar), MoaStickyActions `above`, MoaAppBar `android`, CheckoutView/CheckoutPage, GuidelinesPage, MoaHugText.
- Scratch helpers: other agents share the scratchpad and overwrote edges.py once; keep yours in a private subfolder (this run: scratchpad/p9/: cmp.sh, e.sh + edges.py (row edge runs), rows.py, side.py, row.py (SCREENS row + count)).
- Figma: call create_session again; dump helpers used this run are inline JS (walk with mixed-safe fontName/fontSize; componentProperties for instance texts — Event Info Tile texts only show there).
- Scratch helpers (not committed, recreate in the scratchpad): cmp.sh <prefix> (pixel_compare with masks from masks.txt), side.py (ref|golden crop side by side), edges.py (non-bg runs down a column to spot ±1 px), row.py (SCREENS.md row + Progress count).
- Text: Figma rounds a 15/1.3 line to 19 (use height 19/15); hug-width trailing texts round up to whole px (`MoaHugText` in moa_sheet.dart; MoaChip uses it) or bodies wrap differently.
- Still old (white) feet on the event page: ticket, certificate, finish payment, cancelled, confirming payment; and the legacy sections between the facts and About. Their passes restyle them.
- Then: register flow (B4#7 guidelines agree), tickets + paid self-cancel (B4#4), explore, Saved screen (repository ready: `SavedEventsRepository.page`), profile (B4#8, #9), email sign-in (B4#5).
- Python with Pillow: `/Users/muhammedr/.pyenv/versions/3.11.11/bin/python3` (PATH's homebrew python3 lacks it).
- Helpers used for passes (scratch, not committed): blank the masks in a fresh ref (fill each masks.txt rect grey), per-tile diff listing, ink-row runs to find 1 px shifts. Run compare_goldens.sh twice right after --update-goldens (the first run can print a transient Traceback).
- Text widths: DM Sans 12 in Figma runs ~1 px wider than Skia's opsz-14 cut; hug-width boxes that cascade (club strip) round with ceil(w + 0.5).
- Bebas Neue draws caps whatever the case: views pass copy as given (no toUpperCase), so finders see the data's own words.
- Not touched yet: the old DiscoverHomePage / FollowingEventsPage / NoFollowingClubPage / NoNotificationPage files are now unused by Home (kept until the theme flip; delete then with their tests). EventVenueSection / _infoCard-style widgets are no longer used by the event page (EventVenueSection kept: other code/tests may use it).
- Direct API calls: none removed in this run (the event page's calls are unchanged; saved events went straight into a repository).

## Commands
- Regenerate tokens: `dart run tool/tokens/generate.dart` (after re-copying @moa/dc's tokens.json; keep the `$pin` line)
- Tests (targeted): `flutter test test/theme test/goldens`; re-record: `flutter test test/goldens --update-goldens`
- Compare: `PYTHON=<python with Pillow> tool/pixel/compare_goldens.sh`

## Next (P9)
- Android tab bar (Platform=Android 412x118) and the rest of DS / 14 Mobile app (App Bar, List Row, Sheet Header, Ticket List Item, …)
- Screens wave by wave per PARITY.md §9, each with a 393x852 golden + Figma ref light/dark

## Facts found

- Figma phone frames are **393x852** (iOS) and **412x915** (Android, section K), not 390x844. No tablet frames on page 420:1621. The golden harness uses 393x852 and 412x915.
- DM Sans variable font's default opsz is 9. Figma draws DM Sans at opsz = font size (web QUALITY_BAR_PIXEL.md §6), so every MoaType style carries `FontVariation('opsz', size)` and `TextStyle.opsz` (tokens.g.dart, extension MoaOpsz) re-applies it after a `copyWith` that changes the size or the variations. flutter_test renders the axis (probe: 12 px text 248.9 / 246.5 / 236.9 px wide at opsz 9 / 14 / 30). Any new `copyWith(fontSize:` or `fontVariations:` on a sans style needs `.opsz`.
- App buttons in Figma (Mobile Button 516:3759) use Bebas Neue 20/18, not DM Sans.
- Figma keeps icon strokes at 2 px when an icon is resized (16/18/22), so icons are path data with the stroke scaled back.
- The Design System masters only render light; dark refs come from instances in the · Dark frames (H1 tab bar, card, search).
- The Mobile Chip · Selected master exports with a #808080 border: its raw paint under `color/border/strong` is stale; instances in frames are #111827.
- flutter_test draws shadows as solid blocks by default; the harness switches real shadows on (`withRealShadows`).
- `*.g.dart` is gitignored; `lib/core/design/tokens.g.dart` has an exception so it is checked in.

## Owner answers (8 Dec)

- Q1 yes: the whole app flips to `MoaTheme.light()/dark()` as the last P9 step, before the one release.
- Q2 yes, later: keep `tokens/app/tokens.app.json`; keys to move into @moa/dc tokens.json (do not edit moa_web from here):
  colours `primary-hover button-ink on-button-ink ink-surface on-ink on-ink-muted badge on-badge scrim accent-hover accent-soft secondary-hover text-live text-demand status-demand text-error border-error on-danger border-on-secondary text-on-secondary-subtle qr qr-ink`;
  sizes `dc-radius-5xl dc-space-40/56/64/72/80/96/120`; elevations `pill float lift modal featured tab-bar tab-bar-android focus-ring field-halo`;
  type `button-md button-sm tab-label chip-label chip-count field-value card-title card-kicker body-relaxed body-strong`.
- Q3 expected (#6b7280 is the owner's call).
- Q4 rule for all products: a state passes when every box edge is within ±1 px, colours exact, copy identical and the mean ≤ 2.0 on the WHOLE SCREEN; text-width drift up to 2 px along a long line is allowed. Primitives: exact colours + ±1 px are the hard bar.

## P9 — screen passes

- [x] 1. Android tab bar (Platform=Android): goldens L/D, 1.42 / 1.08, pass
- [x] 2. Shell with 5 tabs: MoaTabBar in MainShell; /explore is a new tab route; Tickets=/events, Community=/clubs (+/network), Profile. Old pages end above the floating bar until their pass.
- [x] 3. Home: H1 For you DONE in code (L 1.45 / D 1.46, full 393x2510 frame). H0 Discover DONE in code (L 1.45 / D 1.56, 393x2265; new DS: MoaLocationChip, MoaQuickFilterChip, MoaSectionHead, MoaTopicTile, MoaPopularClubCard, MoaRail; topic/* colours + 6 type styles added to tokens.app.json). H2 Following + H3 no clubs DONE in code (L 1.76 / D 1.92; L 1.54 / D 1.55; MoaClubAvatar, MoaClubBubble, MoaFollowRow; followedClubsProvider). H6/H7 Notifications DONE in code (L 1.45 / D 1.71; L 0.90 / D 1.02; MoaAppBar, MoaNotificationItem, MoaListSectionHead; Lucide icons per type replace the emoji). H4 event day DONE in code (L 1.60 / D 1.54; MoaLiveBanner, MoaAgendaCard; eventAgendaProvider + eventLiveBannerProvider, read once per visit — the event page's live stream is not reused on Home). H5 guest DONE in code (L 1.54 / D 1.67; MoaSignInNudge, header's ink Sign in button; signed out the three tabs show, For you / Following open sign-in). H1A Android DONE in code (L 1.42 / D 1.31; event post poster is square up to 361 tall, then 361 — Figma's 380x361 on 412). Home done.
- [~] 4. Event detail: **E1 DONE in code (9 Dec)**: IndividualEventPage now draws EventDetailBody + MoaEventActionBar (MoaThemeScope; inline MoaAppBar with Share, Add to calendar, Save). Fed from the page's data: topics (tap → topic page) + interests as tags, host + followers + Follow/Following (followedClubsProvider + ClubFollowService), six fact tiles opening the old popups (eventTileDate/eventTileTime), About + Read more sheet, agenda slots + Full agenda sheet, speaker cards (profile page or person sheet) + All N sheet, venue card (Online event / Pinned on the map), Need help? rows opening guidelines and the contact/Get help sheets; the page's other sections (cohosts' Hosted by, High demand, People like you, QR, attended notes, feedback, live strip, quest, team, ticket types, store, rating) go between the facts and About; sponsors/partners/team/rails after Need help?. Register foot = MoaEventActionBar (short ticking countdown, "N of M left", price + "N spots", approval/waitlist notes above, "also join the waiting list" below, key event-register-button); the other feet (ticket, certificate, finish payment, cancelled) unchanged until their passes. Saved events (batch 4 item 6) wired: SavedEventsRepository + eventSavedProvider; the bookmark hides on a server without the routes. Golden L 1.82 / D 2.29 PASS (Q10). 280 event-page tests updated to the new copy (Date/Time/Registration fee tiles, sheets). Earlier note: E1 view built (`lib/features/events/presentation/redesign/event_detail_view.dart` EventDetailBody + `lib/core/design/widgets/moa_event.dart`: MoaTag, MoaOrgRow, MoaInfoTile/Grid, MoaPlainSectionHead, MoaAgendaSlot, MoaSpeakerCard, MoaVenueCard, MoaHelpRow, MoaEventActionBar; MoaAppBar inline + actions; icons bookmark/fileText/message). Golden L 1.82 PASS / D 2.29 (every edge within 1 px, colours exact; Skia draws light text on dark ~0.3 px bolder than Figma). NOT yet on the route: IndividualEventPage (3.5k lines) still draws the old body; next = feed EventDetailBody + MoaEventActionBar from `_page` in its build (keep its sheets/handlers), save via batch 4 item 6.
  **E2 DONE in code (10 Dec)**: L 1.58 / D 2.16. Online → "How to join" (venueTitle), "Link appears in your ticket after payment/you register"; tiles say Dates (start – end when the event spans days, `eventTileDates`), Fee (paid), Where (💻 Online); prices drop the space (₹199, ₹50,000 as Figma); a club's own logo art is 44 (initials stay 40); MoaEventActionBar takes an icon and can be a note-only bar (price/label null). The iPhone's unsold paid online event shows the note-only bar (key IosSaleBlockedNotice.noticeKey); Pay on web is held (Q11).
  **E3 DONE in code (10 Dec)**: L 1.00 / D 1.23. `showChooseTicketSheet` (redesign/choose_ticket_sheet.dart) opens from _openRegistrationForm when the event's types require a choice (not for a link-named hidden type); the chosen id goes to the form as extra `chosenTicketType` → EventFormPage.chosenTicketTypeId (preselected, picker hidden while it stays on sale). New DS `moa_sheet.dart`: MoaSheetFrame, MoaSheetHeader (grabber, Bebas title, x close), MoaRadioCard, MoaInfoNote, MoaSheetFooter, moaSheetScrim; icons x + info. Hug-width trailing text rounds up to whole px (Figma wraps the body there). Paid self-cancel note from `/events/info` `paid_self_cancel` + `paid_self_cancel_until` (waits on deploy; hidden when absent) — copy Q12.
  **E8 + E9 DONE in code (10 Dec)**: E8 L 1.87 / D 1.86, E9 L 1.63 / D 1.69. New DS `moa_result.dart` (MoaStickyActions, MoaOutlinedCard, MoaKeyValueRow, MoaStepRow), views `redesign/registration_result_view.dart` (RegistrationDoneView, RequestSentView), MoaAppBar.showBack, icons qrCode + send. E8 = RegSuccessfullPage (now Consumer): no auto-move to the ticket after 3 s (Figma has View ticket); date/place from eventPageDetailsProvider; the form adds extras `email` and `paid` (₹, no method: Razorpay's standard sheet doesn't tell the app which); thumb = EventPosterImage fallback (no poster in the success extras). E9 = RegistrationRequestPage when justSent + pending with a token: lede "<club> approves every seat for <event>. <emailed line>", steps (sent at "Today, 6:42 PM"; no review-time SLA exists so no "Usually within 48 hours"), Browse more events → /explore, Withdraw request (asks first; Figma adds it here, the old screen kept it on the registration's own page).
- [~] 5. Register flow (Razorpay sheet = approved diff; guidelines agree step)
  **E4 DONE in code (11 Dec)**: L 1.39 / D 1.97. New DS `moa_form.dart`: MoaStepHeader (back, 155 px progress, "Step 2 of 3 · Questions"), MoaFieldLabel ("(optional)" instead of a red *), MoaTextField + moaInputDecoration (52 tall, field line, 20 px icon), MoaChoiceChips, MoaFormPage (lime page in light / surface in dark, grass strip `assets/images/grass_strip.png` (1x export from Figma 457:2284) under the sticky ink button). MoaChip hugs its label to whole px (MoaHugText, was _HugText). EventFormPage: steps = ticket sheet (when chosen there) + questions + payment (when the order costs money); title "A few quick Qs" (no questions: "Your details"); lede "<club> asks these for <event>. Your name, college and number come from your profile."; name/email/phone/college Offstage while the profile gives all four (a refused submit opens them; WhatsApp boxes then say "On <number>."); QuestionField(moa: true): text/date/time as MoaTextField, radio + checkbox lists + selects up to 8 options as chips (single "I agree" box and longer selects stay); button "Continue" / "Continue to payment" / "Register" (key EventFormPage.submitKey). Differences: no leading icon and no helper under a question (the server sends neither; Figma's Team name has both).
  **E11 DONE in code (11 Dec)**: L 1.72 / D 2.04. `redesign/guidelines_view.dart`: parseGuidelines (bullet/numbered lines and paragraphs → rules; title = first line or the words before ":"/" - "), GuidelineRuleCard (icon picked from the rule's words; icons graduationCap/shieldCheck/camera added), MoaAgreeRow, GuidelinesView, GuidelinesPage (+ `ask`). MoaStickyActions takes `above` rows. B4#7 wired: EventInfo.guidelinesAgreement (`guidelines_agreement`), the event page passes `guidelines` + `guidelinesAgreement` to the form; the form opens the agree step after its own checks and sends `agrees_to_guidelines: true`; a 422 GUIDELINES_NOT_AGREED (older read) reads /events/info if needed, asks, and sends again. The event page's "Participant guidelines" row opens the page (view mode, no foot) instead of a sheet. Masked: "Read the full code of conduct" (no link field on the server; not drawn).
  **E5 DONE in code (11 Dec)**: L 1.53 / D 2.10. `payments/presentation/redesign/checkout_view.dart` (CheckoutView, CheckoutMethod upiApp/upiId/card/netbanking, CheckoutMethodRow, pay foot) + `checkout_page.dart` (CheckoutPage.open; event date/place/poster from eventPageDetailsProvider). The form opens it when the registration owes money (not where the phone can't sell: straight to the blocked failure); Pay runs RegistrationCheckout.pay with `method` → Razorpay `prefill.method` (upi/card/netbanking). Razorpay closed without paying: the checkout stays ("try again or pick another way"); back: the form's "place is held" note. Icons smartphone/wallet/creditCard/building/lock. Differences: no "Platform fee" line (no such field; lines = ticket × 1, code discount, add-ons; total = the server's pay_amount); "UPI ID" opens Razorpay at UPI (the VPA is typed in Razorpay's sheet).
  **E5A DONE in code (11 Dec)**: L 1.35 / D 1.91. MoaAppBar `android` (Platform=Android: 64 tall, Lucide arrow-left, title cardTitle 26 left at 52; actions on the right); CheckoutPage passes it on Android. Other pages keep the iOS bar until their Android passes.
  **E7 DONE in code (11 Dec)**: L 1.93 / D 2.26. `payments/presentation/redesign/payment_failed_view.dart` on the now-public MoaResultScaffold (`title` gives a back bar). RegistrationCheckout.pay `onDeclined`: a Razorpay error other than PAYMENT_CANCELLED hands its reason (responseBody error.description/reason, else message); CheckoutPage then shows E7 in place; Try again pays again, Pay another way / back returns to the ways to pay. Icon xCircle. Differences: the lede can't say why or how long the spot is held (Razorpay doesn't say "your bank declined"; no hold-time field): "The payment didn’t complete. Your spot is still held — try again or pay another way."; Reason row only when Razorpay gives one.
  **E6 DONE in code (12 Dec, Q13 (a))**: "Waiting for your UPI app" is Razorpay's own screen (approved difference). The app's confirming step (`showConfirmingPayment`) is now a full screen in E6's look (`payments/presentation/redesign/confirming_payment_view.dart`: clock badge, Bebas title, lede, "Checking with Razorpay" spinner row while it waits, summary card with event / amount / paying with when the caller knows them (the form does), OK foot when still confirming). Keys/copy unchanged (tests pass). Golden `app-E6-confirming-payment` L/D (no Figma ref: our copy).
  Earlier: E6 NOT built: with Razorpay's standard sheet the UPI wait happens inside Razorpay's sheet; the app only sees success/failure, then its own "confirming" dialog. Q13.
  **E10 DONE in code (12 Dec)**: L 1.79 / D 2.41. MoaWaitlistCard (moa_event.dart) in EventDetailBody's new `beforeFacts` slot when every ticket is sold out, the list is open and the person isn't in it ("hold the spot for <offer_hours> hours"); the foot's red strip says "Sold out · N people on the waitlist" + "You’d be #N" (B5 10a: `waitlist.waiting` (else the joinable types' `waiting`) and the type's `next_position`; "Sold out · waiting list open" without counts), price note "0 spots left", button "Join waitlist" (was JOIN THE WAITING LIST; tests updated). TicketType.waiting/nextPosition, EventTicketing.waiting/waitingCount/nextPosition (+ model test).
  **E12 DONE in code (13 Dec)**: L 1.91 / D 2.49 (Q14 bar kept; MoaTag adds 1 px per middle dot as Figma sets "·" wider, which fixed the tags row cascade). Earlier: L 2.03 / D 2.60 — every box edge within 1 px (tags row: the first tag 1 px narrower, cascades), colours exact, copy Figma's; the rest is text rasterisation on a text-dense frame. New DS: MoaAttendedCard (lime, check, certificate row: open / still to come / taken back, keys kept), MoaRecapSection (3 tiles 114+9+114+10+114, winner box), MoaEventActionBar `deadlineMuted`, icon download. Page: attended → card ("Placed 2nd in …" or "Checked in"; check-in time + team wait on D9) + recap (the event's rating "Rating · N"; show-ups/projects/winner wait on D9); attended AND ended → no facts, agenda, venue, help (as Figma); "Ended · Sat 14 Nov" tag first; foot = grey "This event has ended · Thanks for coming", "How was it? / Takes 30 seconds" + Rate this event (IndividualEventPage.rateKey) until rated, then View certificate when there is one; live room + games under it. Old congrats/position boxes, rating stars and the outlined Rate button removed (tests moved to the new copy).
  **E13 DONE in code (12 Dec)**: L 1.52 / D 1.68. `redesign/rate_event_sheet.dart` (RateEventView + showRateEventSheet): five faces (Bad…Loved it = 1–5; the picked face is 72 tall as drawn), "What stood out?" chips only when given (none until PARITY D11 adds `tags[]` to `POST /events/rate/{id}`), "Anything else? (optional)" → `review`, Submit (RateEventView.submitKey) waits for a face; the sheet stays open when sending fails. Copy difference: the note says "The club sees your rating and review." — Figma's "not your name" is untrue (clubs see who rated: people timeline, MCP `by`). Old emoji-cat sheet removed; tests moved.
  **E14 DONE in code (12 Dec)**: L 1.90 / D 2.49. SpeakerPage now draws `speakers/presentation/redesign/speaker_profile_view.dart` (MoaThemeScope, MoaAppBar "Speaker" + Share → myotherapp.in/speakers/{slug}). New DS: MoaStatRow (also under E12's recap), MoaEventRow (Figma "Explore Event Row": 88 poster, club, title, date/place lines, price pill, bookmark — for Explore/Saved next), MoaTalkRow, MoaTag `large` (13/140, 26 tall), icons mic + plus. Data: stats Talks (upcoming + past) + Followers (2.3k style); Speaking at = upcoming talks (event row; the talk title goes on the place line in quotes, no place/price on the speaker API); Past talks = talk title, event (or club) · Mon yyyy; links stay under About. Differences (Q15): no "Message" button (speakers can't be messaged) and no "Rating" tile (no per-speaker rating in the app API; D29's rating is admin-only). Follow/Following replace FOLLOW/UNFOLLOW (tests moved).
  **E15–E18 DONE in code (13 Dec; E16 waits on batch 8)**: E15 L 1.79 / D 2.07, E16 L 1.64 / D 2.07, E17 L 1.98 / D 2.23, E18 L 1.27 / D 1.47. The app already had a native survey (FeedbackSurveyPage on `/feedback/:eventId/:registrationId?k=`, opened from the event page through `feedbackRouteFrom`); it now draws `redesign/feedback_survey_view.dart` (FeedbackStepView, FeedbackScaleQuestion, FeedbackChoiceQuestion, FeedbackTextQuestion, FeedbackThanksView). New DS `moa_feedback.dart`: MoaIntroCard, MoaQuestionProgress, MoaScaleGrid, MoaChoiceCard (check/radio), MoaSwitch, MoaSwitchCard, MoaCertificateArt; MoaStickyActions `backLabel`/`onBack` (hugging ghost Back left of the primary) + `primaryIcon`; icon eyeOff. One question a page; choice questions in a row share one ("Questions 2–3 of 4"); rating = 1–5 points ("1 · Poor" … "5 · Great"), nps = 0–10. Intro "N quick questions about <event> / About M minutes" (no "finishing unlocks your certificate": the server doesn't gate certificates on feedback). Text answers cap at the server's 1000 (counter "n/1000"; Figma's 84/300 is masked: 80 characters). E18: "Thanks, <first name>!", "Your answers went to <club>." (+ "Your written answers arrive without your name." when sent anonymously); the certificate card shows when the event page passes the certificate's location (route extra `certificate`), View certificate opens it. Waits on batch 8 (field names provisional, re-check against BATCH8.md): choice kinds `single`/`multi` with `options[{key,label,note}]`, text `suggestions[]`, survey `anonymous_allowed` + submit `anonymous: true`; until then the switch and chips stay hidden and E16 never shows. Masks: E17 counter, E18 certificate art (stands for the club's design).
  **E1A DONE in code (13 Dec)**: L 1.77 / D 2.40. The event page passes MoaAppBar `android` on Android. `moaSpacedSpan` (moa_event.dart) drops the letter spacing after a title's last letter, as Figma does (Skia counted it and wrapped E1A's 380 px title). The golden keeps the drawing's foot (46 px under the button, as on iOS); a device uses its own inset (24 + 12).
- [~] 6. Tickets / my ticket
  **T1 DONE in code (14 Dec)**: L 1.68 / D 1.76. EventsPage (route /events, Tickets tab) = MoaThemeScope + TicketsHeader ("My tickets", search → EventSearchDelegate, UPCOMING / PAST / SAVED; one tab built at a time). Upcoming (UpcomingEventsPage): requests section, the first plain registration as TicketNextCard (countdown "Starts in N days", Show ticket → /tickets/{code}, Directions → Google Maps search when in person), "LATER" + TicketRow (MoaEventRow, QR → ticket) — `redesign/ticket_rows.dart` `isPlainTicket`; payment due / called off / details asked / revoked keep the old EventCard (a plain one turns into the old card if its page says it was called off). Past = old PastEventsPage under the new header until T5. Saved = `pages/saved_events_tab.dart` (SavedEventsRepository.page keyset, MoaEventRow bookmark unsaves). Differences: rows say "Paid"/"Free" (no amount or ticket type on `/events/list` rows; Figma "₹199 paid"/"Student pass"). Pre-existing failure (also on 1e27b6d): test/core/cache/saved_screens_test.dart "shows the saved copy at once, then the fresh one".
- [ ] 7. Explore (city list, optional "Use my location")
- [x] 8. Saved events (Tickets > Saved, 14 Dec; no own Figma frame)
- [ ] 9. Profile (leaderboard opt-out, Download my data)
- [ ] 10. Email + password sign-in
- [ ] 11. The rest

## Backend batch 8 (waits on deploy) — wired 14 Dec

Contracts: `moa_be_wt/scale-clubs-v2/docs/scale/BATCH8.md` (+ code in backend/app/api/live/service.py `my_survey_out`, events/recap.py).
- Speaker (E14): `rating {average, count, source}` → "Rating" tile (null or count < 3 hides it); `can_message` → "Message" (ghost button) → `speaker_message_sheet.dart` → `POST /speakers/{slug}/message {message, event_id: next talk}` (429 "Try again later"). SpeakersApi.message, SpeakerRating.
- E12 recap: `/events/info.recap` → EventRecap (domain/event_recap.dart): "Checked in 9:02 AM · Team X", "Showed up N" tile, "Winner: “team” — track". Projects tile: no field (not shown).
- E13: `rating_chips` → "What stood out?" chips (≤ 5) sent as `tags`; rating now via `EventRatingRepository` (data/event_rating_repository.dart). No "Show my name" tick on the sheet (Figma has none; ratings anonymous by default).
- E15–E18: `GET/POST /events/{id}/my-feedback` from the event page (route extra `mine: true`; 404/405 falls back to the link's form when a key is known). Real field names: `kind: choice` + `options: [String]` + `multiple` (the guessed `single`/`multi` + `{key,label,note}` and `anonymous_allowed`/`anonymous` are gone; objects still read). The switch shows when the form carries `show_name`; "Send without my name" on = `show_name: false`. Prefills `answers` to edit. Text `suggestions[]` has no server field (chips stay hidden).

## Owner answers (9 Dec, round 2)

- **Q1:** backend batch 9 item 9 adds `paid_amount` (+ `paid_amount_paise`) and `ticket_type_name` to `/events/list` rows. Wired as optional (`ticketRowPrice` in ticket_rows.dart): "₹199 paid", else the ticket's name ("Student pass"), else "Free"/"Paid".
- **Q2:** no "Show my name" tick on the rating sheet, as in Figma. Ratings go without the name. Accepted.
- **Q3:** batch 9 item 10 adds `recap.projects`. `EventRecap.projects`; the Projects tile shows only when the field is sent and above 0 (the server sends 0 for an event without a competition).
- Saved-screens test: already failing at 3eb4a4b (branch base): a test build's base URL has no /api/v1, so the fresh page 404'd. Fixed in 98420ea (route on the client's real base path; let the fresh row's called-off lookup land).

## Owner answers (14 Dec)

- **E17:** answers cap at 300 characters as Figma shows (`FeedbackSurvey.textLimit = 300`); the backend enforces it in batch 9.
- **E15:** per-event "Certificate after feedback" switch. When `/events/info` (route extra `certificateAfterFeedback`) or my-feedback has `certificate_after_feedback: true`, the intro says "About N minutes · finishing unlocks your certificate". Batch 9 adds the flag.
- **E1A:** 36 px on device is fine.

## Backend batch 4 contracts (waits on deploy)

Contracts: `moa_be_wt/scale-clubs-v2/docs/scale/BATCH4.md`. Not deployed: each call treats 404/405 as "not on this server" and hides/skips the feature.
- [x] B push-opened: `reportPushOpened` in notification_service.dart, on FCM taps, local-notification taps and the launch message (push_id only; never throws). Test: test/core/services/push_opened_test.dart.
- [~] 6 saved events (`PUT/DELETE /events/{id}/save`, `GET /user/saved-events?after&limit`, `GET /user/saved-events/ids?event_ids=` repeated param, reply `{saved: [ids]}`) — `lib/features/events/data/saved_events_repository.dart` + test; E1 bookmark DONE; Saved screen next
- [x] 7 guidelines agree (`guidelines_agreement` on the event; register body `agrees_to_guidelines: true`; 422 GUIDELINES_NOT_AGREED) — E11 agree step in the form (tests in event_form_page_test.dart)
- [ ] 5 email + password (`/users/register`, `/auth/email/send-code|verify`, `/auth/token`, `POST /auth/password/set`) — O2–O4 + Account "Add a password"
- [ ] 4 paid self-cancel (`GET/POST /tickets/cancel/{token}`: `refund {paid, fee, refund}`, `paid_cancel_until`, reason `deadline`, 502 REFUND_FAILED) — T6/T7
- [ ] 8 leaderboard opt-out (`PATCH /user/preferences {leaderboard_hidden}`, on `/user/profile/me`) — Profile
- [ ] 9 download my data (`POST/GET /user/data-export`, `GET …/{id}/download` → `{url, expires_in}`; 409 EXPORT_IN_PROGRESS / EXPORT_NOT_READY, 429 EXPORT_DAILY_LIMIT) — Profile

## Owner answers (9 Dec, later)

- **Q10 dark bar:** app dark screens pass at whole-screen mean ≤ 2.5, ONLY with every box edge ±1 px, exact colours and identical copy. Light stays ≤ 2.0. `tool/pixel/pixel_compare.py` applies 2.5 to `screen-*-dark.png`. E1 dark re-marked PASS (2.29).
- **Q9a:** the sticky foot follows the light frame; the dark frame's 34 px lift stays masked as a Figma slip.
- **Q9b:** speaker cards grow to fit long roles (`MoaSpeakerCard.grow`, default true; the rail takes the tallest card's height). Fixtures keep Figma's copy and the golden passes `speakerCardsGrow: false`, so it stays as drawn.

## Owner answers (10 Dec)

- **Q1 (E1 behaviour changes) accepted, as they follow Figma:** the fee shows twice (tile + foot), speaker cards are compact, "People like you" sits below the facts, topic tags are grey.
- **Q2 Add to calendar:** moved into the Date tile (tap the date → calendar; semantics label "Add to calendar"; a past or undated event's tile still opens the date popup). The app bar keeps only Share and Save, as in Figma.

## Owner answers (11 Dec)

- **Q11:** iOS keeps the safe line for paid online events ("This online event can't be bought in the iOS app"); no Pay on web link-out (App Store risk). Approved difference on that spot: mask it in the E2 golden.
- **Q12:** keep "Refundable until 48 hours before the event (gateway fee kept)". The backend adds `paid_self_cancel` + `paid_self_cancel_until` to `/events/info` in batch 6.
- Accepted differences: E8 without "· UPI", the generated poster (E8 thumb), E9 without the review-time line, the 44 px club logo.

## Owner answers (12 Dec)

- **Q13 (a):** E6 "Waiting for your UPI app" is Razorpay's own screen, an approved difference like the sheet. The app's "confirming your payment" dialog is restyled in E6's look.
- E4 / E11 / E5 / E7 differences accepted.
- **Payouts:** clubs without their own Razorpay keys are paid out by the platform. No app screen changes; the ticket self-cancel refund note stays "gateway fee kept".
- Backend batch 6 (`moa_be_wt/scale-clubs-v2/docs/scale/BATCH6.md`) puts `paid_self_cancel` + `paid_self_cancel_until` on `/events/info`.

## Owner answers (13 Dec)

- **Q14:** keep the bar (light ≤ 2.0, dark ≤ 2.5); work the screen down, don't loosen. E12 now passes (L 1.91 / D 2.49).
- **Q15a:** ratings become ANONYMOUS to clubs (backend batch 8). The app uses Figma's copy "The club sees your rating, not your name".
- **Q15b:** BUILD the speaker "Message" button (goes to the hosting club's inbox) and the per-speaker "Rating" tile (hidden when fewer than 3 ratings).
- Backend batch 8 (`moa_be_wt/scale-clubs-v2/docs/scale/BATCH8.md`, being written): speaker message + rating, D9 recap, D11 "What stood out?" chips, feedback API for native forms. Build behind "waits on backend" until it exists, then wire.

## Questions for the owner (open)

- (answered 13 Dec) **Q15 Copy/feature gaps on E13/E14.** (a) E13's note "The club sees your rating, not your name" is untrue (clubs see who rated in the people timeline and the MCP tool), so the app says "The club sees your rating and review." Make ratings anonymous on the server instead? (b) E14's "Message" button and "Rating" tile have nothing behind them; left out. Add a speaker contact route / public speaker rating, or keep them out?

- (answered 13 Dec) **Q14 Text-dense screens and the light 2.0 bar.** E12 (past event, attended) has every edge within 1 px, exact colours and Figma's copy, but lands at L 2.03 / D 2.60: Skia vs Figma text rasterisation on a short frame that is mostly text (E1, same parts but 2353 tall, is 1.82). Raise the bar for such frames (e.g. light 2.1 / dark 2.7 when geometry, colours and copy are exact), or keep the rows open?

- (answered 12 Dec) **Q13 E6 "Waiting for your UPI app".** Razorpay's standard sheet runs the UPI request (and its timer) itself; the app gets no "request sent / expires at" event. Options: (a) treat E6 as Razorpay's own screen (approved difference, like the sheet), and restyle the app's existing "we're confirming your payment" dialog in E6's look instead; (b) move to Razorpay's S2S/Custom UPI flow so the app can draw E6 (backend + Razorpay work). Default if no answer: (a).

- (answered 11 Dec) Q11, Q12.

- (answered above) **Q9 E1 slips.** (a) Figma's dark E1 lifts the sticky foot 34 px above the gesture bar while light runs it to the bottom; the app follows light, dark ref masked there. (b) Speaker card roles wrap to a 2nd line that runs past the card's foot ("Android engineer"); built as drawn (overflow visible). Grow the cards instead?
- (answered above) **Q10 Dark text weight.** flutter_test's Skia draws light-on-dark text ~0.3 px bolder than Figma's export (glyph widths and positions match). Text-heavy dark screens land above 2.0 (E1 dark 2.29, light 1.82) with geometry and colours exact. Accept a dark-mode bar of 2.5, or keep 2.0 and leave those rows open?

- **Q5 Discover's extra rails (H0).** Figma's Discover shows the place, WHAT'S ON, quick filters, event posts + "See all N events", topics and popular clubs only. The old page also had "From clubs you follow", This week, Clubs near / More clubs, Online, Popular and the clubs' latest posts. Default taken: follow Figma; posts = near events (else this week, else popular), clubs = near + further + most followed in one rail; the other rails are reachable through quick filters, the Following tab and Community. Quick filters keep "Near me" and "Calendar" after Figma's four (scroll). Topic tiles show the topic's image only when the server sends `icon_type: image` (no topic art exists on the server yet), otherwise the #edf0f7 tile. "18 events · 6 clubs near you this month": the server's counts are upcoming, so the app says "… near you" without "this month". OK?

- **Q6 Emoji in goldens.** flutter_test has no colour-emoji font, so 🔥 🚀 ✨ in club posts draw as empty boxes; on phones the system emoji font draws them (like the status bar). Default taken: mask emoji glyph boxes as system-drawn on H2 (dark is 2.02 without, 1.92 with). OK to treat emoji as an approved mask everywhere?
- **Q7 Following feed order.** PARITY G7 says merge events and posts by time; events come sorted by start date and posts by recency, so there is no shared clock. Default taken: alternate one post, one event (each list in its own order), pausing at a page boundary. Club posts get a title from their first line (else "New post"/"Poll"), since posts have no title field. The strip rings clubs that have a logo (no "has new posts" field exists).

- **Q8 Agenda slot padding (H4).** Figma pads the slot that is on now 10 px at the sides and the other slots 0 (their times touch the card's border). Built as drawn; say if the others should get 10 too.

## Questions for the owner (answered above)

- **Q5 (9 Dec): follow Figma on Discover** (old rails dropped; default taken stands).
- **Q6 (9 Dec): emoji masks approved everywhere** (flutter_test cannot draw colour emoji; system-drawn like the status bar).
- **Q7 (9 Dec): Following feed merges posts + events by CREATED time with one keyset cursor.** Backend batch 5 item 9 (`moa_be_wt/scale-clubs-v2/docs/scale/BATCH5.md`) adds/checks it; until then the app merges the two pages client-side by created time.
- **Q8 (9 Dec): agenda slot padding as drawn.**

- **Q1 Dark mode before screens are converted.** `ThemeMode.system` is on, but both `theme` and `darkTheme` are still the legacy ThemeData (with light/dark redesign tokens attached), so screens not yet redesigned never render half-dark. Converted screens wrap in `MoaThemeScope`. Default: swap the app to `MoaTheme.light()/dark()` as the last P9 step, before the one store release. OK?
- **Q2 App-only tokens upstream.** 22 colours, 8 sizes, 8 shadows and 10 type styles the app's Figma components use are not in @moa/dc `tokens.json` (list: `tokens/app/tokens.app.json`). Default: keep them app-side; propose moving them into @moa/dc so the app copies one file. OK?
- **Q4 Pixel bar on small components.** Text rasterisation alone keeps buttons/chips at mean 5–6 even with geometry and colours exact. Default: hold primitives to ±1 px + exact tokens + mean ≤ 2.0 on whole screens (as the club dashboard does), and report component means as information. OK?
- **Q3 Muted grey vs Figma.** Figma's `color/text/muted` is still #636b78; the app uses #6b7280 (owner decision). Golden-vs-Figma diffs on muted text are expected and accepted.
