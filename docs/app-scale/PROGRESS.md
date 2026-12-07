# App scale fixes (fix/app-scale)

Source: PARITY.md section 8 (docs/app-redesign-parity @ 12b15ea).
Backend changes needed: BACKEND_NEEDS.md.

- [x] S1 Certificates: one page at a time (ongoing, then ended newest first);
      the rest only for search / another order / pinned; filter + sort memoised
      in `shownCertificatesProvider`
- [x] S2 College picker: list read once a session into `OrgIndex` (names
      lower-cased once); search sheet, 300 ms debounce, lazy list; one-word
      switch to `/orgs/search`
- [x] S3 Live room: `ValueNotifier` + `SelectedValueBuilder` per part with
      `RepaintBoundary`; unchanged snapshot parts keep their objects
      (`LiveRoom.sharingWith`)
- [x] S4 Ticket list and event feeds: `FeedPaging` follows the server's
      `next`, `next_cursor` → `after=`, dedupes rows with a Set
- [x] S6 Images: already via `AppNetworkImage` on main; 2 unsized slots fixed;
      a scan test fails on any unsized call
- [~] API calls in UI: moved: 4 event feeds, explore events, explore clubs,
      club events, search (ListSource); club card follow, hide, pin
      (ClubListActions); onboarding and edit-profile org lists (repository)
- [x] BACKEND_NEEDS.md written

## Open
- API calls still in UI (W2, with the page splits): individual_event_page (5),
  event_form_page (3), ticket_view_page, networking_page, settings_page
  (delete), onboarding_details_page (profile create), edit_profile_page
  (profile update), interests_selection_page, ticket_details_provider.
- Event form's organisation dropdown still lists every org (shared cached
  list now); move it to the search sheet.
- S5 (ListView with fixed children / shrinkWrap) is redesign W1-W3 work.
- `test/core/cache/saved_screens_test.dart` has 1 failure that is already on
  origin/main (upcoming registrations saved-then-fresh).
