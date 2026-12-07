# App scale fixes (fix/app-scale)

Source: PARITY.md section 8 (docs/app-redesign-parity @ 12b15ea).

- [x] S1 Certificates: lazy pages, memoised filter, load-all only for search/sort
- [x] S2 College picker: debounced search, prebuilt index, repository seam for /orgs/search
- [x] S3 Live room: narrow rebuilds per part
- [x] S4 Ticket list: server `next`, cursor-ready (after=), dedupe (FeedPaging)
- [x] S6 Images: already via AppNetworkImage on main; 2 unsized slots fixed + scan test
- [ ] API calls in UI moved behind repositories
- [ ] BACKEND_NEEDS.md written
