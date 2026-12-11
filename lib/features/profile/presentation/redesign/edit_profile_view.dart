// Edit profile (Figma P2 563:29756, dark 563:29919): the picture with
// CHANGE, Name, College (helper), WhatsApp number (shown masked until
// tapped), Email (read-only: how they sign in), Edit interests, then Year of
// study (not in Figma: P1 shows the year, so it needs a control here; kept
// below the drawing's last row), and the sticky SAVE CHANGES.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/profile/presentation/redesign/profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EditProfileView extends StatelessWidget {
  const EditProfileView({
    super.key,
    required this.picture,
    this.pictureKey,
    this.changeKey,
    this.onChangePicture,
    required this.name,
    this.nameValidator,
    required this.college,
    this.onCollege,
    this.onClearCollege,
    this.clearCollegeKey,
    required this.whatsapp,
    this.whatsappFocus,
    this.whatsappMasked,
    this.onEditWhatsapp,
    this.whatsappValidator,
    this.email,
    this.emailHelper,
    this.interestsLine,
    this.onInterests,
    this.year,
    this.onYear,
    this.yearKey,
    required this.onSave,
    this.saving = false,
    this.saveKey,
    this.onBack,
    this.formKey,
  });

  final Widget picture;
  final Key? pictureKey;
  final Key? changeKey;
  final VoidCallback? onChangePicture;
  final TextEditingController name;
  final FormFieldValidator<String>? nameValidator;
  final TextEditingController college;
  final VoidCallback? onCollege;
  final VoidCallback? onClearCollege;
  final Key? clearCollegeKey;
  final TextEditingController whatsapp;
  final FocusNode? whatsappFocus;

  /// Set: the number is shown masked ("+91 98••• ••210"); a tap opens it.
  final String? whatsappMasked;
  final VoidCallback? onEditWhatsapp;
  final FormFieldValidator<String>? whatsappValidator;
  final String? email;
  final String? emailHelper;
  final String? interestsLine;
  final VoidCallback? onInterests;
  final String? year;
  final VoidCallback? onYear;
  final Key? yearKey;
  final VoidCallback? onSave;
  final bool saving;
  final Key? saveKey;
  final VoidCallback? onBack;
  final GlobalKey<FormState>? formKey;

  static const nameKey = ValueKey('edit-profile-name');
  static const collegeKey = ValueKey('edit-profile-college');
  static const whatsappKey = ValueKey('edit-profile-whatsapp');
  static const whatsappMaskedKey = ValueKey('edit-profile-whatsapp-masked');
  static const emailKey = ValueKey('edit-profile-email');
  static const interestsKey = ValueKey('edit-profile-interests');

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final head = Row(children: [
      Semantics(
        button: true,
        label: 'Change your photo or avatar',
        excludeSemantics: true,
        child: GestureDetector(
          key: pictureKey,
          onTap: onChangePicture,
          child: Container(
            width: 64,
            height: 64,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
            child: picture,
          ),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('Profile picture', style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
          const SizedBox(height: MoaSpace.s2),
          Text('Pick an avatar or upload a photo',
              style: MoaType.postByline.copyWith(color: c.muted, height: 20 / 13)),
        ]),
      ),
      const SizedBox(width: 14),
      MoaButton(
          key: changeKey,
          label: 'CHANGE',
          size: MoaButtonSize.sm,
          variant: MoaButtonVariant.ghost,
          onPressed: onChangePicture),
    ]);

    final collegeEmpty = college.text.isEmpty;
    final fields = <Widget>[
      head,
      MoaTextField(
        fieldKey: nameKey,
        label: 'Name',
        controller: name,
        hint: 'Your name',
        validator: nameValidator,
      ),
      MoaTextField(
        fieldKey: collegeKey,
        label: 'College (if you are a student)',
        controller: college,
        hint: 'Pick your college',
        readOnly: true,
        onTap: onCollege,
        helper: 'Clubs at your college show up first',
        // Optional, so it can be taken off again (not in Figma: approved).
        suffix: collegeEmpty || onClearCollege == null
            ? null
            : Semantics(
                button: true,
                label: 'Remove college',
                excludeSemantics: true,
                child: GestureDetector(
                  key: clearCollegeKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onClearCollege,
                  child: SizedBox(width: 44, child: Center(child: MoaIcon(MoaIcons.x, size: 20, color: c.muted))),
                ),
              ),
      ),
      if (whatsappMasked != null)
        MoaTextField(
          fieldKey: whatsappMaskedKey,
          label: 'WhatsApp number',
          initialValue: whatsappMasked,
          readOnly: true,
          onTap: onEditWhatsapp,
          helper: 'Only shared with clubs you register with',
        )
      else
        MoaTextField(
          fieldKey: whatsappKey,
          label: 'WhatsApp number',
          controller: whatsapp,
          focusNode: whatsappFocus,
          hint: '10-digit number',
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          validator: whatsappValidator,
          helper: 'Only shared with clubs you register with',
        ),
      if (email != null)
        MoaTextField(
          fieldKey: emailKey,
          label: 'Email',
          initialValue: email,
          readOnly: true,
          helper: emailHelper,
        ),
      ProfileMenuRow(
        key: interestsKey,
        icon: MoaIcons.sparkles,
        title: 'Edit interests',
        detail: interestsLine,
        divider: false,
        onTap: onInterests,
      ),
      if (onYear != null)
        KeyedSubtree(
          key: ValueKey('year-$year'),
          child: MoaTextField(
          fieldKey: yearKey,
          label: 'Year of study',
          initialValue: year ?? '',
          hint: 'Pick your year',
          readOnly: true,
          onTap: onYear,
          suffix: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: MoaIcon(MoaIcons.chevronDown, size: 20, color: c.muted),
          ),
        ),
        ),
    ];

    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(title: 'Edit profile', onBack: onBack, balanced: false),
        Expanded(
          child: Form(
            key: formKey,
            child: Stack(children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 119),
                children: [
                  for (final (i, w) in fields.indexed) ...[if (i > 0) const SizedBox(height: 18), w],
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: MoaStickyActions(
                  primaryKey: saveKey,
                  primaryLabel: saving ? 'SAVING…' : 'SAVE CHANGES',
                  onPrimary: saving ? null : onSave,
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// "+91 98••• ••210" for a 10-digit Indian number; null otherwise.
String? maskedWhatsapp(String? number) {
  final n = number?.trim() ?? '';
  if (!RegExp(r'^\d{10}$').hasMatch(n)) return null;
  return '+91 ${n.substring(0, 2)}••• ••${n.substring(7)}';
}

/// "Coding, Startups, UI/UX +2".
String? interestsLine(List<String> names) {
  if (names.isEmpty) return 'Pick what you’re into';
  final shown = names.take(3).join(', ');
  return names.length > 3 ? '$shown +${names.length - 3}' : shown;
}

/// How they sign in, under the read-only Email.
String emailHelperFor(String? provider) => switch (provider) {
      'google' => 'Signed in with Google · can’t be changed here',
      'apple' => 'Signed in with Apple · can’t be changed here',
      _ => 'Your sign-in email · can’t be changed here',
    };

/// The year-of-study sheet: 1st–6th year, or none. The picked year (0 for
/// none), or null when closed.
Future<int?> showYearOfStudySheet(BuildContext context, {int? current}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (sheet) => MoaThemeScope(
      child: MoaSheetFrame(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaSheetHeader(title: 'Year of study', onClose: () => Navigator.pop(sheet)),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s24),
              children: [
                for (final y in [1, 2, 3, 4, 5, 6, 0]) ...[
                  MoaRadioCard(
                    key: ValueKey('year-option-$y'),
                    title: y == 0 ? 'Not a student / leave it out' : '${ordinal(y)} year',
                    selected: (current ?? 0) == y,
                    onTap: () => Navigator.pop(sheet, y),
                  ),
                  const SizedBox(height: MoaSpace.s8),
                ],
              ],
            ),
          ),
        ]),
      ),
    ),
  );
}
