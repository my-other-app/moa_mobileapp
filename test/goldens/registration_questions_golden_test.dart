// Registration — questions (Figma E4 535:22157, dark 579:22677), 393x852,
// with Figma's copy. The grass strip is bundled art (unmasked); the status
// and gesture bars are the system's (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}
void _pick(String? _) {}

Widget questions() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 852,
        child: MoaFormPage(
          topInset: 54,
          bottomInset: 34,
          header: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const MoaStepHeader(step: 2, of: 3, label: 'Step 2 of 3 · Questions', onBack: _noop),
            const SizedBox(height: 18),
            Text('A few quick Qs', style: MoaType.displayL.copyWith(color: context.moa.ink)),
          ]),
          children: [
            Text(
              'Tinkerhub CET asks these for Oasis Hackathon 6.0. Your name, college and number come from your profile.',
              style: MoaType.lede.copyWith(color: context.moa.ink),
            ),
            MoaTextField(
              label: 'Team name',
              optional: true,
              initialValue: 'Null Pointers',
              icon: MoaIcons.user,
              helper: 'Leave blank and we’ll match you with a team',
            ),
            const MoaChoiceChips(
                label: 'T-shirt size', options: ['S', 'M', 'L', 'XL', 'XXL'], selected: 'L', onSelect: _pick),
            const MoaChoiceChips(
                label: 'Been to a hackathon before?',
                options: ['Yes', 'No, first one!'],
                selected: 'No, first one!',
                onSelect: _pick),
            const MoaChoiceChips(
                label: 'Food preference', options: ['Veg', 'Non-veg', 'Vegan'], selected: 'Veg', onSelect: _pick),
          ],
          action: const MoaButton(
              label: 'Continue to payment', variant: MoaButtonVariant.ink, expand: true, onPressed: _noop),
        ),
      ),
    );

void main() {
  goldenBoth('screen-E4-register-questions', const Size(393, 852), questions);
}
