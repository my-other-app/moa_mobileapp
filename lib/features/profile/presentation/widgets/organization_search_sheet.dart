import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';

/// Pick an organisation by searching for it. Returns the one tapped, or
/// null when dismissed.
///
/// The college list can be every college in the country, so it is never
/// laid out whole: the search ([organizationSearchProvider]) answers a
/// short list a keystroke pause (300 ms) after typing, and the list is
/// built lazily.
Future<Organization?> showOrganizationSearchSheet(
  BuildContext context, {
  String hint = 'Search...',
}) {
  return showModalBottomSheet<Organization>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => OrganizationSearchSheet(hint: hint),
  );
}

class OrganizationSearchSheet extends ConsumerStatefulWidget {
  const OrganizationSearchSheet({super.key, this.hint = 'Search...'});

  final String hint;

  /// The pause after typing before a search is sent.
  static const debounce = Duration(milliseconds: 300);

  /// Rows asked for at once.
  static const limit = 30;

  static const fieldKey = ValueKey('organization-search-field');

  @override
  ConsumerState<OrganizationSearchSheet> createState() =>
      _OrganizationSearchSheetState();
}

class _OrganizationSearchSheetState
    extends ConsumerState<OrganizationSearchSheet> {
  final _results = ValueNotifier<List<Organization>?>(null);
  Timer? _timer;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _run('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _results.dispose();
    super.dispose();
  }

  void _onChanged(String query) {
    _timer?.cancel();
    _timer = Timer(OrganizationSearchSheet.debounce, () => _run(query));
  }

  Future<void> _run(String query) async {
    final ticket = ++_asked;
    List<Organization> found;
    try {
      found = await ref
          .read(organizationSearchProvider)
          .search(query, limit: OrganizationSearchSheet.limit);
    } catch (_) {
      found = const [];
    }
    // An older search answering late is dropped.
    if (!mounted || ticket != _asked) return;
    _results.value = found;
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.7;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                key: OrganizationSearchSheet.fieldKey,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  hintText: widget.hint,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              ),
            ),
            Expanded(
              // Only the list redraws as answers come.
              child: ValueListenableBuilder<List<Organization>?>(
                valueListenable: _results,
                builder: (context, found, _) {
                  if (found == null) return const Center(child: AppSpinner());
                  if (found.isEmpty) {
                    return const Center(child: Text('No matches'));
                  }
                  return ListView.builder(
                    itemCount: found.length,
                    itemExtent: 48,
                    itemBuilder: (context, i) => _OrgRow(org: found[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrgRow extends StatelessWidget {
  const _OrgRow({required this.org});

  final Organization org;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(org),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            org.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontFamily: 'DMSans',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
