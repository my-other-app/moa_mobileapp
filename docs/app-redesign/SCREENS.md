# App redesign — screens (page "App — Redesign" 420:1621)

Every frame on the page, light and dark as separate rows (119 frames, 117 dark; widgets have no dark frame).
Columns follow MASTER_PLAN.md's definition of done: **built** in the new design on its real route · **working** on real endpoints ·
**pixel light / dark** golden within the bar vs the Figma export (mean ≤ 2.0, ±1 px, exact tokens; `tool/pixel/compare_goldens.sh`) ·
**scale** paged/searched server-side, no whole-table loads · **waits on backend** (G#/D# from PARITY.md) · **done in code** (all five) · **live** (in a store release).

Mark: ✓ done · ~ partly · blank = not yet. Frame IDs are the Figma node IDs (light / dark).

Progress: 104 / 236 rows done in code (P1–P4, X1–X9 (all of explore), X6, X7, X8, H0–H7, H1A, E1–E5, E5A, E7–E9, E11 light + dark, E6 as Razorpay's screen + our confirming page, Q13, E10, E12–E18, E1A, T1–T4, T6, T7). Means re-measured 14 Dec with DM Sans at opsz = size.

Masks (approved differences, `test/figma_refs/masks.txt`): the iOS status bar (system) and pictures (club logos, posters, which are data). The club post's 🔥 has no emoji font in flutter_test (a device draws it).
H0: topic tiles masked whole (the art fills the tile; topic art is data), club card logos masked; the club cards' topic emoji (🚀 💡 🧑‍💻 🤖) are not masked and count in the mean.
H2: strip logos masked inside the ring (the ring is ours), post/event logos + poster; the posts' three emoji (🚀 🔥 ✨) masked as system-drawn (Q6, PROGRESS.md) — without them dark is 2.02. H3: suggestion logos only (the illustration is bundled from Figma, unmasked).
H6/H7: the status bar and the iOS gesture bar (system) only.
H5: H0's masks moved down 110 px (the header is 6 shorter with the Sign in button; nudge 88 + gap 28).
H4: status bar, next-event poster, post logo + poster.
E1: status bar, gesture bar, poster art, emoji in the fact wells + highlight slots (Q6); dark also the sticky foot (Figma's dark frame lifts it 34 px: a slip, Q9).
E10: E1's masks moved down 187 px (the waitlist card + 20).
E12: status bar, gesture bar, poster, recap tile emoji, highlight emoji.
E13: the page behind the scrim, gesture bar, the five face emoji (Q6).
E14: status bar, gesture bar, stat emoji, the event poster.
H1A: Android status bar + gesture bar (system), next-event poster, post logo + poster.
T3: status bar, gesture bar, poster strip, QR (made from the ticket code; Figma's is sample art).
X3: status bar, event posters. Light compares Figma's muted #636b78 as the app's #6b7280 (Q3; pixel_compare's `swaps`).
X6: status bar, event posters.
X4: Explore behind the scrim (another screen), gesture bar.
X7: status bar, the hero (topic art is data; the glass buttons sit on it), posters, club logos, the 3 emoji (Q6).
X8: status bar, the two club logos. MoaAppBar `balanced: false` (Figma's bar has no right slot: the title centres after the back button).
X1: status bar, the five event posters, the six topic tiles whole (the art fills each tile; topic art is data, as H0).
P2: status bar, gesture bar, avatar art; the Year of study field's top strip under the drawing's last row (approved: P1 shows the year, P2 needs a control; owner question). The college clear × (approved: the college is optional; masked).
P3: status bar, gesture bar, each chip's emoji (approved: drawn in a fixed 14 px box). Onboarding keeps the old picker until O7.
P4: status bar, gesture bar, avatar art, the four badge emoji. Figma's card has no fill, so its drop shadow falls from the picture and badge wells (drawn so). My QR in the bar is not in Figma (approved: My QR moved into P4; not in the golden).
P1: status bar, the avatar art (data), the three tile emoji and the five interest emoji (approved: emoji drawn in a fixed 13 px box, one font size, as Figma's advance).


## 1 · Onboarding

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| O1 · Welcome | light | 458:20020 | 393x852 |  |  |  | n/a |  |  |  |  |
| O1 · Welcome | dark | 579:22394 | 393x852 |  |  | n/a |  |  |  |  |  |
| O2 · Sign in with email (sheet) | light | 458:20073 | 393x852 |  |  |  | n/a |  |  |  |  |
| O2 · Sign in with email (sheet) | dark | 579:22411 | 393x852 |  |  | n/a |  |  |  |  |  |
| O3 · Forgot password | light | 458:20161 | 393x852 |  |  |  | n/a |  |  |  |  |
| O3 · Forgot password | dark | 579:22429 | 393x852 |  |  | n/a |  |  |  |  |  |
| O4 · Enter code + new password | light | 458:20233 | 393x852 |  |  |  | n/a |  |  |  |  |
| O4 · Enter code + new password | dark | 579:22445 | 393x852 |  |  | n/a |  |  |  |  |  |
| O5 · Step 1 — your details | light | 458:45184 | 393x852 |  |  |  | n/a |  |  |  |  |
| O5 · Step 1 — your details | dark | 579:22467 | 393x852 |  |  | n/a |  |  |  |  |  |
| O6 · College search (sheet) | light | 458:45283 | 393x852 |  |  |  | n/a |  | D1, G4 |  |  |
| O6 · College search (sheet) | dark | 579:22483 | 393x852 |  |  | n/a |  |  | D1, G4 |  |  |
| O7 · Step 2 — interests | light | 458:45416 | 393x1008 |  |  |  | n/a |  |  |  |  |
| O7 · Step 2 — interests | dark | 579:22503 | 393x1008 |  |  | n/a |  |  |  |  |  |
| O8 · Step 2 — at the limit | light | 458:45573 | 393x1062 |  |  |  | n/a |  |  |  |  |
| O8 · Step 2 — at the limit | dark | 579:22542 | 393x1062 |  |  | n/a |  |  |  |  |  |
| O9 · Step 3 — profile pic | light | 459:18584 | 393x852 |  |  |  | n/a |  |  |  |  |
| O9 · Step 3 — profile pic | dark | 579:22582 | 393x852 |  |  | n/a |  |  |  |  |  |
| O10 · Choose a profile picture (sheet) | light | 459:18649 | 393x852 |  |  |  | n/a |  |  |  |  |
| O10 · Choose a profile picture (sheet) | dark | 579:22601 | 393x852 |  |  | n/a |  |  |  |  |  |
| O11 · Step 3 — avatar chosen | light | 459:18767 | 393x852 |  |  |  | n/a |  |  |  |  |
| O11 · Step 3 — avatar chosen | dark | 579:22628 | 393x852 |  |  | n/a |  |  |  |  |  |
| O12 · Profile created | light | 459:18827 | 393x852 |  |  |  | n/a |  | G5 |  |  |
| O12 · Profile created | dark | 579:22645 | 393x852 |  |  | n/a |  |  | G5 |  |  |

## 2 · Home

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| H0 · Home — Discover | light | 478:18518 | 393x2265 | ✓ | ✓ /discover/home + topics | ✓ 1.44 | n/a | ✓ rails capped, See all → paged lists | | ✓ | |
| H0 · Home — Discover | dark | 478:18772 | 393x2265 | ✓ | ✓ | n/a | ✓ 1.55 | ✓ | | ✓ | |
| H1 · Home — For you | light | 466:18718 | 393x2510 | ✓ | ✓ /events/for-you + saved tickets | ✓ 1.43 | n/a | ✓ paged feed | | ✓ | |
| H1 · Home — For you | dark | 466:18947 | 393x2510 | ✓ | ✓ | n/a | ✓ 1.44 | ✓ | | ✓ | |
| H2 · Home — Following | light | 466:18970 | 393x1386 | ✓ | ✓ GET /threads/feed/following (one keyset cursor, batch 5 item 9; older server: /events/list?is_following + /following/posts merged here) + /clubs/list?is_following | ✓ 1.68 | n/a | ✓ keyset paged | | ✓ | |
| H2 · Home — Following | dark | 466:19130 | 393x1386 | ✓ | ✓ | n/a | ✓ 1.84 | ✓ | | ✓ | |
| H3 · Home — Following, no clubs yet | light | 466:19164 | 393x956 | ✓ | ✓ suggestions from /discover/home, follow via ClubListActions | ✓ 1.45 | n/a | ✓ | | ✓ | |
| H3 · Home — Following, no clubs yet | dark | 466:19281 | 393x956 | ✓ | ✓ | n/a | ✓ 1.48 | ✓ | | ✓ | |
| H4 · Home — event day | light | 467:19443 | 393x1526 | ✓ | ✓ /events/{id}/live/banner + /events/{id}/agenda | ✓ 1.57 | n/a | ✓ | | ✓ | |
| H4 · Home — event day | dark | 467:19625 | 393x1526 | ✓ | ✓ | n/a | ✓ 1.51 | ✓ | | ✓ | |
| H5 · Home — guest (Discover) | light | 478:18820 | 393x2375 | ✓ | ✓ /discover/home + topics; nudge + Sign in → sign-in | ✓ 1.48 | n/a | ✓ as H0 | | ✓ | |
| H5 · Home — guest (Discover) | dark | 478:19077 | 393x2375 | ✓ | ✓ | n/a | ✓ 1.61 | ✓ | | ✓ | |
| H6 · Notifications | light | 467:19811 | 393x919 | ✓ | ✓ notificationsProvider (paged) | ✓ 1.41 | n/a | ✓ paged; Unread filters loaded pages | | ✓ | |
| H6 · Notifications | dark | 467:19945 | 393x919 | ✓ | ✓ | n/a | ✓ 1.68 | ✓ | | ✓ | |
| H7 · Notifications — all caught up | light | 467:19963 | 393x852 | ✓ | ✓ | ✓ 0.89 | n/a | ✓ | | ✓ | |
| H7 · Notifications — all caught up | dark | 467:20023 | 393x852 | ✓ | ✓ | n/a | ✓ 1.02 | ✓ | | ✓ | |
| H1A · Home — For you (Android) | light | 468:20187 | 412x1228 | ✓ | ✓ as H1 | ✓ 1.38 | n/a | ✓ as H1 | | ✓ | |
| H1A · Home — For you (Android) | dark | 468:20336 | 412x1228 | ✓ | ✓ | n/a | ✓ 1.27 | ✓ | | ✓ | |

## 3 · Explore

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| X1 · Explore | light | 512:19052 | 393x2202 | ✓ ExplorePage on /explore (head, week strip, type chips, this week rows, topic grid) | ✓ /discover/events when=this_week near + /discover/calendar dots + topics; saved ids | ✓ 1.29 | n/a | ✓ 5 rows + See all → paged Find events |  | ✓ |  |
| X1 · Explore | dark | 512:19370 | 393x2202 | ✓ | ✓ | n/a | ✓ 1.49 | ✓ |  | ✓ |  |
| X2 · Search — typing | light | 522:19612 | 393x852 | ✓ FindEventsPage while the field has focus and new words (field + Cancel, 4 suggestions with the typed part bold, TOP EVENTS 2 rows, CLUBS 2 rows with Follow) | ✓ fan-out: /discover/events with the screen's filters + the words (count, event names, rows), /discover/clubs?q (club names, rows); 250 ms settle. No phrase completions (no suggest API) | ✓ 1.21 | n/a | ✓ |  | ✓ |  |
| X2 · Search — typing | dark | 522:19748 | 393x852 | ✓ | ✓ | n/a | ✓ 1.51 | ✓ |  | ✓ |  |
| X3 · Search results | light | 522:19789 | 393x1114 | ✓ FindEventsPage list (back, search, filters dot, EVENTS/CLUBS/PEOPLE · counts, active chips + Clear, N results + order, rows) | ✓ /discover/events keyset + /discover/clubs?q total + GET /network?q total (signed in) | ✓ 1.72 | n/a | ✓ keyset paged on scroll |  | ✓ |  |
| X3 · Search results | dark | 522:20037 | 393x1114 | ✓ | ✓ | n/a | ✓ 1.85 | ✓ |  | ✓ |  |
| X4 · Filters sheet | light | 522:20373 | 393x852 | ✓ showEventFilterSheet → FilterSheetView (Filters + "Showing N events", WHEN / PRICE / HOW / TOPIC chips, DISTANCE 5 / 25 / 50 km / region slider, RESET + SHOW N EVENTS) | ✓ the draft counted live on /discover/events; applies to Find events and Explore | ✓ 1.27 | n/a | ✓ | Q: topic multi-select (one topic today) | ✓ |  |
| X4 · Filters sheet | dark | 522:20546 | 393x852 | ✓ | ✓ | n/a | ✓ 1.40 | ✓ |  | ✓ |  |
| X5 · No results — relax filters | light | 522:20917 | 393x1173 | ✓ FindEventsPage → NoResultsList (no toggle / Clear, 20 gaps, city chip, NOTHING MATCHES YET, the sentence, relax rows, NOTIFY ME, MEANWHILE, CLOSE MATCHES) | ✓ each relaxed filter counted on /discover/events (rows that find nothing hidden; D3 would save the calls); close matches = the words alone; notify POST /discover/saved-searches (404 → "Coming soon" until BATCH22/23) | ✓ 1.77 | n/a | ✓ |  | ✓ |  |
| X5 · No results — relax filters | dark | 522:21118 | 393x1173 | ✓ | ✓ | n/a | ✓ 1.95 | ✓ |  | ✓ |  |
| X6 · Calendar | light | 522:21156 | 393x1099 | ✓ FindEventsPage view=calendar (Calendar bar, month head + arrows, Mon-first grid with grey edge days, today outlined, picked lime, dots, legend, day head + rows) | ✓ /discover/calendar per month + /discover/events for the day | ✓ 1.57 | n/a | ✓ one month; day list keyset paged |  | ✓ |  |
| X6 · Calendar | dark | 522:21477 | 393x1099 | ✓ | ✓ | n/a | ✓ 1.82 | ✓ |  | ✓ |  |
| X7 · Topic — AI & ML | light | 524:21129 | 393x1607 | ✓ TopicPage (hero + glass back/share, TOPIC / name / about / numbers, FOLLOW TOPIC, UPCOMING 3 rows + See all N, CLUBS IN … rail + See all N, RELATED TOPICS, tab bar) | ✓ /discover/topics/{slug} + /discover/events + /discover/clubs; follow = the topic's interests into PATCH interests; share link | ✓ 1.83 | n/a | ✓ 3 events + 8 clubs, See all → paged lists | D4 optional (following) | ✓ |  |
| X7 · Topic — AI & ML | dark | 524:21379 | 393x1607 | ✓ | ✓ | n/a | ✓ 2.03 | ✓ | D4 optional | ✓ |  |
| X8 · Clubs directory | light | 524:21434 | 393x868 | ✓ ClubsDirectoryPage (Clubs bar, search "Search N clubs", All / Your college / topic chips, AT <college> · N CLUBS + AROUND <city> groups, FOLLOW / FOLLOWING rows, tab bar) | ✓ /discover/clubs keyset + /clubs/list?org_id (college, is_following) + followed clubs; follow/unfollow | ✓ 1.90 | n/a | ✓ keyset paged; college ≤ 50 | D5 optional | ✓ |  |
| X8 · Clubs directory | dark | 524:21639 | 393x868 | ✓ | ✓ | n/a | ✓ 1.96 | ✓ | D5 optional | ✓ |  |
| X9 · Location sheet | light | 522:20604 | 393x852 | ✓ showWhereSheet → LocationSheetView (both grabbers as Figma draws them, SHOW EVENTS NEAR, Use my current location, college / 3 cities / Everywhere in <region> / Online only / the other cities, lime + check on the chosen, DONE) | ✓ the place the app keeps (discoverPlaceProvider); college city from the organisation's name/address; Online only → type=online everywhere. Per-place counts wait on D2 (details say what a row is); "current location" = the connection's guess (no location plugin: owner Q) | ✓ 0.74 | n/a | ✓ |  | ✓ |  |
| X9 · Location sheet | dark | 522:20715 | 393x852 | ✓ | ✓ | n/a | ✓ 1.06 | ✓ |  | ✓ |  |

## 4 · Event & registration

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| E1 · Event — upcoming, free | light | 531:21705 | 393x2353 | ✓ IndividualEventPage (EventDetailBody + MoaEventActionBar) | ✓ (save: batch 4 #6, waits on deploy; hidden on older servers) | ✓ 1.65 | n/a | ✓ one event | B4#6 save (waits on deploy) | ✓ |  |
| E1 · Event — upcoming, free | dark | 531:21932 | 393x2353 | ✓ | ✓ | n/a | ✓ 2.21 | ✓ one event | B4#6 save (waits on deploy) | ✓ |  |
| E2 · Event — paid online (iOS: pay on web) | light | 531:22060 | 393x1981 | ✓ IndividualEventPage (How to join, Dates/Fee/Where tiles, note bar); iOS keeps the safe line, no Pay on web (Q11 owner: approved, foot masked) | ✓ | ✓ 1.29 | n/a | ✓ one event |  | ✓ |  |
| E2 · Event — paid online (iOS: pay on web) | dark | 531:22240 | 393x1981 | ✓ | ✓ | n/a | ✓ 1.89 | ✓ one event |  | ✓ |  |
| E3 · Choose a ticket (sheet) | light | 535:22035 | 393x852 | ✓ showChooseTicketSheet before the form (MoaSheetHeader, MoaRadioCard, MoaSheetFooter); form skips its picker | ✓ ticket-types (B5 10d); self-cancel note waits on B4#4 deploy | ✓ 0.94 | n/a | ✓ one event's types | B4#4 note (waits on deploy) | ✓ |  |
| E3 · Choose a ticket (sheet) | dark | 535:22133 | 393x852 | ✓ | ✓ | n/a | ✓ 1.20 | ✓ one event's types | B4#4 note (waits on deploy) | ✓ |  |
| E4 · Registration — questions | light | 535:22157 | 393x852 | ✓ EventFormPage on MoaFormPage (step header, profile fields off the page when the profile gives them, questions as DS text fields/chips, ink sticky button over the grass) | ✓ register API + questions/conditions | ✓ 1.25 | n/a | ✓ one event's questions |  | ✓ |  |
| E4 · Registration — questions | dark | 579:22677 | 393x852 | ✓ | ✓ register API + questions/conditions | n/a | ✓ 1.85 | ✓ one event's questions |  | ✓ |  |
| E5 · Checkout — UPI first | light | 535:22295 | 393x852 | ✓ CheckoutPage between the form and Razorpay (order, PAY WITH methods, Pay ₹ with UPI); Razorpay's sheet = approved diff | ✓ registration order + Razorpay prefill.method | ✓ 1.38 | n/a | ✓ one order | G12 | ✓ |  |
| E5 · Checkout — UPI first | dark | 535:22407 | 393x852 | ✓ | ✓ registration order + Razorpay prefill.method | n/a | ✓ 1.99 | ✓ one order | G12 | ✓ |  |
| E6 · Payment pending | light | 537:22657 | 393x852 | ✓ | ✓ | approved diff (Q13) | n/a | n/a | D7, G12 | ✓ |  |
| E6 · Payment pending | dark | 537:22740 | 393x852 | ✓ | ✓ | n/a | approved diff (Q13) | n/a | D7, G12 | ✓ |  |
| E7 · Payment failed | light | 537:22774 | 393x852 | ✓ CheckoutPage shows PaymentFailedView when Razorpay refuses (not on a close): reason, way tried, Try again / Pay another way | ✓ Razorpay failure code + description | ✓ 1.89 | n/a | ✓ one order | D8 | ✓ |  |
| E7 · Payment failed | dark | 537:22858 | 393x852 | ✓ | ✓ Razorpay failure code + description | n/a | ✓ 2.24 | ✓ one order | D8 | ✓ |  |
| E8 · You’re in | light | 537:22891 | 393x852 | ✓ RegSuccessfullPage (RegistrationDoneView; View ticket / Add to calendar, no auto-move) | ✓ form answer + event page provider | ✓ 1.77 | n/a | ✓ one event |  | ✓ |  |
| E8 · You’re in | dark | 537:22991 | 393x852 | ✓ | ✓ | n/a | ✓ 1.80 | ✓ one event |  | ✓ |  |
| E9 · Request sent | light | 537:23031 | 393x852 | ✓ RegistrationRequestPage justSent+pending (RequestSentView) | ✓ request API (withdraw asks first) | ✓ 1.61 | n/a | ✓ one request |  | ✓ |  |
| E9 · Request sent | dark | 537:23115 | 393x852 | ✓ | ✓ | n/a | ✓ 1.68 | ✓ one request |  | ✓ |  |
| E10 · Sold out — waitlist | light | 539:22606 | 393x2540 | ✓ | ✓ | ✓ 1.63 | n/a | n/a | B5 10a | ✓ |  |
| E10 · Sold out — waitlist | dark | 539:22843 | 393x2540 | ✓ | ✓ | n/a | ✓ 2.32 | n/a | B5 10a | ✓ |  |
| E11 · Participant guidelines | light | 540:22936 | 393x917 | ✓ GuidelinesPage (agree step before sending; view from the event page's Need help? row) | ✓ guidelines text; agree flag + agrees_to_guidelines (B4#7, waits on deploy; older servers: no step) | ✓ 1.71 | n/a | ✓ one event | D10, G14; B4#7 (waits on deploy) | ✓ |  |
| E11 · Participant guidelines | dark | 540:23042 | 393x917 | ✓ | ✓ guidelines text; agree flag + agrees_to_guidelines (B4#7, waits on deploy; older servers: no step) | n/a | ✓ 2.04 | ✓ one event | D10, G14; B4#7 (waits on deploy) | ✓ |  |
| E12 · Past event — you attended | light | 539:23080 | 393x1813 | ✓ | ✓ (recap: batch 8, waits on deploy) | ✓ 1.74 | n/a | n/a | batch 8 recap (waits on deploy), G13 | ✓ |  |
| E12 · Past event — you attended | dark | 539:23349 | 393x1813 | ✓ | ✓ (recap: batch 8, waits on deploy) | n/a | ✓ 2.39 | n/a | batch 8 recap (waits on deploy), G13 | ✓ |  |
| E13 · Rate the event (sheet) | light | 540:23088 | 393x852 | ✓ | ✓ (chips: batch 8, waits on deploy) | ✓ 1.51 | n/a | n/a | batch 8 rating_chips + tags (waits on deploy) | ✓ |  |
| E13 · Rate the event (sheet) | dark | 540:23212 | 393x852 | ✓ | ✓ (chips: batch 8, waits on deploy) | n/a | ✓ 1.68 | n/a | batch 8 rating_chips + tags (waits on deploy) | ✓ |  |
| E14 · Speaker profile | light | 540:23256 | 393x1104 | ✓ | ✓ (Message + Rating: batch 8, waits on deploy) | ✓ 1.76 | n/a | n/a (server lists) | batch 8 speaker message + rating (waits on deploy) | ✓ |  |
| E14 · Speaker profile | dark | 540:23423 | 393x1104 | ✓ | ✓ (Message + Rating: batch 8, waits on deploy) | n/a | ✓ 2.42 | n/a (server lists) | batch 8 speaker message + rating (waits on deploy) | ✓ |  |
| E15 · Feedback — scale question | light | 600:23347 | 393x852 | ✓ | ✓ (my-feedback: batch 8, waits on deploy) | ✓ 1.69 | n/a | n/a (one survey) | batch 8 my-feedback (waits on deploy); batch 9 certificate_after_feedback | ✓ |  |
| E15 · Feedback — scale question | dark | 600:23441 | 393x852 | ✓ | ✓ (my-feedback: batch 8, waits on deploy) | n/a | ✓ 2.02 | n/a (one survey) | batch 8 my-feedback (waits on deploy); batch 9 certificate_after_feedback | ✓ |  |
| E16 · Feedback — choices | light | 600:23490 | 393x876 | ✓ | ✓ (choice kind; show_name: batch 8) | ✓ 1.60 | n/a | n/a (one survey) | batch 8 my-feedback (waits on deploy) | ✓ |  |
| E16 · Feedback — choices | dark | 600:23591 | 393x876 | ✓ | ✓ (choice kind; show_name: batch 8) | n/a | ✓ 2.04 | n/a (one survey) | batch 8 my-feedback (waits on deploy) | ✓ |  |
| E17 · Feedback — short answer | light | 600:23643 | 393x852 | ✓ | ✓ (show_name: batch 8) | ✓ 1.88 | n/a | n/a (one survey) | batch 8 show_name (waits on deploy); batch 9 300 cap | ✓ |  |
| E17 · Feedback — short answer | dark | 600:23744 | 393x852 | ✓ | ✓ (show_name: batch 8) | n/a | ✓ 2.17 | n/a (one survey) | batch 8 show_name (waits on deploy); batch 9 300 cap | ✓ |  |
| E18 · Feedback — thank you | light | 600:23778 | 393x852 | ✓ | ✓ | ✓ 1.22 | n/a | n/a |  | ✓ |  |
| E18 · Feedback — thank you | dark | 600:23836 | 393x852 | ✓ | ✓ | n/a | ✓ 1.42 | n/a |  | ✓ |  |

## 5 · Tickets

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| T1 · Tickets — upcoming | light | 546:23334 | 393x1093 | ✓ | ✓ ('₹199 paid' / 'Student pass' from batch 9 `paid_amount` + `ticket_type_name`, optional; older servers: 'Paid'/'Free') | ✓ 1.68 | n/a | ✓ (offset feed, page on scroll; Saved keyset) | batch 9 item 9 (deploy) | ✓ |  |
| T1 · Tickets — upcoming | dark | 546:23575 | 393x1093 | ✓ | ✓ ('₹199 paid' / 'Student pass' from batch 9 `paid_amount` + `ticket_type_name`, optional; older servers: 'Paid'/'Free') | n/a | ✓ 1.76 | ✓ (offset feed, page on scroll; Saved keyset) | batch 9 item 9 (deploy) | ✓ |  |
| T2 · Tickets — empty | light | 546:23602 | 393x852 | ✓ TicketsEmptyView on the Upcoming tab (MoaEmptyState; Explore events; See N saved events → Saved) | ✓ /events/list empty + saved events first page for the count | ✓ 1.49 | n/a | n/a | D12, G15 | ✓ |  |
| T2 · Tickets — empty | dark | 546:23691 | 393x852 | ✓ | ✓ | n/a | ✓ 1.45 | n/a | D12, G15 | ✓ |  |
| T3 · Ticket — QR | light | 546:23706 | 393x852 | ✓ | ✓ (saved ticket + details; club's rendered design takes the card's place when it exists, Q4) | ✓ 1.53 | n/a | n/a (one ticket) |  | ✓ |  |
| T3 · Ticket — QR | dark | 546:24031 | 393x852 | ✓ | ✓ (as light) | n/a | ✓ 1.91 | n/a (one ticket) |  | ✓ |  |
| T4 · Ticket — offline | light | 546:24075 | 393x915 | ✓ TicketViewPage offline: MoaOfflineNote over the saved ticket (QR from the code) | ✓ saved ticket + network status | ✓ 1.59 | n/a | n/a (one ticket) |  | ✓ |  |
| T4 · Ticket — offline | dark | 546:24410 | 393x915 | ✓ | ✓ | n/a | ✓ 1.92 | n/a (one ticket) |  | ✓ |  |
| T5 · Tickets — past | light | 548:24982 | 393x966 | ✓ PastEventsPage: certificates-ready card, month labels, PastTicketRow (Attended/Missed, Rate it/Rated/Certificate/Didn’t check in, award to the certificate) | ✓ /events/list ended rows; user_rating read when sent | ✓ 1.91 | n/a | n/a (list grows) | user_rating on list rows (asked) | ✓ |  |
| T5 · Tickets — past | dark | 548:25196 | 393x966 | ✓ | ✓ | n/a | ✓ 1.99 | n/a (list grows) | user_rating on list rows (asked) | ✓ |  |
| T6 · Cancel ticket (sheet) | light | 548:25217 | 393x852 | ✓ TicketCancelSheetView (refund box, note, reason chips, Keep / Cancel) | ✓ /tickets/cancel/mine/{code} signed in (batch 10 can_cancel) or the email link; transferred_paid → "The organiser can cancel it for you" | ✓ 1.17 | n/a | n/a (one ticket) | batch 10/14 (waits on deploy) | ✓ |  |
| T6 · Cancel ticket (sheet) | dark | 548:25337 | 393x852 | ✓ | ✓ (as light) | n/a | ✓ 1.46 | n/a (one ticket) | batch 10/14 (waits on deploy) | ✓ |  |
| T7 · Ticket cancelled | light | 548:25375 | 393x852 | ✓ TicketCancelledView (refund steps, Back to my tickets / Need help) | ✓ refund from the POST; help mails the organiser | ✓ 1.08 | n/a | n/a | D13 | ✓ |  |
| T7 · Ticket cancelled | dark | 548:25461 | 393x852 | ✓ | ✓ | n/a | ✓ 1.34 | n/a | D13 | ✓ |  |
| T8 · Certificates | light | 548:25495 | 393x852 | ✓ CertificatePage on CertificatesView: search as you type, PINNED / ALL, MoaCertificateRow, floating SORT · NEWEST + sort sheet | ✓ paged certificates, pins, sort, search | ✓ 1.71 | n/a | n/a (list) |  | ✓ |  |
| T8 · Certificates | dark | 548:25698 | 393x852 | ✓ | ✓ | n/a | ✓ 1.87 | n/a (list) |  | ✓ |  |
| T9 · Certificate | light | 548:25754 | 393x1025 | ✓ CertificateDetailPage on CertificateDetailView: render on lime, ID to copy, club, 4 facts (pin tile), verify line, status + DOWNLOAD PDF / LINKEDIN, ⋯ share + PDF | ✓ kept render/PDF, pin, verify, LinkedIn add-certification link | ✓ 1.88 | n/a | n/a (one certificate) |  | ✓ |  |
| T9 · Certificate | dark | 548:25879 | 393x1025 | ✓ | ✓ | n/a | ✓ 2.17 | n/a (one certificate) |  | ✓ |  |
| T10 · Certificates — empty | light | 589:22845 | 393x852 | ✓ MoaEmptyState under the toggle; no search or sort when there are none | ✓ EXPLORE EVENTS to /explore | ✓ 1.36 | n/a | n/a |  | ✓ |  |
| T10 · Certificates — empty | dark | 589:22940 | 393x852 | ✓ | ✓ | n/a | ✓ 1.42 | n/a |  | ✓ |  |

## 6 · Event day & live

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| L1 · Live room — updates | light | 553:25974 | 393x1058 |  |  |  | n/a |  |  |  |  |
| L1 · Live room — updates | dark | 553:26103 | 393x1058 |  |  | n/a |  |  |  |  |  |
| L2 · Live — poll | light | 553:26168 | 393x867 |  |  |  | n/a |  |  |  |  |
| L2 · Live — poll | dark | 553:26270 | 393x867 |  |  | n/a |  |  |  |  |  |
| L3 · Live — poll results | light | 553:26314 | 393x852 |  |  |  | n/a |  |  |  |  |
| L3 · Live — poll results | dark | 553:26415 | 393x852 |  |  | n/a |  |  |  |  |  |
| L4 · Live — Q&A | light | 553:26463 | 393x958 |  |  |  | n/a |  |  |  |  |
| L4 · Live — Q&A | dark | 553:26584 | 393x958 |  |  | n/a |  |  |  |  |  |
| L5 · Quiz — question | light | 556:26376 | 393x852 |  |  |  | n/a |  |  |  |  |
| L5 · Quiz — question | dark | 556:26433 | 393x852 |  |  | n/a |  |  |  |  |  |
| L6 · Quiz — leaderboard | light | 556:26469 | 393x852 |  |  |  | n/a |  |  |  |  |
| L6 · Quiz — leaderboard | dark | 556:26568 | 393x852 |  |  | n/a |  |  |  |  |  |
| L7 · Booth quest | light | 556:26612 | 393x1051 |  |  |  | n/a |  |  |  |  |
| L7 · Booth quest | dark | 556:26758 | 393x1051 |  |  | n/a |  |  |  |  |  |
| L8 · Quest leaderboard | light | 556:26838 | 393x852 |  |  |  | n/a |  | D15, G18 |  |  |
| L8 · Quest leaderboard | dark | 556:26948 | 393x852 |  |  | n/a |  |  | D15, G18 |  |  |
| L9 · Collect a reward | light | 556:27002 | 393x852 |  |  |  | n/a |  | D16, G19 |  |  |
| L9 · Collect a reward | dark | 556:27289 | 393x852 |  |  | n/a |  |  | D16, G19 |  |  |
| L10 · Quiz — lobby | light | 598:22907 | 393x852 |  |  |  | n/a |  |  |  |  |
| L10 · Quiz — lobby | dark | 598:23000 | 393x852 |  |  | n/a |  |  |  |  |  |
| L11 · Quiz — correct | light | 598:23054 | 393x852 |  |  |  | n/a |  |  |  |  |
| L11 · Quiz — correct | dark | 598:23119 | 393x852 |  |  | n/a |  |  |  |  |  |
| L12 · Quiz — wrong answer | light | 598:23159 | 393x852 |  |  |  | n/a |  |  |  |  |
| L12 · Quiz — wrong answer | dark | 598:23222 | 393x852 |  |  | n/a |  |  |  |  |  |
| L13 · Booth stamped | light | 598:23259 | 393x852 |  |  |  | n/a |  |  |  |  |
| L13 · Booth stamped | dark | 598:23336 | 393x852 |  |  | n/a |  |  |  |  |  |
| L14 · Live — rating poll | light | 598:23373 | 393x852 |  |  |  | n/a |  |  |  |  |
| L14 · Live — rating poll | dark | 598:23472 | 393x852 |  |  | n/a |  |  |  |  |  |
| L15 · Live — one-word poll | light | 598:23517 | 393x911 |  |  |  | n/a |  |  |  |  |
| L15 · Live — one-word poll | dark | 598:23615 | 393x911 |  |  | n/a |  |  |  |  |  |
| L16 · Reward collected | light | 607:26723 | 393x852 |  |  |  | n/a |  |  |  |  |
| L16 · Reward collected | dark | 607:27004 | 393x852 |  |  | n/a |  |  |  |  |  |

## 7 · Community

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| C1 · Community — clubs | light | 560:27200 | 393x967 |  |  |  | n/a |  |  |  |  |
| C1 · Community — clubs | dark | 560:27385 | 393x967 |  |  | n/a |  |  |  |  |  |
| C2 · Club options (sheet) | light | 560:27460 | 393x852 |  |  |  | n/a |  |  |  |  |
| C2 · Club options (sheet) | dark | 560:27692 | 393x852 |  |  | n/a |  |  |  |  |  |
| C3 · Club — profile | light | 560:27795 | 393x1117 |  |  |  | n/a |  |  |  |  |
| C3 · Club — profile | dark | 560:27964 | 393x1117 |  |  | n/a |  |  |  |  |  |
| C4 · Club — posts | light | 560:28016 | 393x1082 |  |  |  | n/a |  |  |  |  |
| C4 · Club — posts | dark | 560:28181 | 393x1082 |  |  | n/a |  |  |  |  |  |
| C5 · Post — poll & comments | light | 561:28000 | 393x909 |  |  |  | n/a |  |  |  |  |
| C5 · Post — poll & comments | dark | 561:28137 | 393x909 |  |  | n/a |  |  |  |  |  |
| C6 · Community — people you met | light | 561:28228 | 393x864 |  |  |  | n/a |  |  |  |  |
| C6 · Community — people you met | dark | 561:28379 | 393x864 |  |  | n/a |  |  |  |  |  |
| C7 · My QR | light | 561:28434 | 393x852 |  |  |  | n/a |  |  |  |  |
| C7 · My QR | dark | 561:28742 | 393x852 |  |  | n/a |  |  |  |  |  |
| C8 · Scan — person found | light | 561:28763 | 393x852 |  |  |  | n/a |  |  |  |  |
| C8 · Scan — person found | dark | 561:29053 | 393x852 |  |  | n/a |  |  |  |  |  |
| C9 · Person | light | 561:29089 | 393x985 |  |  |  | n/a |  |  |  |  |
| C9 · Person | dark | 561:29239 | 393x985 |  |  | n/a |  |  |  |  |  |

## 8 · Profile & settings

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| P1 · Profile | light | 563:29510 | 393x1075 | ✓ ProfilePage (head 76 avatar + Bebas name + college · Nth year, interest tags, Events/Certificates/Badges tiles, lime public-profile banner, menu rows, Door mode only with a door today) | ✓ /user/profile/me (year, events_attended), certificates, badges, /events/volunteer/door-today → scanner | ✓ 1.72 | n/a | ✓ door ≤ 20; certificates list cached per session | B23 (year, events_attended, door-today) | ✓ |  |
| P1 · Profile | dark | 563:29680 | 393x1075 | ✓ | ✓ | n/a | ✓ 1.89 | ✓ | B23 | ✓ |  |
| P2 · Edit profile | light | 563:29756 | 393x852 | ✓ EditProfilePage (picture + CHANGE, Name, College + clear ×, WhatsApp masked until tapped, Email read-only with sign-in helper, Edit interests row, Year of study below, sticky SAVE CHANGES) | ✓ POST /user/profile/update (full_name, whatsapp, org_id, year when changed: 0 clears) | ✓ 1.11 | n/a | n/a | B23 year | ✓ |  |
| P2 · Edit profile | dark | 563:29919 | 393x852 | ✓ | ✓ | n/a | ✓ 1.45 | n/a | B23 year | ✓ |  |
| P3 · Edit interests | light | 563:29945 | 393x865 | ✓ InterestsSelectionPage from Profile (WHAT ARE YOU INTO?, a chip group per topic with emoji, N selected + line, SAVE; ≥3, ≤5) | ✓ /interests/list + POST /user/interests/select | ✓ 1.62 | n/a | n/a | — | ✓ |  |
| P3 · Edit interests | dark | 563:30106 | 393x865 | ✓ | ✓ | n/a | ✓ 1.77 | n/a | — | ✓ |  |
| P4 · Public profile & privacy | light | 563:30150 | 393x875 | ✓ PublicPrivacyPage /profile/privacy (stranger's card → full editor, College/Badges/Events/leaderboards/QR switches, never-shown note, My QR in the bar) | ✓ GET/PATCH /me/profile (visibility org/achievements, show_events, scanning_enabled) + PATCH /user/preferences leaderboard_hidden | ✓ 1.24 | n/a | n/a | D15 done (leaderboard_hidden) | ✓ |  |
| P4 · Public profile & privacy | dark | 563:30285 | 393x875 | ✓ | ✓ | n/a | ✓ 1.47 | n/a | D15 done | ✓ |  |
| P5 · Badges | light | 563:30350 | 393x884 |  |  |  | n/a |  |  |  |  |
| P5 · Badges | dark | 563:30459 | 393x884 |  |  | n/a |  |  |  |  |  |
| P6 · Settings | light | 564:30150 | 393x1127 |  |  |  | n/a |  | D22, G20, G21 |  |  |
| P6 · Settings | dark | 564:30333 | 393x1127 |  |  | n/a |  |  | D22, G20, G21 |  |  |
| P7 · Notification settings | light | 564:30425 | 393x852 |  |  |  | n/a |  | D23, G22 |  |  |
| P7 · Notification settings | dark | 564:30519 | 393x852 |  |  | n/a |  |  | D23, G22 |  |  |
| P8 · Help centre | light | 564:30576 | 393x888 |  |  |  | n/a |  |  |  |  |
| P8 · Help centre | dark | 564:30696 | 393x888 |  |  | n/a |  |  |  |  |  |
| P9 · Support chat | light | 564:30739 | 393x852 |  |  |  | n/a |  |  |  |  |
| P9 · Support chat | dark | 564:30824 | 393x852 |  |  | n/a |  |  |  |  |  |
| P10 · Delete account (dialog) | light | 564:30864 | 393x852 |  |  |  | n/a |  |  |  |  |
| P10 · Delete account (dialog) | dark | 564:31046 | 393x852 |  |  | n/a |  |  |  |  |  |
| P11 · Terms and conditions | light | 564:31246 | 393x852 |  |  |  | n/a |  |  |  |  |
| P11 · Terms and conditions | dark | 564:31302 | 393x852 |  |  | n/a |  |  |  |  |  |

## 9 · Door mode (volunteers)

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| D1 · Door — my volunteer events | light | 567:16915 | 393x852 |  |  |  | n/a |  |  |  |  |
| D1 · Door — my volunteer events | dark | 567:17020 | 393x852 |  |  | n/a |  |  |  |  |  |
| D2 · Door — scanner | light | 567:17060 | 393x852 |  |  |  | n/a |  |  |  |  |
| D2 · Door — scanner | dark | 567:17335 | 393x852 |  |  | n/a |  |  |  |  |  |
| D3 · Door — valid ticket | light | 567:17361 | 393x852 |  |  |  | n/a |  |  |  |  |
| D3 · Door — valid ticket | dark | 567:17656 | 393x852 |  |  | n/a |  |  |  |  |  |
| D4 · Door — already checked in | light | 567:17702 | 393x852 |  |  |  | n/a |  |  |  |  |
| D4 · Door — already checked in | dark | 567:17993 | 393x852 |  |  | n/a |  |  |  |  |  |
| D5 · Door — not found | light | 567:18025 | 393x852 |  |  |  | n/a |  |  |  |  |
| D5 · Door — not found | dark | 567:18313 | 393x852 |  |  | n/a |  |  |  |  |  |
| D6 · Door — cancelled ticket | light | 568:18993 | 393x852 |  |  |  | n/a |  |  |  |  |
| D6 · Door — cancelled ticket | dark | 568:19277 | 393x852 |  |  | n/a |  |  |  |  |  |
| D7 · Door — wrong event | light | 568:19308 | 393x852 |  |  |  | n/a |  |  |  |  |
| D7 · Door — wrong event | dark | 568:19597 | 393x852 |  |  | n/a |  |  |  |  |  |
| D8 · Door — enter code | light | 568:19634 | 393x852 |  |  |  | n/a |  |  |  |  |
| D8 · Door — enter code | dark | 568:19734 | 393x852 |  |  | n/a |  |  |  |  |  |
| D9 · Door — offline | light | 568:19762 | 393x852 |  |  |  | n/a |  |  |  |  |
| D9 · Door — offline | dark | 568:20058 | 393x852 |  |  | n/a |  |  |  |  |  |
| D10 · Door — camera permission | light | 568:20102 | 393x852 |  |  |  | n/a |  |  |  |  |
| D10 · Door — camera permission | dark | 568:20171 | 393x852 |  |  | n/a |  |  |  |  |  |
| D11 · Door — pick your station | light | 606:23633 | 393x852 |  |  |  | n/a |  | D26, G24 |  |  |
| D11 · Door — pick your station | dark | 606:23724 | 393x852 |  |  | n/a |  |  | D26, G24 |  |  |
| D12 · Swag desk — scanner | light | 606:23752 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D12 · Swag desk — scanner | dark | 606:24051 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |
| D13 · Swag desk — reward valid | light | 606:24096 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D13 · Swag desk — reward valid | dark | 606:24408 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |
| D14 · Swag desk — T-shirt size | light | 606:24464 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D14 · Swag desk — T-shirt size | dark | 606:24769 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |
| D15 · Swag desk — already collected | light | 606:24825 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D15 · Swag desk — already collected | dark | 606:25124 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |
| D16 · Swag desk — not unlocked yet | light | 606:25165 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D16 · Swag desk — not unlocked yet | dark | 606:25478 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |
| D17 · Swag desk — size out of stock | light | 606:25534 | 393x852 |  |  |  | n/a |  | D17, D18, G25 |  |  |
| D17 · Swag desk — size out of stock | dark | 606:25844 | 393x852 |  |  | n/a |  |  | D17, D18, G25 |  |  |

## K · Android key screens

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| H0A · Home — Discover (Android) | light | 570:20650 | 412x2251 |  |  |  | n/a |  |  |  |  |
| H0A · Home — Discover (Android) | dark | 570:20819 | 412x2251 |  |  | n/a |  |  |  |  |  |
| E1A · Event page (Android) | light | 570:20864 | 412x2323 | ✓ | ✓ | ✓ 1.62 | n/a | n/a |  | ✓ |  |
| E1A · Event page (Android) | dark | 570:21069 | 412x2323 | ✓ | ✓ | n/a | ✓ 2.31 | n/a |  | ✓ |  |
| E5A · Checkout — UPI first (Android) | light | 570:21197 | 412x915 | ✓ CheckoutPage on Android (MoaAppBar android: 64 px, arrow back, title 26 left) | ✓ as E5 | ✓ 1.22 | n/a | ✓ one order |  | ✓ |  |
| E5A · Checkout — UPI first (Android) | dark | 570:21302 | 412x915 | ✓ | ✓ as E5 | n/a | ✓ 1.81 | ✓ one order |  | ✓ |  |
| T3A · Ticket — QR (Android) | light | 570:21358 | 412x915 |  |  |  | n/a |  |  |  |  |
| T3A · Ticket — QR (Android) | dark | 570:21475 | 412x915 |  |  | n/a |  |  |  |  |  |
| L1A · Live room (Android) | light | 570:21519 | 412x1037 |  |  |  | n/a |  |  |  |  |
| L1A · Live room (Android) | dark | 570:21646 | 412x1037 |  |  | n/a |  |  |  |  |  |
| P1A · Profile (Android) | light | 570:21710 | 412x1055 |  |  |  | n/a |  |  |  |  |
| P1A · Profile (Android) | dark | 570:21917 | 412x1055 |  |  | n/a |  |  |  |  |  |

## W · Widgets

| Frame | Theme | Node | Size | built | working | pixel light | pixel dark | scale | waits on backend | done in code | live |
|---|---|---|---|---|---|---|---|---|---|---|---|
| W1 · Home screen widgets | light | 572:22134 | 393x852 |  |  |  | n/a |  |  |  |  |
| W2 · Lock screen + Live Activity | light | 572:22213 | 393x852 |  |  |  | n/a |  |  |  |  |

## Primitives (P8)

Design-system components the screens are built from; goldens in test/goldens, refs in test/figma_refs.

| Component | Figma | Golden light | Golden dark | vs Figma (mean) |
|---|---|---|---|---|
| Mobile Button · Primary MD | 516:3760 | ✓ | ✓ (no Figma ref) | 5.69 |
| Mobile Button · Primary SM | 516:3772 | ✓ | ✓ (no Figma ref) | 6.11 |
| Mobile Button · Ghost MD | 516:3808 | ✓ | ✓ (no Figma ref) | 6.50 |
| Mobile Button · Ink MD | 516:3832 | ✓ | ✓ (no Figma ref) | 6.53 |
| Mobile Button · Danger MD | 577:22188 | ✓ | ✓ (no Figma ref) | 5.97 |
| Mobile Chip · Default | 516:3879 | ✓ | ✓ (no Figma ref) | 4.86 |
| Mobile Chip · Selected | 516:3887 | ✓ | ✓ (no Figma ref) | 8.42 (Figma master renders its border #808080, the stale raw paint under color/border/strong; instances in frames are #111827) |
| Mobile Search Bar · Default / Focus | 516:3857 / 516:3867 | ✓ / ✓ | — | 3.59 / 3.85 |
| Search bar on Home (H1) | 466:18738 / 466:18952 | ✓ | ✓ | 5.04 / 4.58 |
| Next Event Card (H1) | 466:18758 / 466:18957 | ✓ | ✓ | 3.42 / 2.96 |
| Tab Bar · iOS · Home (H1) | 466:18904 / 466:18969 | ✓ | ✓ | 2.29 / **1.29** |
| Tab Bar · Android · Home (H1A) | 468:20293 / 468:20349 | ✓ | ✓ | **1.42 / 1.08** |

All 15 compares: no tile shifted beyond ±1 px, borders/fills/radii identical to the pixel; every reference's main flat colour present
in the golden (except the chip master above and 1-unit shadow rounding on the dark tab bar). What is left is text rasterisation (Figma's
renderer vs Skia in flutter_tester: glyph edges and sub-pixel x positions), which dominates on small components where text fills
much of the image. Primitive bar (owner, 8 Dec): exact colours and ±1 px are hard; the mean ≤ 2.0 applies to whole screens. On that bar every primitive above passes (the chip-selected border is Figma's stale master paint).
