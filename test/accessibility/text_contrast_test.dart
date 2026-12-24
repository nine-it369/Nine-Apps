import 'package:flutter_test/flutter_test.dart';
import '../support/app_harness.dart';

/// Kept apart from the other checks because it must not load the real fonts: the
/// solid test glyphs show the true text colour, while the soft edges of real letters
/// read as a lighter one.
void main() {
  useFreshApp();

  testWidgets('text contrast is at least 4.5:1', (tester) async {
    final problems = await checkGuideline(tester, textContrastGuideline);
    takeLayoutErrors(tester); // The square glyphs are wider than real text.
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
