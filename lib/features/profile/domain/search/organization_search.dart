import 'package:finnet/features/profile/domain/entities/profile_entity.dart';

/// Finds organisations (colleges) by name for the pickers.
///
/// Today [IndexedOrganizationSearch] answers from the one list `/orgs/list`
/// gives, read once a session; once the server has `GET /orgs/search`
/// (docs/app-scale/BACKEND_NEEDS.md) `organizationSearchProvider` returns
/// [ServerOrganizationSearch] instead -- the pickers do not change.
abstract class OrganizationSearch {
  /// Up to [limit] organisations whose name matches [query], best first;
  /// an empty query gives the first [limit].
  Future<List<Organization>> search(String query, {int limit = 30});
}

/// The answers of a search by name over a list held on the phone: names
/// are lower-cased once, when the index is built, not per keystroke.
class OrgIndex {
  OrgIndex(List<Organization> organizations)
      : _orgs = List.unmodifiable(organizations),
        _keys = [for (final o in organizations) o.name.toLowerCase()];

  final List<Organization> _orgs;
  final List<String> _keys;

  int get length => _orgs.length;

  /// Names starting with [query] first, then names with a word starting
  /// with it, then names containing it; each in list order. Stops once
  /// [limit] are found in the first group(s) that fill it.
  List<Organization> search(String query, {int limit = 30}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _orgs.take(limit).toList();
    final starts = <Organization>[];
    final words = <Organization>[];
    final contains = <Organization>[];
    for (var i = 0; i < _keys.length && starts.length < limit; i++) {
      final key = _keys[i];
      final at = key.indexOf(q);
      if (at < 0) continue;
      if (at == 0) {
        starts.add(_orgs[i]);
      } else if (key.contains(' $q')) {
        if (words.length < limit) words.add(_orgs[i]);
      } else if (contains.length < limit) {
        contains.add(_orgs[i]);
      }
    }
    return [...starts, ...words, ...contains].take(limit).toList();
  }
}

/// Searches an [OrgIndex] built from the full list, loaded on first use.
class IndexedOrganizationSearch implements OrganizationSearch {
  IndexedOrganizationSearch(this._index);

  final Future<OrgIndex> Function() _index;

  @override
  Future<List<Organization>> search(String query, {int limit = 30}) async =>
      (await _index()).search(query, limit: limit);
}

/// Asks the server (`GET /orgs/search?q=&limit=`).
class ServerOrganizationSearch implements OrganizationSearch {
  ServerOrganizationSearch(this._search);

  final Future<List<Organization>> Function(String query, int limit) _search;

  @override
  Future<List<Organization>> search(String query, {int limit = 30}) =>
      _search(query.trim(), limit);
}
