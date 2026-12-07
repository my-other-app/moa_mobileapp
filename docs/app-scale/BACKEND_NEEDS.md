# Backend changes the app's scale fixes need

The app is already shaped for each; the switch is noted per item. Nothing
here is built on the backend yet (read at origin/master).

## 1. `GET /me/certificates` (S1)

Today the app finds certificates by walking `/events/list?is_registered=true`
(ongoing first, then `is_ended=true` newest first) and keeping rows with
`has_certificate`. A page costs up to 3 reads of 50 registrations.

- **Endpoint:** `GET /api/v1/me/certificates?after=&limit=30&q=&sort=newest|oldest|name|club`
  (auth required).
- **Response:** `{items: [<the event-list row shape Certificate.fromEventJson reads:
  id, name, event_datetime, ticket_id, has_certificate, certificate_no,
  certificate_url, club{name,logo}, category{name}, poster>], next_cursor: str|null}`.
- **Order / cursor:** keyset on `(issued_at DESC, registration_id DESC)`;
  `next_cursor` = opaque base64 of the last row's pair.
- **Search:** `q` over event name, club name, category name (trigram, the
  existing `gin_trgm_ops` indexes on events/clubs).
- **Index:** `event_registrations (user_id, certificate_issued_at DESC, id DESC)
  WHERE is_deleted = false AND certificate_issued_at IS NOT NULL` (or the
  certificates table's equivalent).
- **App switch:** `CertificateRemoteDataSourceImpl.certificatesPage` becomes one
  `GET` with `after: cursor`; return `CertificatePage(items, body['next_cursor'])`.
  Then `certificatesNeedAll` can send `q`/`sort` to the server instead of
  reading every page (`CertificatesPager.loadAll`).

## 2. `GET /orgs/search` (S2 / D1)

`/orgs/list` returns every organisation unpaged; the app now reads it once a
session and searches it on the phone.

- **Endpoint:** `GET /api/v1/orgs/search?q=&limit=30` (public, like `/orgs/list`).
- **Response:** `{items: [{id, name, type, address}], total?: int}`
  (a bare list also works: `_listFrom` reads either).
- **Match:** `name ILIKE q%` first, then word-prefix, then trigram similarity;
  empty `q` = first `limit` by name.
- **Index:** `CREATE INDEX ix_organizations_name_trgm ON organizations USING
  gin (lower(name) gin_trgm_ops) WHERE is_deleted = false;`
- **App switch:** in `profile_provider.dart`,
  `organizationSearchProvider` → `_searchOnServer(ref)` (one word). The data
  source (`searchOrganizations`) and repository method already call
  `/orgs/search`.
- Keep `/orgs/list` for the event form's "Organization/College" dropdown until
  it moves to the same search sheet.

## 3. Keyset paging on `/events/list` (S4)

`/events/list` pages by offset (deep pages scan and skip) and runs
`merge_guests_now` (a write) on every `is_registered=true` read.

- **Params:** add `after` (opaque) beside `offset`; when given, ignore `offset`.
- **Response:** add `next_cursor` (keep `next` for older apps).
- **Cursor:** `(event_datetime, id)` in the list's own direction
  (`is_ended=true` desc, else asc), as `/discover/events` already does.
- **Index:** `event_registrations (user_id, is_deleted, event_id)` plus the
  existing `ix_events_ends_at`; for registered lists consider
  `events (event_datetime, id)`.
- **Guests:** run `merge_guests_now` once at sign-in / on the merge push, not
  on each page read.
- **App switch:** none. `FeedPaging` follows `next_cursor` with `after=` as
  soon as the answer carries it; `certificatesPage` would use it too.

## 4. Smaller

- `GET /events/volunteer/my-events`: add `offset/limit` (S7).
- Live room: send deltas (poll id + counts) instead of whole snapshots past
  ~1k people. The app now redraws only changed parts, but still parses the
  whole snapshot each time.
- ETags on `/discover/home`, `/notifications/fetch-list`, `/threads/feed`,
  `/user/following`, `/badges/me` (the app's cache already sends
  `If-None-Match`).
