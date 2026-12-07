# Mobile app redesign — parity log

The gap list and spec for the Flutter app redesign, written before any building. It maps every
Figma frame to today's app code, lists what the design adds, what it leaves out, what the
backend still has to give, and how to get to pixel-for-pixel, fully working and scalable.
Nothing here is built yet.

Figma: file `HWxdE3fIrxxKkVdZvjIqLF`, page "App — Redesign" (`420:1621`), 11 sections,
**236 frames** = 117 screens × light + dark, plus 2 widget boards (light only). Tokens and
components: "Design System" (`172:11710`), board **DS / 14 Mobile app** (`420:1622`).
Code: app `origin/main` 5c34a0c (release 1.4.1), read in the detached worktree
`moa_app_wt/redesign-audit`. Backend: `moa_backend` `origin/master`, read with `git show`.

The bar the owner set: pixel-for-pixel with Figma in light and dark, every feature fully working
(no stubs, no fake data), and scalable / optimal (data structures, algorithms, caching, paging).

Key: **Change** R = restyle only · L = new layout (same feature, new arrangement or sections
from data we have) · F = new feature. **Backend** ✓ = all shown data and actions exist ·
B = needs backend work (see G# / D#).

_Status: complete (8 Dec 2026). Code and Figma reading only; nothing was run or built._

---

## 1. Screen map

Frame counts (light; each has a dark twin unless noted): Onboarding 12 · Home 9 · Explore 9 ·
Event & registration 18 · Tickets 10 · Event day & live 16 · Community 9 · Profile & settings 11 ·
Door mode 17 · Android key screens 6 · Widgets 2 (light only) = **119 light + 117 dark = 236**.
Every frame is 393 pt wide (iPhone 15/16) except the Android set and H1A at 412 dp.

**Shell.** Figma's tab bar is a floating pill — Home · Explore · Tickets · Community · Profile, the
active tab a lime pill. Today (`lib/features/main/presentation/pages/main_shell.dart:118-125`) it is
a stock `BottomNavigationBar`: Home · Events · Network · Clubs · Profile. Tickets becomes a
tab and Network + Clubs merge into Community (G1).

### 1.1 Onboarding (section `458:20019`)
| Frame | Today: route → page | Change | Backend | Notes |
|---|---|---|---|---|
| O1 Welcome | `/auth/onboarding` → OnboardingInitialPage | R | ✓ | "Explore events first" = existing guest Discover |
| O2 Sign in with email (sheet) | none in UI; `AuthenticationService.signInWithEmail` exists | F | ✓ `/auth/token` | G2 |
| O3 Forgot password | ForgotPasswordPage (pushed) | R | ✓ `/auth/password/forgot` | |
| O4 Enter code + new password | ForgotPasswordPage step 2 | L | ✓ `/auth/password/reset` | 6-box code + resend timer |
| O5 Step 1 details | `/onboarding/details` → OnboardingDetailsPage | L | ✓ `/user/profile/create` | 3-step progress bar (G3) |
| O6 College search (sheet) | picker inside details page, `/orgs/list` | L | B | `/orgs/list` is unpaged, no `q` (G4, D1) |
| O7–O8 Interests, at the limit | `/onboarding/interests` → InterestsSelectionPage | L | ✓ | grouped by topic; `maxInterests=5` already; toast at limit |
| O9–O11 Profile pic / sheet / avatar chosen | `/onboarding/avatar` → OnboardingAvatarPickerPage | L | ✓ | |
| O12 Profile created | `/onboarding/complete` → OnboardingFinalPage | F | B | suggested clubs near the college (G5) |

### 1.2 Home (`466:18717`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| H0 / H0A Home — Discover | `/` → HomePage tab DISCOVER → DiscoverHomePage | L | ✓ `/discover/home` | location chip, quick filters, topic tiles, popular clubs |
| H5 Home — guest | same, signed-out | L | ✓ | sign-in promo card |
| H1 / H1A For you | ForYouEventsPage | L | ✓ `/events/for-you` | "Your next event" card on top (G6) |
| H2 Following | FollowingEventsPage | L | ✓ `/events/list?is_following` + `/threads/feed` | club strip + mixed events/posts feed (G7) |
| H3 Following, no clubs | NoFollowingClubPage | L | ✓ `/discover/clubs` | "Popular at CET" follow rows |
| H4 Home — event day | none (live banner only on the event page) | F | ✓ `/events/{id}/live/banner`, agenda | G6 |
| H6 Notifications | `/notifications` → NotificationsNewPage | L | ✓ | Today/This week groups, All/Unread toggle (G8) |
| H7 All caught up | NoNotificationPage | R | ✓ | |

### 1.3 Explore (`512:19369`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| X1 Explore | `/events/explore` → ExploreEventsPage / FindEventsPage | L | ✓ | becomes a tab; week strip + topics |
| X2 Search — typing | FindEventsPage search box | F | B | mixed suggestions with counts (G9) |
| X3 Search results | FindEventsPage | R | ✓ `/discover/events?q` | sort menu |
| X4 Filters sheet | filter_widgets.dart | L | ✓ | when/price/how/topic/distance; `radius_km` exists |
| X9 Location sheet | DiscoverCities (fixed list) | F | B | GPS + per-place counts (G10, D2) |
| X5 No results — relax filters | empty state only | F | B | per-relaxation counts (G11, D3) |
| X6 Calendar | discover_calendar.dart | L | ✓ `/discover/calendar` | month grid + day list |
| X7 Topic page | TopicPage | L | ✓ `/interests/topics/{slug}` | stats row needs "following" count (D4) |
| X8 Clubs directory | `/clubs/explore` → ClubsDirectoryPage | L | ✓ `/discover/clubs` | grouped "at your college" / "around city" (D5) |

### 1.4 Event & registration (`531:21931`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| E1 / E1A Event — upcoming, free | `events/:eventId` → EventPage / IndividualEventPage | L | ✓ `/discover/events/{ref}`, `/events/info/{ref}` | hero poster, chips, info tiles, agenda, speakers, help block |
| E2 Paid online (iOS: pay on web) | same + `payments/domain/in_app_sale_policy.dart` | R | ✓ | rule already coded (App Store 3.1.3(d)) |
| E3 Choose a ticket (sheet) | ticket types inside EventRegisterPage | L | ✓ `/events/{ref}/ticket-types` | radio cards, refund note (D6) |
| E4 Registration — questions | `register` → EventRegisterPage / EventFormPage | L | ✓ `/events/registration/{id}/register` | "Step 2 of 3" chrome |
| E5 / E5A Checkout — UPI first | `payments/checkout.dart` (Razorpay standard sheet) | F | B | own pay-method screen (G12) |
| E6 Payment pending | ConfirmingPaymentDialog | F | B | countdown + live status (G12, D7) |
| E7 Payment failed | `payments/domain/payment_failures.dart` (snackbar/dialog) | L | B | "spot held 10 more minutes" (D8) |
| E8 You're in | `registration-success` → RegSuccessfullPage | L | ✓ | |
| E9 Request sent | `request-sent` → RegistrationRequestPage | L | ✓ `/registration-requests/{token}` | 3-step timeline |
| E10 Sold out — waitlist | EventPage waitlist block | L | ✓ `/events/{ref}/waitlist` | |
| E12 Past event — you attended | EventPage (ended) | F | B | check-in time, team, recap (G13, D9) |
| E11 Participant guidelines | none (only platform terms consent) | F | B | per-event rules + agree gate (G14, D10) |
| E13 Rate the event (sheet) | rating inside EventPage, `/events/rate/{id}` | L | B | "what stood out" chips + comment (D11) |
| E14 Speaker profile | `/speakers/:slug` → SpeakerPage | L | ✓ `/speakers/{slug}` | past talks list |
| E15–E18 Feedback survey | `/feedback/...` → FeedbackSurveyPage | L | ✓ `/events/{id}/feedback/{reg}` | NPS row, multi-choice, anonymous toggle, cert unlock |

### 1.5 Tickets (`546:23574`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| T1 Tickets — upcoming | `/events` tab → EventsPage / UpcomingEventsPage | L | ✓ `/events/list?is_registered` | becomes the Tickets tab; "Next up" hero |
| T2 Tickets — empty | NoRegisteredEventPage | L | B | "See 4 saved events": no saved-events feature (G15, D12) |
| T3 / T3A Ticket — QR | `ticket` → EventTicketPage / TicketViewPage | L | ✓ | auto brightness: only My QR does it today (G16) |
| T4 Ticket — offline | SavedTicketPage + `saved_tickets_repository.dart` | L | ✓ | offline banner |
| T5 Tickets — past | PastEventsPage | L | ✓ | month groups + "2 certificates ready" card |
| T6 Cancel ticket (sheet) | `tickets/cancel` → WebsiteHandoffPage (opens website) | F | B | in-app, paid tickets refunded (G17, D13) |
| T7 Ticket cancelled | none | F | B | refund timeline (D13) |
| T8 / T10 Certificates, empty | `/profile/certificates` → CertificatePage / NoCertificatePage | L | ✓ | search + type toggle |
| T9 Certificate | CertificateDetailPage | L | ✓ `/verify/certificates/{code}` | copy ID, verify line |

### 1.6 Event day & live (`553:26102`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| L1 / L1A Live room — updates | `live` → LiveRoomPage | L | ✓ `/events/{id}/live` + `/stream` (SSE) | now/next strip, quiz + quest cards, pinned updates |
| L2 / L3 / L14 / L15 Polls (choice, results, rating, one word) | live_poll_card.dart | R | ✓ `/live/polls/{id}/respond` | kinds already modelled (`live_room.dart:115`) |
| L4 Q&A | LiveRoomPage questions | R | ✓ `/live/questions`, `/vote` | |
| L10 Quiz lobby | `quiz` → QuizPage (stage lobby) | L | ✓ `/live/quiz/play` | team code + invite (check `/live/quiz/join`) |
| L5 / L11 / L12 Quiz question, correct, wrong | QuizPage | L | ✓ `/live/quiz/answer` | per-answer bonus breakdown (D14) |
| L6 Quiz leaderboard | QuizPage final stage | L | ✓ | |
| L7 / L13 Booth quest, stamped | `/events/:ref/quest` → QuestPage | L | ✓ `/events/{id}/quest`, `/quest/code` | |
| L8 Quest leaderboard | QuestPage board | L | B | opt-out switch "Show me on leaderboards" (G18, D15) |
| L9 / L16 Collect a reward, collected | quest_sheets.dart (QuestSizeSheet) | F | B | reward QR + live "collected" (G19, D16) |

### 1.7 Community (`560:27384`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| C1 Community — clubs | `/clubs` → ClubsPage (pinned + clubs you follow) | L | ✓ `/user/following`, `/clubs/pin/{id}` | becomes Community tab, Clubs / People toggle |
| C2 Club options (sheet) | club_list_tile.dart menu | L | ✓ pin, `/notifications/mutes/clubs/{id}`, unfollow | share added |
| C3 Club — profile | `clubs/:clubId` → ClubPage / ClubProfilePage | L | ✓ `/discover/clubs/{slug}` | rating "4.6 ★ by 312" (D19) |
| C4 Club — posts | ClubThreadsPage | L | ✓ `/clubs/{id}/threads` | poll, like, comment, share |
| C5 Post — poll & comments | `threads/:threadId` → ThreadDetailPage | L | ✓ `/threads/{id}/vote`, `/like`, `/comments` | comment likes + replies shown (D20) |
| C6 People you met | `/network` → NetworkPage | L | ✓ `/network` (paged) | grouped by event met at |
| C7 My QR | `/profile/qr` → MyQrPage | R | ✓ `/me/qr` | "what they'll see" chips |
| C8 Scan — person found | SavePersonScannerPage + PersonSheet | L | ✓ `/profiles/by-code/{code}`, `POST /network` | inline note field |
| C9 Person | `/network/:id` → NetworkPersonPage | R | ✓ `/network/{id}` | events in common |

### 1.8 Profile & settings (`563:29679`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| P1 / P1A Profile | `/profile` → ProfilePage | L | ✓ | menu rows incl. Door mode entry |
| P2 Edit profile | `edit` → EditProfilePage | R | ✓ `/user/profile/update` | |
| P3 Edit interests | `interests` → InterestsSelectionPage | L | ✓ | "Choose at least 3" vs onboarding "up to 5" (owner decision O5) |
| P4 Public profile & privacy | `/profile/public` → EditPublicProfilePage | L | B | leaderboard switch (D15) |
| P5 Badges | `badges` → MyBadgesPage | L | ✓ `/badges/me`, `/badges/definitions` | progress for "up next" (D21) |
| P6 Settings | `settings` → SettingsPage | L | B | Appearance (G20); Download my data (G21, D22) |
| P7 Notification settings | `/profile/notifications` | L | B | per-kind reminders + quiet hours (G22, D23) |
| P8 Help centre | `/profile/help` → HelpPage | L | ✓ `/support/help` | "Was this helpful?" (D24) |
| P9 Support chat | `/profile/help/requests/:id` → SupportRequestPage | L | ✓ `/support/requests/{id}/replies` | |
| P10 Delete account (dialog) | SettingsPage dialog | R | ✓ `DELETE /user/delete` | |
| P11 Terms and conditions | opens the browser (`app_router.dart:390`) | F | ✓ (static) | in-app reader with TOC (G23) |

### 1.9 Door mode (`567:17019`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| D1 My volunteer events | `/volunteer/events` → VolunteerEventsPage | L | ✓ `/events/volunteer/my-events` | per-event counts "212 of 475 · You: 64" (D25) |
| D2–D7 Scanner + 5 outcomes | `/volunteer/scanner/:eventId` → VolunteerScannerPage | L | ✓ `/gate/scan` (six outcomes) | |
| D8 Enter code or name | `/volunteer/manual-entry/:eventId` → ManualTicketEntryPage | L | ✓ `/gate/search` | |
| D9 Offline | saved_scans.dart + UnsentScansDialog | L | ✓ `/gate/scan-batch` | |
| D10 Camera permission | scanner error state | L | ✓ | |
| D11 Pick your station | none | F | B | door + swag desk roles (G24, D26) |
| D12–D17 Swag desk (scan, valid, size, collected, locked, out of stock) | gate merch only (`gate_api.dart:105-117`) | F | B | quest rewards at the desk (G25, D17, D18) |

### 1.10 Android key screens (`570:20649`)
H0A, E1A, E5A, T3A, L1A, P1A, plus H1A: the same screens at 412 dp with Android status and gesture
bars. No new features. They fix the layout's breakpoint behaviour (G26).

### 1.11 Widgets (`572:22133`)
| Frame | Today | Change | Backend | Notes |
|---|---|---|---|---|
| W1 Home-screen widgets | `lib/features/home_widget` (app PRs #102 → #109 → #110, untested on devices) | R | ✓ | native SwiftUI / Glance views, not Flutter |
| W2 Lock screen + Live Activity | same branch stack | R | ✓ | |

**Totals.** 119 light frames: **R 16 · L 81 (74 + the 7 Android twins) · F 22**. **28 frames need backend work**
(27 + E5A). The other 91 can be built on endpoints that exist today.

---

## 2. Today's screens with no frame

Each still works in production, so the redesign must keep it. Each gets a G# and a proposed home
in the new IA. They should be drawn with the same components (App Bar, List Row, Sheet Header,
Mobile Button, Toggle Tabs) so no new design work is needed beyond a quick review.

| G# | Today's page (file under `lib/features`) | What it does | Proposed home |
|---|---|---|---|
| G27 | SplashScreen, ProfileCheckPage (`auth/presentation/pages`) | boot and route to onboarding or the app | O1 background; no frame needed |
| G28 | VerifyEmailPage | 6-digit email verification after email sign-up | reuse the O4 layout |
| G29 | TwoStepSheet (`auth/presentation/widgets/two_step_sheet.dart`) | second factor at sign-in | reuse the O4 layout, sheet form |
| G30 | ChangePasswordPage | change password | Settings → Account; O4 layout |
| G31 | BlockedUsersPage, ReportSheet | moderation (App Store 1.2) | Settings → Privacy row; sheet in Sheet Header style |
| G32 | MyRequestsPage, RegistrationRequestPage | requests waiting for approval | Tickets tab, third toggle "Requests" (E9 timeline per row) |
| G33 | AnswersPage (missing answers) | answer new questions after a form edit | Ticket → banner → E4 layout |
| G34 | ClaimOfferPage (`/offers/:token`) | accept or decline a waitlist spot | E10 → sheet like E3 with a hold timer |
| G35 | CompetitionPage (`/events/:ref/compete`) | teams, tracks, submissions | Event page → "Your team" tile; new frames needed (owner, O7) |
| G36 | NetworkingPage (`/events/:ref/people`) | like-minded attendees at an event | Community → People, "At this event" filter |
| G37 | SavedMePage, StrangerPreviewPage, PublicProfilePage (`/u/:handle`) | people who saved me, a stranger's profile | Community → People; C9 layout without the note |
| G38 | CodeSavePage, LinkSheet, ProjectSheet, NoteSheet | add by code, edit my links and projects | P4 / C9 sheets |
| G39 | ThreadsFeedPage, FollowingThreadsPage, CommentPage | the posts feed | merged into H2 Following; comments = C5 |
| G40 | ClubEventsPage, ExploreMoreClubsPage | a club's events list, more clubs | C3 "All 3" → X3 list layout; X8 |
| G41 | TopicsPage | every topic | X1 "See all" → grid of Topic Tiles |
| G42 | FollowedSpeakersPage | speakers I follow | Profile row → E14 rows |
| G43 | ShareKitsPage, ShareKitPage (`social/`) + guest posters | "I'm attending" posters and captions | E8 / ticket → "Share that you're going" sheet; new frame |
| G44 | games (`games/` — Hero Cards, Scavenger Hunt) | badge-QR games at an event | L1 cards like the Quiz card; new frames for the game itself (O7) |
| G45 | CertificateVerifyPage, CertificateScanPage, PinnedCertificatePage, AllCertificatePage | verify anyone's certificate, pinned ones | T8 header action "Verify"; pins = star on T8 rows |
| G46 | ContactUsPage | contact form | P8 "Contact support" → P9 new request |
| G47 | EventTicketPage wallet button (`ticket_view_page.dart`, `.pkpass`) | Apple / Google Wallet | T3 secondary button "Add to Wallet" |
| G48 | SignInPromptSheet | guest taps a signed-in action | O2 sheet with the Google/Apple buttons |
| G49 | NoClubsFollowingPage, NoPastEventsPage | empty states | H3 / T2 style empty states |

---

## 3. Gaps (G#)

**FE** = frontend-only, the endpoint exists. **BE** = needs backend work (the D# says what).

| G# | Frames | Gap | Kind | Endpoint today |
|---|---|---|---|---|
| G1 | all tab screens | New IA and floating pill tab bar: Home · Explore · Tickets · Community · Profile. Today: Home · Events · Network · Clubs · Profile (`main_shell.dart:118-125`). Deep links (`notification_routes.dart`, `web_links.dart`) must map to the new branches | FE | — |
| G2 | O2 | Email + password sign-in sheet on Welcome; the service already has `signInWithEmail` (`auth/data/services/authentication_service.dart:21`) but no UI offers it | FE | `POST /auth/token` |
| G3 | O5–O11, E4–E5 | Shared "Step n of 3" progress header (Onboarding Progress component) | FE | — |
| G4 | O6 | College search sheet with typeahead | BE (D1) | `GET /orgs/list` returns every org, no `q`, no paging (`orgs/router.py:73`) |
| G5 | O12 | "Follow a few clubs near your college" on the last onboarding step | BE (D5) | `/discover/clubs?sort=nearby` works by point, not by college |
| G6 | H1, H4 | "Your next event" card and the event-day mode (live banner + Next on stage from the agenda) | FE | `/events/list?is_registered`, `/events/{id}/live/banner`, agenda in `/discover/events/{ref}` |
| G7 | H2 | Following: a club avatar strip + one feed mixing events and posts by time | FE (merge two paged feeds client-side with a k-way merge on `starts_at`/`created_at`) | `/events/list?is_following`, `/threads/feed` |
| G8 | H6 | Notification groups (Today / This week) and All / Unread toggle; swipe to dismiss | FE | `/notifications/fetch-list`, `DELETE /notifications/{id}` |
| G9 | X2 | Typeahead: query suggestions with counts, top events, clubs | BE (D3) or FE fan-out of two capped calls | `/discover/events?q&limit=3`, `/discover/clubs?q&limit=3` |
| G10 | X9 | Location: "Use my current location" (no location plugin in pubspec) + places with event counts | FE (plugin) + BE (D2) | `/discover/locate?lat&lng` exists |
| G11 | X5 | No results: one-tap relaxations, each with its count | BE (D3) | — |
| G12 | E5–E7, E5A | UPI-first checkout, pending screen with expiry, failed screen with "spot held" | BE (D7, D8) + FE (Razorpay custom UI / UPI intent) | `POST /payments/orders`, `POST /payments/verify`; no status read |
| G13 | E12 | Past event "You were there": check-in time, team, certificate, recap | BE (D9) | certificate ✓ |
| G14 | E11 | Per-event participant guidelines and an agree step before registering | BE (D10) | — |
| G15 | T2 (+ a save icon the design implies) | Saved events | BE (D12) | — |
| G16 | T3, L9 | Raise brightness while a QR shows; restore on leave. Only MyQrPage does it today | FE | — |
| G17 | T6, T7 | In-app ticket cancel with refund preview and refund timeline. Today the app hands off to the website (`app_router.dart:559-563`); the backend's self-cancel is a public token link for **free** tickets only (`ticket_cancel/router.py:22-28`) | BE (D13) | — |
| G18 | L8, P4 | "Show me on leaderboards" switch | BE (D15) | — |
| G19 | L9, L16 | Guest reward QR + live "collected" state | BE (D16) | `/events/{id}/quest` has claims; no claim code |
| G20 | P6 | Appearance: System / Light / Dark. The app has no dark theme at all (§5) | FE | — |
| G21 | P6 | Download my data | BE (D22) | — |
| G22 | P7 | Reminder timing switches, live-poll pushes, "For you at most 2 a week", quiet hours | BE (D23) | `/notifications/settings` covers broadcast kinds only |
| G23 | P11 | Terms and Privacy as in-app readers with a contents list | FE (bundle markdown, or fetch from the site) | — |
| G24 | D11 | Station picker: door check-in vs swag desk, with live counts | BE (D26) | `/gate/context` has permissions and doors |
| G25 | D12–D17 | Swag desk: scan a reward QR, hand over, pick a size, stock per size, "already collected", "not unlocked" with booths to visit | BE (D17, D18) + FE | `/events/{id}/gate/quests/{registration_id}`, `/gate/quests/claims/{id}/handover`, `/gate/merch/{item}/collect` |
| G26 | K set | 393 vs 412 widths, Android status/gesture bars, Material back behaviour; layout must be width-fluid, not fixed to 393 | FE | — |

**Count.** G1–G26: 10 FE, 16 BE (G9 can ship FE-first with a fan-out). G27–G49 (§2): all FE except G35 and G44, which need new frames
first.

---

## 4. Data holes (D#)

What a frame shows that no endpoint gives today. Each is a backend change (new field, query
param or route). Read at `moa_backend` `origin/master` d74236f.

| D# | Frames | Missing | Suggested shape |
|---|---|---|---|
| D1 | O6 | Org search and paging. `GET /orgs/list` returns every organisation as one list (`orgs/router.py:73-75`) | `GET /orgs/search?q=&limit=20&after=` on a trigram index of `name`, short name and city |
| D2 | X9 | Event counts per place ("Kochi · 57 events this month", "Online only · 31") | `GET /discover/places?at=` → `[{place, label, count}]`, cached 10 min per city bucket |
| D3 | X2, X5 | Suggestions with counts; counts for each relaxed filter | `GET /discover/suggest?q=` (≤ 3 queries, 3 events, 3 clubs); `GET /discover/events/facets` → counts per when/price/place, same WHERE as `/discover/events` |
| D4 | X7 | Topic stats: upcoming count, clubs count, "1.2k following" | add `upcoming`, `clubs`, `followers` to `/interests/topics/{slug}` (people who picked an interest under the topic) |
| D5 | O12, X8 | Clubs at the user's college; "At CET · 9 clubs" then "Around Trivandrum" | `/discover/clubs?org_id=` and a `group` field (college / city) |
| D6 | E3 | Per-ticket cancellation policy line ("Free cancellation until 48 hours before") | `refund_policy {until, fee}` on each ticket type |
| D7 | E6 | Payment status the app can poll or stream, with an expiry | `GET /payments/orders/{id}` → `{status: created/attempted/paid/failed, expires_at, reason}`; webhook already updates the row |
| D8 | E7 | "Your spot is held for 10 more minutes" | a seat hold on order create (`held_until`), released by the worker |
| D9 | E12 | Attended recap: my check-in time, my team, the event's recap posts / winners | `me {checked_in_at, team}` on the event page for the signed-in viewer; `recap[]` from threads marked recap |
| D10 | E11 | Participant guidelines per event, agreement recorded | `guidelines[{title, body, icon}]` on the event; `agreed_guidelines_at` on the registration |
| D11 | E13 | "What stood out?" chips and a comment on the rating | extend `POST /events/rate/{id}` with `tags[]`, `comment` (no average rating exists anywhere in `discover/` today) |
| D12 | T2, event save icon | Saved (bookmarked) events | `PUT/DELETE /events/{id}/save`, `GET /me/saved-events` (keyset paged), `saved` flag on cards |
| D13 | T6, T7 | Signed-in self-cancel for paid tickets with refund preview + refund status | `GET/POST /me/tickets/{id}/cancel` → `{fee, refund, refund_to, eta}`; `refund {status, ref, eta}` on the ticket. Policy is an owner decision (O3) |
| D14 | L11, L12 | "62% of teams got this one", "You moved up to 4th ▲2" | add `correct_share`, `rank`, `rank_move` to the quiz answer result (bonus already exists: `live/scoring.py:219`) |
| D15 | L8, P4 | "Show me on leaderboards" | `show_on_leaderboards` in `PATCH /user/preferences`; quest, quiz and games boards honour it |
| D16 | L9, L16 | A reward's own code ("R-2207") and a push/stream when the desk hands it over | `claim.code` on `/events/{id}/quest`; a `claim.collected` event on the live stream |
| D17 | D12–D16 | Desk lookup by reward code (today the desk route is by registration: `quests/router.py:225`) | `GET /events/{id}/gate/quests/claims/by-code/{code}` with booths left and where they are |
| D18 | D12–D17 | Desk header: handed out today, stock per size | `GET /events/{id}/gate/merch/summary` → `{handed_out_today, items[{name, sizes{S:4,M:0}}]}` |
| D19 | C3 | Club rating "4.6 ★ · rated by 312" | `rating {avg, count}` on `/discover/clubs/{slug}`, kept as a rolled-up column |
| D20 | C5 | Comment likes and replies | `like_count`, `liked`, `parent_id` on comments; `POST /threads/{id}/comments/{cid}/like` |
| D21 | P5 | Badge progress ("4 events in a month: 2 of 4") | `progress {have, need}` on each definition in `/badges/me` |
| D22 | P6 | Download my data (DPDP Act 2023 right to access) | `POST /me/data-export` → emailed zip by the worker |
| D23 | P7 | Reminder 1 day / 1 hour switches, live-poll pushes, "For you" weekly cap, quiet hours | extend `/notifications/settings` with these keys + quiet-hours window in the user's time zone; the sender respects them |
| D24 | P8 | "Was this helpful?" on help articles | `POST /support/help/{id}/feedback` |
| D25 | D1 | Per-event "212 of 475 checked in · You: 64" in the volunteer list | add `checked_in`, `capacity`, `mine` to `/events/volunteer/my-events` |
| D26 | D11 | Stations a volunteer may run (door / swag desk) with live counts | `stations[]` on `/gate/context` built from the volunteer's switches and doors |

---

## 5. Design spec

### 5.1 Figma variables vs the app today
Read with `get_variable_defs` on H1 light (`466:18718`) and H1 dark (`466:18947`). The app frames
use the same `--dc-*` variables as the web redesign, so the app and the web have one palette.

| Figma variable | Light | Dark | App today |
|---|---|---|---|
| `--dc-bg` | #ffffff | #151918 | scaffold default (white); no dark |
| `--dc-sunken` | #f3f4f6 | #1b201e | `AppColors.softGrey` #F3F3F3 (off by a step) |
| `--dc-line` | #e5e7eb | #2a302d | divider #979797 at 0.5 (`app_theme.dart:61`) |
| `--dc-field-line` | #878e99 | #565d65 | none |
| `--dc-ink` | #111827 | #eef1ee | `AppColors.border` #1E1E1E, many `Colors.black` |
| `--dc-text` | #4b5563 | #a4aba6 | ad hoc greys |
| `--dc-muted` | #6b7280 | #8a918d | ad hoc greys |
| `--dc-accent` / `--dc-on-accent` | #f9ffa1 / #111827 | same | `AppColors.paleYellow` #F9FFA1 ✓; `softYellow` #FFF59D (drop) |
| `--border-primary` | #c5cf3a | #6d7236 | none |
| `--color-bg-button-ink` / `--color-text-on-button-ink` | #2c333d / #ffffff | #eef1ee / #151918 (inverts) | `AppColors.ink` = `ColorResources.buttonColor` #2C333D (duplicate; light only) |
| `--color-bg-ink` | #2c333d | #2a3038 | same as above |
| `--vf-bad-ink` / `--vf-bad-bg` | #991b1b / #fef2f2 | #f08b7d / #2d1613 | `Colors.red` in places |
| `--text-on-secondary(-muted)` | #ffffff / #d1d5db | #eef1ee / #a4aba6 | none |
| `--color-bg-badge` | #15181a | #15181a | none |
| radius `sm 4 · default 8 · img 10 · xl 16 · 3xl 20 · 5xl 32` | | | literals everywhere |
| space `2 4 6 8 10 12 14 16 20 28 32` | | | literals everywhere |
| `Elevation/Pill` | 0 1 2 #11182729 | same | none |

**Type styles** (Figma text styles): Display/S Bebas Neue 26/1.02 +1; Display/Button MD Bebas Neue
20/1.0 +4; Body/Base DM Sans 15/1.5; Body/Base Strong 15 Bold/1.3; Body/SM 14/1.5; Body/SM Strong
14 SemiBold/1.4; Body/XS 13/1.5; Label/Overline 12 Bold/1.3 +6; Label/Pill 12 Bold/1.2 +1. Today's
`app_theme.dart:7-11` has headlineSmall Bebas 24, bodyLarge DM Sans 16, bodyMedium 14,
labelSmall 12 — none match exactly.

**Scale of the clean-up** (counted in `lib/`): `Color(0x` 881 · `fontSize:` 1,004 ·
`fontFamily:` 268 · `AppColors.` 195 · `ColorResources` 10 · `Icons.` 492. Every one of these is a
literal the token layer must replace, or dark mode cannot work.

**Theme.** `app_theme.dart` (87 lines): `ColorScheme.fromSeed(seedColor: Colors.deepPurple)`,
light only; no `darkTheme`, no `ThemeExtension`, no `ThemeMode` anywhere in `lib/`. Material 3
tints (surfaceTint, deepPurple overlays on sheets, switches, progress) leak into screens today.

### 5.2 Fonts and icons
- **Fonts in pubspec:** DM Sans (variable, opsz+wght) and Bebas Neue are bundled, each under two
  family names ("DMSans" and "DM Sans", "BebasNeue" and "Bebas Neue"). Poppins (4 weights),
  Space Grotesk, Inter, Noto Sans are bundled too. Figma uses only DM Sans + Bebas Neue. Keep one
  family name each. Poppins, Space Grotesk, Inter and Noto Sans must stay: they are the live
  room's theme fonts an organiser can pick (`live/domain/live_theme.dart:381-384`). Set
  `fontVariations` for the variable DM Sans weights 400/600/700, or text renders at the default
  axis and goldens drift.
- **Icons:** Figma uses `Icon/*` components with Lucide names (the DS page names Lucide as the source) (Chevron Right, Scan Line, Badge
  Check, Message Circle, Wifi Off, Flashlight…), stroked at 1.75–2 px. The app uses Material
  `Icons.*` (492 uses) plus SVG/PNG assets for the tab bar (`AssetResources.home/events/...`).
  Use one Lucide set (`lucide_icons_flutter`, or export the ~70 used icons as SVG into one
  `MoaIcons` class) so stroke and size match. Material icons will not match pixel-for-pixel.
- **Native chrome** (Status Bar, System Gesture Bar) is drawn in every frame: render with
  `SystemUiOverlayStyle` per theme (light icons on dark), never as widgets.

### 5.3 Token layer (light + dark)
One generated file, one hand-written theme, no literals in features:

```
lib/core/design/
  moa_tokens.g.dart     // generated from tokens.json: MoaPalette.light / .dark, MoaSpace, MoaRadius, MoaMotion
  moa_theme.dart        // ThemeData light() / dark() built from the palette
  moa_colors.dart       // ThemeExtension<MoaColors>: bg, subtle, sunken, line, fieldLine, ink, text,
                        //   muted, accent, onAccent, borderPrimary, buttonInk, onButtonInk, bgInk,
                        //   badBg, badInk, link, warn, onSecondary, onSecondaryMuted, badge
  moa_type.dart         // ThemeExtension<MoaType>: displayS, buttonMd, base, baseStrong, sm,
                        //   smStrong, xs, overline, pill (exact Figma metrics, height = lineHeight)
  moa_icons.dart        // the Lucide subset
  context_ext.dart      // context.moa.colors / context.moa.type / context.moa.space
```

- `ColorScheme` is built by hand (not `fromSeed`): `surface`=bg, `onSurface`=ink, `primary`=
  buttonInk, `onPrimary`=onButtonInk, `secondary`=accent, `outline`=line, `error`=badInk,
  `surfaceTint`=transparent. That ends the deepPurple tints.
- Component themes (FilledButton, OutlinedButton, Chip, Switch, BottomSheet, Dialog, SnackBar,
  NavigationBar, InputDecoration, Divider) read the extension so the ~40 Figma components get
  their look without per-screen styling.
- `MaterialApp.router(theme: light, darkTheme: dark, themeMode: settings)` with the P6 choice
  stored locally (SharedPreferences) — no backend needed.
- `MoaColors.lerp` and `MoaType.lerp` implemented so theme switches animate.
- The two old classes (`AppColors`, `ColorResources`) become deprecated aliases, then go once the
  881 + 195 + 10 call sites are moved. Add a custom lint (or a grep in CI) that fails on new
  `Color(0x…)`, `fontSize:` and `Colors.` literals under `lib/features`.
- Live-room themes (`live_theme.dart`) stay a separate, organiser-chosen palette layered on top.

### 5.4 Share one token JSON with the web's @moa/dc?
**Yes.** `moa_web_wt/dc-base/packages/dc/tokens/tokens.json` is already "the source of truth for
the redesign's tokens (Figma file HWxdE3…)", with `color.light` / `color.dark`, `size` (radius +
space), `motion`, `type`, `font`, `breakpoint`, and a generator (`scripts/tokens.mjs`) that writes
CSS and has a `--check` mode with a sha256 header. The app frames use the same `--dc-*`
variables with the same values (dark `--dc-bg` #151918, `--dc-ink` #eef1ee, etc.).

Plan: add `scripts/tokens-dart.mjs` beside it that writes `moa_tokens.g.dart`; copy
`tokens.json` into the app repo as `design/tokens.json` with its sha256, and a CI check that the
Dart file matches the JSON. Gaps to close in tokens.json first: the app-only variables
`--color-bg-button-ink`, `--color-text-on-button-ink`, `--color-bg-badge`, `--color-bg-ink`,
`--text-on-secondary(-muted)` (missing or partial today), the `Elevation/Pill` shadow, and the
mobile type scale (Display/S 26, Button MD 20, Base 15, Overline +6) as a `type.mobile` group.
Owner/dev decision O8: who owns the JSON (web repo, with the app copying a pinned version, is the
simplest).

---

## 6. Pixel method

Today there are **no golden tests** (`matchesGoldenFile` appears nowhere in `test/`); there is a
`test/fixtures` folder and `mocktail`, `fake_async` are already dev dependencies.

**Golden tests, one per frame.**
1. `test/goldens/` with one file per Figma section (`onboarding_golden_test.dart` …). Each test
   pumps the real page widget inside `ProviderScope(overrides: […])` with fake repositories that
   return fixtures — no network, no Dio.
2. Surface = the frame's logical size: 393 × 852 (or the frame's full height for scrolling frames,
   e.g. H1 393 × 2510, rendered with the scroll view unbounded via a tall surface),
   `devicePixelRatio: 3`, `textScaler: 1.0`, platform iOS; the K set at 412 × 915, platform
   Android. Status bar and gesture bar: a test-only overlay with the Figma Status Bar so the
   offsets match.
3. Two goldens per frame: `light` and `dark` (`themeMode` override). 117 × 2 + widgets = 236.
4. **Fonts:** load DM Sans, Bebas Neue and the Lucide font from `assets/` in
   `test/flutter_test_config.dart` (`FontLoader`), otherwise Flutter's Ahem font draws boxes.
5. **Fixtures:** one JSON per frame in `test/fixtures/redesign/`, built from the frame's own copy
   ("Nikhil Varma", "Build with AI — 24h hackathon", "212 / 475 checked in"), so the golden and the
   frame show the same words. Images: local PNG fixtures through a fake `ImageCache`/
   `CachedNetworkImage` provider; clock fixed with `withClock` / `fake_async` (countdowns, "2
   hours ago"); random/QR seeds fixed.
6. **Reference images:** export each frame from Figma at 3× (`get_screenshot` / REST
   `images?scale=3`) into `test/goldens/figma/`. A comparator (`LocalFileComparator` subclass)
   compares the Flutter golden against the Figma PNG with a **tolerance**: per-pixel ΔE ≤ 2.3
   (just-noticeable), ≤ 0.5 % of pixels allowed over it, and anti-aliasing excluded on text
   edges. Text rendering differs between Skia and Figma, so a second, strict comparator compares
   Flutter against its own last approved golden (0 % diff) to catch regressions.
7. Run on one pinned CI image (Linux, fixed Flutter version) — goldens are platform-sensitive.
   Mark with `@Tags(['golden'])` so they can run apart from the unit suite.

**Side-by-side checks.** A script (`tool/compare_frames.dart` or Python) writes for each frame a
3-panel PNG — Figma | Flutter | difference heat-map — and an HTML index sorted by diff %, which a
reviewer reads before approving a screen. Every screen PR attaches its panels. Measure spacing
with the Figma node's `absoluteBoundingBox` (from `get_metadata`) against `tester.getRect(find.byKey(...))`
for the key elements (title, primary button, tab bar) — ±0.5 pt.

**Done for a screen** = light + dark goldens within tolerance, side-by-side approved, text scale
1.3× golden added (no overflow), and the K-set width (412) passes for shared layouts.

---

## 7. Fully working: action → repository → endpoint

✓ exists and the app calls it · ◐ endpoint exists, app does not call it (or calls it from a
widget) · ✗ missing (see D#).

**Architecture finding.** 17 UI files call `APIService.instance.request(...)` straight from
widgets, with no repository: `individual_event_page.dart` (3,481 lines, 5 calls incl. register
again `:677` and rate `:1984`), `event_form_page.dart` (1,528 lines, register `:755`),
`settings_page.dart` (delete account `:227`), `shared/widgets/clubs_option_screen.dart` (pin
`:167`), `custom_search_delegate.dart:23`, `explore_events_page.dart`, `club_events_page.dart`,
`explore_more_clubs_page.dart`, `edit_profile_page.dart`, `onboarding_details_page.dart`. The
redesign should move each into its feature's repository (Riverpod provider) so the new widgets are
pure and goldens can fake the data. Note `settings_page.dart:227-233`: account deletion called
`/api/v1/api/v1/user/delete` and 404'd until the recent fix — a sign of untested direct calls.

| Screen | Action | Repository / API class | Endpoint | Status |
|---|---|---|---|---|
| O2 | email sign-in | `AuthenticationService.signInWithEmail` | `POST /auth/token` | ◐ (no UI) |
| O3–O4 | forgot / reset | `PasswordResetService` | `/auth/password/forgot`, `/reset` | ✓ |
| O5 | create profile | `ProfileRemoteDataSource` (+ direct call in `onboarding_details_page`) | `/user/profile/create` | ✓ (move) |
| O6 | search college | `ProfileRemoteDataSource` | `/orgs/list` (all) | ✗ D1 |
| O7 | pick interests | `ProfileRemoteDataSource` | `/user/interests/select` | ✓ |
| O9–O11 | photo / avatar | `ProfileRemoteDataSource` | `/user/profile/update-picture`, `/user/avatar/select` | ✓ |
| O12 | follow suggested clubs | `ClubFollowService` | `/clubs/follow/{id}` ✓; list ✗ D5 | ◐ |
| H0/H5 | discover home | `DiscoverRemoteDataSource` | `/discover/home` | ✓ |
| H1 | for you + next event | `saved_feed.dart` (direct) | `/events/for-you`, `/events/list?is_registered` | ✓ (move) |
| H2 | following feed | `saved_feed.dart` + `ThreadRemoteDataSource` | `/events/list?is_following`, `/threads/feed` | ✓ |
| H4 | event-day strip | `LiveRemoteDataSource` | `/events/{id}/live/banner` | ✓ |
| H6 | list, read, read all, dismiss | `NotificationRemoteDataSource` | `/notifications/fetch-list`, `/read/{id}`, `/read-all`, `DELETE /{id}` | ◐ dismiss not called |
| X1/X3/X4 | search + filter | `DiscoverRemoteDataSource` | `/discover/events` (keyset `after`) | ✓ |
| X2 | typeahead | `custom_search_delegate.dart:23` (direct) | `/events/list?search=` | ◐ → `/discover/events?q`, D3 |
| X5 | relax filters | — | — | ✗ D3 |
| X6 | calendar | `DiscoverRemoteDataSource.calendar` | `/discover/calendar` | ✓ |
| X7 | topic | `TopicRemoteDataSource` | `/interests/topics/{slug}` | ✓ (stats ✗ D4) |
| X8 | clubs directory | `DiscoverRemoteDataSource` | `/discover/clubs` | ✓ |
| X9 | location | `discover_cities.dart` (fixed list) | `/discover/locate` | ◐ + ✗ D2 |
| E1 | event page | `EventPageRemoteDataSource` | `/discover/events/{ref}`, `/events/info/{ref}` | ✓ |
| E3 | ticket types | `TicketingApi` | `/events/{ref}/ticket-types`, `/discount-codes/check` | ✓ |
| E4 | register | direct in `event_form_page.dart:755` | `/events/registration/{id}/register` | ✓ (move) |
| E5–E7 | pay | `PaymentRemoteDataSource` | `/payments/orders`, `/payments/verify` | ✓; status ✗ D7, hold ✗ D8 |
| E9 | request | `RegistrationRequestsApi` | `/registration-requests/{token}`, `/withdraw` | ✓ |
| E10 | waitlist / offer | `TicketingApi` | `/events/{ref}/waitlist`, `/waitlist/offers/{t}/claim` | ✓ |
| E11 | agree guidelines | — | — | ✗ D10 |
| E12 | recap | — | — | ✗ D9 |
| E13 | rate | direct in `individual_event_page.dart:1984` | `/events/rate/{id}` | ✓ (tags ✗ D11) |
| E14 | speaker, follow | `SpeakersApi` | `/speakers/{slug}`, follow | ✓ |
| E15–E18 | survey | `FeedbackSurveyDatasource` | `/events/{id}/feedback/{reg}` | ✓ |
| T1/T5 | my tickets | `SavedTicketsRepository` | `/events/list?is_registered&is_ended` | ✓ |
| T2 | saved events | — | — | ✗ D12 |
| T3/T4 | QR, offline, wallet | `SavedTicketsLocalDataSource`, `ticket_view_page.dart` | `/events/tickets/{code}/image`, `wallet.pkpass` | ✓ |
| T6/T7 | cancel + refund | `WebsiteHandoffPage` | `/tickets/cancel/{token}` (free only, public) | ✗ D13 |
| T8/T9 | certificates | `CertificateRemoteDataSource` | `/events/list` (!), `/verify/certificates/{code}` | ✓ (list reads events, see §8) |
| L1–L4, L14–L15 | room, polls, Q&A | `LiveRoomApi` | `/events/{id}/live`, `/live/stream` (SSE), `/polls/{id}/respond`, `/questions`, `/questions/{id}/vote` | ✓ |
| L5–L12 | quiz | `LiveRoomApi` | `/live/quiz/play`, `/quiz/answer`, `/live/quiz/join` | ✓ (D14) |
| L7/L13 | quest | `QuestApi` | `/events/{id}/quest`, `/quest/code` | ✓ |
| L8 | quest board | `QuestApi` | `/events/{id}/quest/leaderboard` | ✓ (opt-out ✗ D15) |
| L9/L16 | reward QR | `QuestApi` | `/quest/claims/{id}/size` ✓; code ✗ D16 | ◐ |
| C1/C2 | follow, pin, mute | `ClubFollowService`, `clubs_option_screen.dart` (direct), `PushSettingsRemoteDataSource` | `/clubs/follow`, `/clubs/pin/{id}`, `/notifications/mutes/clubs/{id}` | ✓ (move pin) |
| C3/C4 | club page, posts | `club_page_source.dart`, `ThreadRemoteDataSource` | `/discover/clubs/{slug}`, `/clubs/{id}/threads` | ✓ (rating ✗ D19) |
| C5 | vote, like, comment | `ThreadRemoteDataSource` (`:148`, `:155`, `:166`) | `/threads/{id}/vote`, `/like`, `/comments` | ✓ (comment likes ✗ D20) |
| C6–C9 | network | `NetworkApi`, `ProfilesApi` | `/network`, `/me/qr`, `/profiles/by-code/{code}`, `PATCH /network/{id}` | ✓ |
| P2–P3 | edit profile | `ProfileRemoteDataSource` + direct in `edit_profile_page` | `/user/profile/update` | ✓ (move) |
| P4 | privacy switches | `ProfilesApi` | `PATCH /me/profile`, `/user/preferences` | ✓ (D15) |
| P5 | badges | `BadgeRemoteDataSource` | `/badges/me`, `/badges/definitions` | ✓ (D21) |
| P6 | appearance, data export, delete | local / — / direct `settings_page.dart:227` | — / ✗ D22 / `DELETE /user/delete` | ◐ |
| P7 | notification prefs | `PushSettingsRemoteDataSource` | `/notifications/settings` | ◐ D23 |
| P8–P9 | help, support | `SupportApi` | `/support/help`, `/support/requests/{id}/replies`, `/support/uploads` | ✓ (D24) |
| D1 | volunteer events | `VolunteerRemoteDataSource` | `/events/volunteer/my-events` | ✓ (counts ✗ D25) |
| D2–D10 | scan, search, offline | `GateApi` | `/gate/context`, `/gate/scan`, `/gate/scan-batch`, `/gate/search`, `/gate/check-in/{id}` | ✓ |
| D11 | station | — | — | ✗ D26 |
| D12–D17 | swag desk | `GateApi` (merch only) | `/gate/merch/{item}/collect` ✓; `/gate/quests/{reg}`, `/gate/quests/claims/{id}/handover` ◐; by-code ✗ D17; summary ✗ D18 | ◐ |

---

## 8. Scale and optimal

The target: a person with years of tickets, hundreds of certificates and contacts, and an event
room with thousands of people voting at once. Paths are under `lib/` (app) and `backend/app/api/`
(backend, `origin/master`).

### 8.1 Worst problems, in order
| # | Where | Problem | Fix |
|---|---|---|---|
| S1 | `features/profile/data/datasources/certificate_remote_datasource.dart:42-48, :82` | Certificates are found by reading **up to 10 × 100 registrations** from `/events/list`, all into memory, then filtered and sorted on the phone (`certificates_provider.dart:146-153`). A heavy user pays 10 requests and ~1,000 rows every open of T8 | backend `GET /me/certificates?after=&limit=30&sort=` (keyset on `issued_at, id`); the app pages with the existing `paged_list.dart` |
| S2 | `orgs/router.py:73-75` → `orgs/service.py:57-59`; app `onboarding_details_page.dart:438-450` | `/orgs/list` returns **every organisation**, unpaged; the app filters it with `toLowerCase().contains` per item per keystroke and `setState`s the whole page each time | D1: `/orgs/search?q=` on a trigram index (clubs and events already have `gin_trgm_ops` indexes: `clubs/models.py:123-124`, `events/models.py:274-281`); debounce 250 ms |
| S3 | `features/live/presentation/pages/live_room_page.dart:68` | Every live-room snapshot from the SSE stream does `setState(() => _state = s)` on the whole page: updates, polls, Q&A list, quiz card and quest card all rebuild on every vote anyone casts | split the room into Riverpod providers per part (`liveUpdatesProvider`, `livePollProvider(id)`, `liveQuestionsProvider`) and `ref.watch(...select(...))` so a vote rebuilds one bar; keep the stream client as the single source; `RepaintBoundary` per card |
| S4 | `events/router.py:520-556` (`GET /events/list`) | Offset paging (deep pages scan and skip); `is_registered=true` runs `merge_guests_now` (a write) on **every** page read | keyset `after` like `/discover/events` already has (`discover/router.py:79-80`); merge guests once at sign-in / on a push, not on each list read |
| S5 | app list screens | 57 `ListView(` with fixed children vs 50 builder/sliver lists; 11 `shrinkWrap: true` (each lays out every child) | the redesign builds every feed as `CustomScrollView` + `SliverList.builder`; no `shrinkWrap` inside scroll views; `itemExtent`/`prototypeItem` for fixed rows (tickets, notifications, door search) |
| S6 | images | `AppNetworkImage` (`shared/widgets/app_network_image.dart:16-32`) decodes at the box size × DPR — good — but 19 files bypass it with raw `NetworkImage`/`CachedNetworkImageProvider` and **no** decode size: `thread_card.dart:329` (every post in the feed), `club_logo.dart:83` (every list row), `certificate_list_card.dart:81`, `speaker_page.dart`, `hosted_by.dart`, `profile_view.dart`, `live_poll_card.dart`, `live_order_list.dart`, `merch_picker.dart`, `quest_card.dart` | route all through one `MoaImage` that wraps `ResizeImage` / `memCacheWidth` from `decodeWidthFor`; server-side thumbnails (`?w=`) already handled by `shared/utils/image_url.dart` |
| S7 | `/events/volunteer/my-events` (`events/volunteer/router.py:102-106`) | unpaged list | fine at today's sizes; add `limit` with D25 |
| S8 | home Following (G7) | two paged sources (events + posts) must be merged | k-way merge of two sorted pages in a provider, not in `build()`; keep each source's cursor |

### 8.2 Checks that came back clean (keep as is)
- **Sets for membership:** `clubs_page.dart:118` (`pinnedIds` is a Set), `quiz_inputs.dart:429`
  (`_picks` Set), `live_room_cubit.dart:179` (`voting` Set), `networking_page.dart:188` (`hidden`
  Set). No O(n²) `firstWhere`-in-a-loop hot spots found in presentation (51 `where/firstWhere`
  uses, all on short lists: form questions, ticket types, quiz options).
- **Sorting in build():** none found in widgets; the only sorts are in providers
  (`certificates_provider.dart:146-153`, which goes away with S1) and `gate_controller.dart:287`.
- **Paging that exists:** `/discover/events` and `/discover/threads` (keyset `after`,
  `discover/router.py:79-80, :211`), `/notifications/fetch-list` (keyset `cursor`,
  `notifications/router.py:32-40`), `/user/following` (paged), `/network` (paged),
  `/threads/{id}/comments` (paged). The app's feeds page at 10 (`saved_feed.dart:30`).
- **No N+1 in `/events/list`:** registrations for the page are read in one `IN` query
  (`events/router.py:557-566`).
- **Search:** events and clubs use trigram indexes, and a Meilisearch path exists
  (`events/service.py:820-826`).

### 8.3 Cache and offline
- `core/cache/api_cache.dart` + `api_cache_interceptor.dart` save GET answers with `ETag` /
  `Last-Modified` and send `If-None-Match`; the backend sends ETags only on event routes today
  (`events/router.py`, 21 mentions; tickets and certificates 1 each). Add ETags to
  `/discover/home`, `/notifications/fetch-list`, `/threads/feed`, `/user/following`, `/badges/me`
  so 304s replace full bodies.
- Tickets work offline (`saved_tickets_local_datasource.dart`); door scans queue offline
  (`saved_scans.dart` → `/gate/scan-batch`). Keep both. Add offline reads for T8 certificates
  (after S1) and C6 people.
- `network_status.dart:13` — no connectivity plugin; offline is inferred from failed calls. The
  T4 / D9 banners need a reliable signal: add `connectivity_plus` plus the existing failure
  inference.
- Image disk cache: 1,500 / 400 objects, 30 days (`core/cache/image_caches.dart:47-68`) — fine.
- Use `keepAlive` providers for the five tab roots so switching tabs does not refetch; invalidate
  on pull-to-refresh and on the relevant push (e.g. `ticket.updated`).

### 8.4 Backend endpoints the redesigned screens use
| Endpoint | Paging | Index / N+1 | Note |
|---|---|---|---|
| `/discover/home`, `/discover/events`, `/discover/clubs`, `/discover/calendar` | keyset `after` (events), offset ≤ 1000 | trigram + geo | ✓ |
| `/events/for-you`, `/events/list` | offset | batched registrations | S4 |
| `/threads/feed`, `/clubs/{id}/threads` | offset + `after` | — | ✓ |
| `/notifications/fetch-list` | keyset cursor | shared inbox rows | ✓ |
| `/orgs/list` | **none** | none | S2 / D1 |
| `/events/list` for certificates | offset × 10 | — | S1 |
| `/network` | paged + search | — | ✓ |
| `/events/{id}/live` + `/live/stream` | snapshot over SSE | — | send deltas (poll id + counts) instead of whole snapshots once rooms pass ~1k people |
| `/events/volunteer/my-events` | none | — | S7 |
| `/gate/search` | top-N | — | ✓ |

---

## 9. Plan in waves

Effort: S ≤ 1 week · M 1–2 weeks · L 3+ weeks, for one Flutter developer (app) and one backend
developer running in parallel. Each wave ends with a store-ready build behind a remote flag
(`redesign_v2`) so the old screens stay live until the owner flips it.

| Wave | Scope | Effort | Weeks |
|---|---|---|---|
| **W0 Foundation** | tokens.json → `moa_tokens.g.dart`; `MoaColors`/`MoaType` extensions; light + dark `ThemeData` (§5.3); Lucide icon set; one font name each; the ~40 DS/14 mobile components (Tab Bar, App Bar, Mobile Button, Chip, Search Bar, Sheet Header, List Row, Toggle Tabs, Segmented, Event Post, Explore Event Row, Next Event Card, Event Info Tile, Topic Tile, Popular Club Card, Notification Item, Badge Tile, Day Cell, QR Art…) each with a light + dark golden; golden harness + Figma comparator (§6); `MoaImage` (S6) | M | 2 |
| **W1 Shell + discovery** | new tab IA + deep-link remap (G1); Home H0–H7 (G6, G7, G8); Explore X1, X3, X4, X6, X7, X8; Tickets T1, T3–T5, T8–T10 (G16); move `saved_feed.dart`, `custom_search_delegate.dart`, `explore_events_page.dart` calls into repositories | M | 2 |
| **W2 Event + onboarding** | O1–O12 (G2, G3); E1–E4, E8–E10, E13–E18; split `individual_event_page.dart` (3,481 lines) and `event_form_page.dart` (1,528) into sections + repositories | M–L | 2–3 |
| **W3 Live, Community, Profile, Door** | L1–L16 with the provider split (S3); C1–C9; P1–P11 (G20 appearance, G23 terms); D1–D10; the §2 screens G27–G49 restyled with the same components | L | 3 |
| **W4 Backend (parallel from W1)** | D1 org search, D2/D3 places + suggest + facets, D4/D5/D19 counts, D6–D8 payment status + hold, D9/D10/D11 event fields, D12 saved events, D13 paid self-cancel + refund status, D14–D18 quiz/quest/desk, D20–D26; S1 `/me/certificates`, S4 keyset `/events/list`, ETags (§8.3); one migration, proven on a scratch DB first | L | 3–4 |
| **W5 Backend-dependent screens** | X2, X5, X9 (G9–G11 + location plugin); E5–E7 UPI-first (G12); E11, E12; T2, T6, T7 (G15, G17); L8–L9, L16 (G18, G19); P6 data export, P7 (G21, G22); D11–D17 (G24, G25) | M–L | 2–3 |
| **W6 Finish** | Android K set at 412 dp (G26); text-scale 1.3× goldens; all 236 goldens in tolerance; remove `AppColors`/`ColorResources` and the literal-ban lint goes strict; widgets W1/W2 checked on devices; store release | S–M | 1–2 |

**Total:** about **11–14 weeks** calendar for the app (W0–W3 and W5–W6 back to back) with the
backend's W4 in parallel. W0–W3 (about 9–10 weeks) need no backend change at all; they cover 91
of the 119 frames.

### Owner decisions
| O# | Decision | Why it matters |
|---|---|---|
| O1 | Accept the new tabs (Tickets becomes a tab; Network + Clubs merge into Community) | moves deep links, notification taps and widget links; users relearn the bar |
| O2 | Email + password sign-in on the Welcome screen (O2) for everyone, or only for reviewers | App Store "Sign in with Apple" parity is kept either way |
| O3 | Paid self-cancel in the app: refund rule (until when, any fee, who pays the gateway fee), and whether clubs can turn it off | D13; today only free tickets can be given back, by email link |
| O4 | UPI-first checkout of our own (E5–E7) vs keeping Razorpay's standard sheet; seat hold length (10 min?) | custom UI needs Razorpay S2S/intent flows, a status endpoint and a hold; more fraud/edge cases |
| O5 | Interests: onboarding says "up to 5", Edit interests says "at least 3" — which rule? | |
| O6 | Dark mode: default to the phone's setting? | |
| O7 | Frames for screens Figma does not draw: competitions (G35), games (G44), share kits / posters (G43) | needed before W3 can finish them pixel-for-pixel |
| O8 | Who owns tokens.json — the web `@moa/dc` package, with the app copying a pinned version? | §5.4 |
| O9 | Saved events (T2): build it? | D12, new feature |
| O10 | Per-event participant guidelines with an agree step (E11) | D10, dashboard work for clubs too |
| O11 | Leaderboards: shown by default with an opt-out, or opt-in? Names as "first name + initial" everywhere? | D15, privacy |
| O12 | "Download my data" (DPDP Act) and quiet hours (P7) — in scope now? | D22, D23 |
| O13 | Location: ask for GPS on Explore (X9), or only the city list? | a new permission prompt and store privacy labels |
| O14 | Ship behind a remote flag with both UIs in one binary, or a hard cut-over release? | app size and test cost vs safer rollout |
