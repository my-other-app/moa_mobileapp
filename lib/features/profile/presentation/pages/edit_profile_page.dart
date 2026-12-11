import 'package:dio/dio.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart' show Organization;
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/edit_profile_view.dart';
import 'package:finnet/features/profile/presentation/redesign/profile_view.dart' show ordinal;
import 'package:finnet/features/profile/presentation/widgets/change_avatar_sheet.dart';
import 'package:finnet/features/profile/presentation/widgets/my_picture.dart';
import 'package:finnet/features/profile/presentation/widgets/organization_search_sheet.dart';
import 'package:finnet/shared/widgets/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Edit profile (Figma P2): picture, name, college, WhatsApp number, the
/// sign-in email (read-only), interests, year of study; SAVE CHANGES.
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  /// Their picture at the top, which opens "Change Avatar".
  static const pictureKey = ValueKey('edit-profile-picture');

  /// CHANGE, beside the picture.
  static const changePictureKey = ValueKey('edit-profile-change-picture');

  /// The cross that takes their college off, shown while they have one.
  static const clearCollegeKey = ValueKey('edit-profile-clear-college');

  static const yearKey = ValueKey('edit-profile-year');
  static const saveKey = ValueKey('edit-profile-save');

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _whatsapp = TextEditingController();
  final _college = TextEditingController();
  final _whatsappFocus = FocusNode();

  /// Their college, or null for none: it is optional. SAVE sends it as
  /// `org_id`, and the server clears the college when `org_id` is left out.
  Organization? _org;

  /// Year of study (null: none); sent only when changed (0 clears).
  int? _year;
  int? _initialYear;

  /// The number is shown masked until tapped.
  bool _editingWhatsapp = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = ref.read(profileProvider).profile;
      if (p != null) {
        _name.text = p.fullName;
        _whatsapp.text = p.whatsapp ?? '';
        // Their own college from the start, not one picked off the list: a
        // SAVE before the list arrives, or when it never does, keeps it.
        _setCollege(p.organization);
        _year = _initialYear = p.year;
      }
      // Start reading the college list (once a session) so the search
      // answers at once when opened.
      if (mounted) {
        ref.read(organizationIndexProvider);
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _whatsapp.dispose();
    _college.dispose();
    _whatsappFocus.dispose();
    super.dispose();
  }

  void _setCollege(Organization? org) {
    _org = org;
    _college.text = org?.name.trim() ?? '';
  }

  Future<void> _pickCollege() async {
    final picked = await showOrganizationSearchSheet(context);
    if (!mounted || picked == null) return;
    setState(() => _setCollege(picked));
  }

  Future<void> _pickYear() async {
    final picked = await showYearOfStudySheet(context, current: _year);
    if (!mounted || picked == null) return;
    setState(() => _year = picked == 0 ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;
    final interests = profile?.interests ?? const [];
    final masked = _editingWhatsapp ? null : maskedWhatsapp(_whatsapp.text);
    return MoaThemeScope(
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.moa.bg,
          body: SafeArea(
            bottom: false,
            child: EditProfileView(
              formKey: _formKey,
              picture: const MyPicture(size: 64),
              pictureKey: EditProfilePage.pictureKey,
              changeKey: EditProfilePage.changePictureKey,
              // A pick takes effect at once, like on sign-up; Save is for
              // the fields.
              onChangePicture: () => changeAvatar(context),
              name: _name,
              nameValidator: (v) => v == null || v.trim().isEmpty ? 'Please enter your name' : null,
              college: _college,
              onCollege: _pickCollege,
              clearCollegeKey: EditProfilePage.clearCollegeKey,
              onClearCollege: () => setState(() => _setCollege(null)),
              whatsapp: _whatsapp,
              whatsappFocus: _whatsappFocus,
              whatsappMasked: masked,
              onEditWhatsapp: () {
                setState(() => _editingWhatsapp = true);
                WidgetsBinding.instance.addPostFrameCallback((_) => _whatsappFocus.requestFocus());
              },
              // Optional, as on sign-up, and checked the same way when given.
              whatsappValidator: (v) {
                final n = v?.trim() ?? '';
                return n.isNotEmpty && n.length != 10 ? 'Please enter a valid 10-digit number' : null;
              },
              email: profile?.email,
              emailHelper: emailHelperFor(profile?.provider),
              interestsLine: interestsLine([for (final i in interests) i.name]),
              onInterests: () => context.push('/profile/interests'),
              year: _year == null ? null : '${ordinal(_year!)} year',
              onYear: _pickYear,
              yearKey: EditProfilePage.yearKey,
              saving: _saving,
              saveKey: EditProfilePage.saveKey,
              onSave: _save,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    // /user/profile/update sets every field it is given and clears the ones
    // left out, so a blank WhatsApp number or no college is left out. The
    // year is sent only when changed (0 clears it; left out keeps it).
    final whatsapp = _whatsapp.text.trim();
    try {
      final response = await APIService.instance.request(
        contentType: Headers.formUrlEncodedContentType,
        '/user/profile/update',
        DioMethod.post,
        param: {
          'full_name': _name.text.trim(),
          if (whatsapp.isNotEmpty) 'whatsapp': whatsapp,
          if (_org != null) 'org_id': _org!.id,
          if (_year != _initialYear) 'year': _year ?? 0,
        },
      );
      if (response.statusCode == 200 && mounted) {
        await ref.read(profileProvider.notifier).loadProfile();
        if (mounted) {
          showToast(context, 'Profile updated successfully');
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      // APIService.request throws an ApiException for every failed call;
      // extractErrorMessage reads the server's message off it.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(extractErrorMessage(e, defaultMessage: 'Could not save your profile.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
