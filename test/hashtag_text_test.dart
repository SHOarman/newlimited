import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limlit_new/shared/widgets/hashtag_text.dart';

List<TextSpan> _collectLeafTextSpans(InlineSpan root) {
  final leaves = <TextSpan>[];
  root.visitChildren((span) {
    if (span is TextSpan && span.text != null) {
      leaves.add(span);
    }
    return true;
  });
  return leaves;
}

void main() {
  group('kHashtagRegex & extractInlineHashtags', () {
    test('extracts English and Bengali hashtags including underscores and digits', () {
      const caption =
          'Loving #Sylhet #travel_2026 আর দারুণ #সিলেট এবং #পাহাড়_ভ্রমণ #বাংলাদেশ_২০২৬!';
      expect(
        extractInlineHashtags(caption),
        equals(['Sylhet', 'travel_2026', 'সিলেট', 'পাহাড়_ভ্রমণ', 'বাংলাদেশ_২০২৬']),
      );
    });

    test('does not match URL fragment anchors', () {
      const caption =
          'Read https://example.com/page#anchor and https://example.com/#top now.';
      expect(extractInlineHashtags(caption), isEmpty);
    });

    test('matches hashtags next to punctuation and deduplicates case-insensitively', () {
      const caption = '(#Sylhet), "#সিলেট" and #sylhet again';
      expect(extractInlineHashtags(caption), equals(['Sylhet', 'সিলেট']));
    });

    test('filterExtraHashtags removes tags already inline in caption', () {
      const caption = 'Trip to #Sylhet and #সিলেট';
      final tags = ['sylhet', '#সিলেট', 'travel_2026', 'Travel_2026'];
      final extra = filterExtraHashtags<String>(caption, tags, (t) => t);
      expect(extra, equals(['travel_2026']));
    });
  });

  group('HashtagText widget', () {
    testWidgets('styles English & Bengali hashtags and ignores URL anchors', (tester) async {
      final tapped = <String>[];
      const text =
          'Hello #Sylhet আর #পাহাড়_ভ্রমণ visit https://example.com/a#anchor';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HashtagText(
              text,
              style: const TextStyle(color: Colors.black, fontSize: 15),
              onHashtagTap: tapped.add,
            ),
          ),
        ),
      );

      final richText = tester.widget<RichText>(find.byType(RichText));
      final children = _collectLeafTextSpans(richText.text);

      // Reconstructed text must match original text exactly.
      final fullRendered = children.map((s) => s.text ?? '').join();
      expect(fullRendered, equals(text));

      final sylhetSpan = children.firstWhere((s) => s.text == '#Sylhet');
      expect(sylhetSpan.style?.color, equals(kDefaultHashtagColor));
      expect(sylhetSpan.style?.fontWeight, equals(FontWeight.w600));
      expect(sylhetSpan.recognizer, isA<TapGestureRecognizer>());

      final banglaSpan = children.firstWhere((s) => s.text == '#পাহাড়_ভ্রমণ');
      expect(banglaSpan.style?.color, equals(kDefaultHashtagColor));
      expect(banglaSpan.style?.fontWeight, equals(FontWeight.w600));
      expect(banglaSpan.recognizer, isA<TapGestureRecognizer>());

      // URL anchor must remain plain normal text with no recognizer.
      final urlSpan = children.firstWhere(
        (s) => (s.text ?? '').contains('https://example.com/a#anchor'),
      );
      expect(urlSpan.recognizer, isNull);
      expect(urlSpan.style, isNull);

      // Simulate tapping each hashtag recognizer directly.
      (sylhetSpan.recognizer! as TapGestureRecognizer).onTap!();
      (banglaSpan.recognizer! as TapGestureRecognizer).onTap!();
      expect(tapped, equals(['Sylhet', 'পাহাড়_ভ্রমণ']));
    });

    testWidgets('supports prefixText and clean update/disposal lifecycle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HashtagText(
              'Nice #সিলেট',
              prefixText: 'Ahmed ',
              prefixStyle: TextStyle(fontWeight: FontWeight.bold),
              style: TextStyle(color: Colors.black, fontSize: 14),
            ),
          ),
        ),
      );

      final richText = tester.widget<RichText>(find.byType(RichText));
      final children = _collectLeafTextSpans(richText.text);
      expect(children.first.text, equals('Ahmed '));
      expect(children.first.style?.fontWeight, equals(FontWeight.bold));
      expect(children.any((s) => s.text == '#সিলেট'), isTrue);

      // Update caption and then unmount to verify recognizer cleanup does not throw.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: HashtagText(
              'Updated #travel_2026',
              style: TextStyle(color: Colors.black, fontSize: 14),
            ),
          ),
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
      expect(tester.takeException(), isNull);
    });
  });

  group('HashtagTextEditingController', () {
    testWidgets('highlights English & Bengali hashtags live and preserves composing underline', (tester) async {
      const sample = 'ভ্রমণ #সিলেট #Sylhet https://example.com/#frag';
      final controller = HashtagTextEditingController(text: sample);
      addTearDown(controller.dispose);

      late TextSpan builtSpan;
      late TextSpan composingSpan;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              builtSpan = controller.buildTextSpan(
                context: context,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                withComposing: false,
              );

              // Simulate active Bengali IME composing on `#সিলেট` (indices 6..12)
              controller.value = TextEditingValue(
                text: sample,
                selection: const TextSelection.collapsed(offset: 12),
                composing: const TextRange(start: 6, end: 12),
              );
              composingSpan = controller.buildTextSpan(
                context: context,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                withComposing: true,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final spans = builtSpan.children!.cast<TextSpan>();
      expect(spans.map((s) => s.text ?? '').join(), equals(sample));

      final bangla = spans.firstWhere((s) => s.text == '#সিলেট');
      expect(bangla.style?.color, equals(kDefaultHashtagColor));
      expect(bangla.style?.fontWeight, equals(FontWeight.w600));

      final english = spans.firstWhere((s) => s.text == '#Sylhet');
      expect(english.style?.color, equals(kDefaultHashtagColor));
      expect(english.style?.fontWeight, equals(FontWeight.w600));

      final urlChunk = spans.firstWhere(
        (s) => (s.text ?? '').contains('https://example.com/#frag'),
      );
      expect(urlChunk.style, isNull);

      final compSpans = composingSpan.children!.cast<TextSpan>();
      expect(compSpans.map((s) => s.text ?? '').join(), equals(sample));
      final composingBangla = compSpans.firstWhere((s) => s.text == '#সিলেট');
      expect(composingBangla.style?.color, equals(kDefaultHashtagColor));
      expect(composingBangla.style?.decoration, equals(TextDecoration.underline));
    });
  });
}
