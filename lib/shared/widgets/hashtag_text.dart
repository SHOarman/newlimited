import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:limlit_new/app/router.dart';
import 'package:limlit_new/modules/social/feed/ui/widgets/feed_media_view.dart';

/// Default highlighted color for `#hashtag` tokens (matches app brand pink).
const Color kDefaultHashtagColor = Color(0xFFE91E63);

/// Lighter pink highlight for `#hashtag` tokens on dark overlays (e.g. Reels, photo viewer).
const Color kDarkBgHashtagColor = Color(0xFFFF6EB4);

/// Unicode-aware hashtag matcher supporting English, Bengali, and other scripts
/// while avoiding URL fragment anchors such as `https://example.com/page#anchor`
/// or `https://example.com/#anchor`.
final RegExp kHashtagRegex = RegExp(
  r'(^|[^\p{L}\p{M}\p{N}_/])(#[\p{L}\p{M}\p{N}_]+)',
  unicode: true,
);

/// Strips leading `#` characters and whitespace from a hashtag string.
String normalizeHashtag(String rawTag) {
  return rawTag.trim().replaceFirst(RegExp(r'^#+'), '');
}

/// Extracts unique hashtag names (without the leading `#`) in order of appearance
/// using [kHashtagRegex].
List<String> extractInlineHashtags(
  String text, {
  bool lowercase = false,
}) {
  if (text.isEmpty) return const [];
  final seen = <String>{};
  final result = <String>[];
  for (final match in kHashtagRegex.allMatches(text)) {
    final fullTag = match.group(2);
    if (fullTag == null || fullTag.length <= 1) continue;
    final clean = fullTag.substring(1);
    final key = clean.toLowerCase();
    if (seen.add(key)) {
      result.add(lowercase ? key : clean);
    }
  }
  return result;
}

/// Returns only the hashtags from [hashtags] that are NOT already present
/// inline inside [caption] (case-insensitive), avoiding duplicate display when
/// backend auto-extracts inline `#hashtags` into `post.hashtags`.
List<T> filterExtraHashtags<T>(
  String caption,
  Iterable<T> hashtags,
  String Function(T item) nameOf,
) {
  final inlineLower = extractInlineHashtags(caption, lowercase: true).toSet();
  final seen = <String>{...inlineLower};
  final extra = <T>[];
  for (final item in hashtags) {
    final clean = normalizeHashtag(nameOf(item));
    if (clean.isEmpty) continue;
    final key = clean.toLowerCase();
    if (seen.add(key)) {
      extra.add(item);
    }
  }
  return extra;
}

/// Navigates to the Unified Search screen filtered to Posts for `#<tag>`,
/// calling `GET /api/search?q=#<tag>&type=posts&page=1&limit=15`.
void openHashtagSearch(BuildContext context, String rawTag) {
  final clean = normalizeHashtag(rawTag);
  if (clean.isEmpty) return;
  FeedMediaView.pauseAll();
  context.push(AppRoutes.searchPath(query: '#$clean', type: 'posts'));
}

class _CaptionSegment {
  final String text;
  final bool isHashtag;
  final String? tagName;

  const _CaptionSegment({
    required this.text,
    required this.isHashtag,
    this.tagName,
  });
}

List<_CaptionSegment> _parseHashtagSegments(String text) {
  if (text.isEmpty) return const [];
  final segments = <_CaptionSegment>[];
  int currentIndex = 0;

  for (final match in kHashtagRegex.allMatches(text)) {
    final prefix = match.group(1) ?? '';
    final tagToken = match.group(2) ?? '';
    final tagStart = match.start + prefix.length;

    if (tagStart > currentIndex) {
      segments.add(
        _CaptionSegment(
          text: text.substring(currentIndex, tagStart),
          isHashtag: false,
        ),
      );
    }

    if (tagToken.isNotEmpty) {
      segments.add(
        _CaptionSegment(
          text: tagToken,
          isHashtag: true,
          tagName: normalizeHashtag(tagToken),
        ),
      );
    }

    currentIndex = match.end;
  }

  if (currentIndex < text.length) {
    segments.add(
      _CaptionSegment(
        text: text.substring(currentIndex),
        isHashtag: false,
      ),
    );
  }

  return segments;
}

/// Facebook-style reusable text widget that renders normal caption text in its
/// regular style while highlighting and making `#hashtag` tokens (both English
/// and Bengali Unicode) clickable.
///
/// Manages all [TapGestureRecognizer] instances in [State] and disposes them
/// cleanly on updates and [dispose] to avoid memory leaks.
class HashtagText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextStyle? hashtagStyle;
  final Color hashtagColor;
  final String? prefixText;
  final TextStyle? prefixStyle;
  final int? maxLines;
  final TextOverflow overflow;
  final TextAlign textAlign;
  final bool enableTap;
  final ValueChanged<String>? onHashtagTap;

  const HashtagText(
    this.text, {
    super.key,
    this.style,
    this.hashtagStyle,
    this.hashtagColor = kDefaultHashtagColor,
    this.prefixText,
    this.prefixStyle,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.textAlign = TextAlign.start,
    this.enableTap = true,
    this.onHashtagTap,
  });

  @override
  State<HashtagText> createState() => _HashtagTextState();
}

class _HashtagTextState extends State<HashtagText> {
  List<_CaptionSegment> _segments = const [];
  final List<TapGestureRecognizer> _recognizers = [];
  final Map<int, TapGestureRecognizer> _recognizerBySegmentIndex = {};

  @override
  void initState() {
    super.initState();
    _rebuildSegmentsAndRecognizers();
  }

  @override
  void didUpdateWidget(covariant HashtagText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.enableTap != widget.enableTap ||
        oldWidget.onHashtagTap != widget.onHashtagTap) {
      _rebuildSegmentsAndRecognizers();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    _recognizerBySegmentIndex.clear();
  }

  void _rebuildSegmentsAndRecognizers() {
    _disposeRecognizers();
    _segments = _parseHashtagSegments(widget.text);

    if (!widget.enableTap) return;

    for (int i = 0; i < _segments.length; i++) {
      final seg = _segments[i];
      if (!seg.isHashtag || seg.tagName == null || seg.tagName!.isEmpty) {
        continue;
      }
      final tagName = seg.tagName!;
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (widget.onHashtagTap != null) {
            widget.onHashtagTap!(tagName);
          } else if (mounted) {
            openHashtagSearch(context, tagName);
          }
        };
      _recognizers.add(recognizer);
      _recognizerBySegmentIndex[i] = recognizer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style.merge(widget.style);
    final resolvedHashtagStyle = widget.hashtagStyle ??
        baseStyle.copyWith(
          color: widget.hashtagColor,
          fontWeight: FontWeight.w600,
        );

    final children = <InlineSpan>[];
    if (widget.prefixText != null && widget.prefixText!.isNotEmpty) {
      children.add(
        TextSpan(
          text: widget.prefixText,
          style: widget.prefixStyle,
        ),
      );
    }

    for (int i = 0; i < _segments.length; i++) {
      final seg = _segments[i];
      if (seg.isHashtag) {
        children.add(
          TextSpan(
            text: seg.text,
            style: resolvedHashtagStyle,
            recognizer: _recognizerBySegmentIndex[i],
          ),
        );
      } else {
        children.add(TextSpan(text: seg.text));
      }
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: children,
      ),
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      textAlign: widget.textAlign,
    );
  }
}

/// Custom [TextEditingController] that highlights `#hashtag` tokens (both
/// English and Bengali Unicode) live while typing or editing a post caption,
/// while preserving IME composing underline feedback.
class HashtagTextEditingController extends TextEditingController {
  final Color hashtagColor;
  final FontWeight hashtagFontWeight;
  final TextStyle? hashtagStyle;

  HashtagTextEditingController({
    super.text,
    this.hashtagColor = kDefaultHashtagColor,
    this.hashtagFontWeight = FontWeight.w600,
    this.hashtagStyle,
  });

  HashtagTextEditingController.fromValue(
    super.value, {
    this.hashtagColor = kDefaultHashtagColor,
    this.hashtagFontWeight = FontWeight.w600,
    this.hashtagStyle,
  }) : super.fromValue();

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final fullText = value.text;
    if (fullText.isEmpty) {
      return TextSpan(style: style, text: '');
    }

    final resolvedHashtagStyle = (style ?? const TextStyle()).merge(
      hashtagStyle ??
          TextStyle(
            color: hashtagColor,
            fontWeight: hashtagFontWeight,
          ),
    );

    final bool hasComposing =
        withComposing &&
        value.isComposingRangeValid &&
        !value.composing.isCollapsed;
    final int compStart = hasComposing ? value.composing.start : -1;
    final int compEnd = hasComposing ? value.composing.end : -1;

    final children = <InlineSpan>[];

    void addStyledChunk(int start, int end, TextStyle? chunkStyle) {
      if (start >= end) return;
      if (!hasComposing || end <= compStart || start >= compEnd) {
        children.add(
          TextSpan(
            text: fullText.substring(start, end),
            style: chunkStyle,
          ),
        );
        return;
      }

      // Split around the active IME composing range so Bengali/phonetic input
      // keeps its underline while hashtag color updates live.
      if (start < compStart) {
        children.add(
          TextSpan(
            text: fullText.substring(start, compStart),
            style: chunkStyle,
          ),
        );
      }
      final overlapStart = start > compStart ? start : compStart;
      final overlapEnd = end < compEnd ? end : compEnd;
      if (overlapStart < overlapEnd) {
        final composedStyle = (chunkStyle ?? style ?? const TextStyle())
            .merge(const TextStyle(decoration: TextDecoration.underline));
        children.add(
          TextSpan(
            text: fullText.substring(overlapStart, overlapEnd),
            style: composedStyle,
          ),
        );
      }
      if (end > compEnd) {
        children.add(
          TextSpan(
            text: fullText.substring(compEnd, end),
            style: chunkStyle,
          ),
        );
      }
    }

    int currentIndex = 0;
    for (final match in kHashtagRegex.allMatches(fullText)) {
      final prefix = match.group(1) ?? '';
      final tagStart = match.start + prefix.length;

      if (tagStart > currentIndex) {
        addStyledChunk(currentIndex, tagStart, null);
      }
      if (match.end > tagStart) {
        addStyledChunk(tagStart, match.end, resolvedHashtagStyle);
      }
      currentIndex = match.end;
    }

    if (currentIndex < fullText.length) {
      addStyledChunk(currentIndex, fullText.length, null);
    }

    return TextSpan(style: style, children: children);
  }
}
