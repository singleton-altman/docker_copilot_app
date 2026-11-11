import 'package:docker_copilot_app/utils/yaml_highlighter.dart';
import 'package:flutter/material.dart';

class YamlHighlightingController extends TextEditingController {
  YamlHighlightingController({super.text});

  static const _keyColor = Color(0xFF0A84FF);
  static const _stringColor = Color(0xFF30B0C7);
  static const _literalColor = Color(0xFFFF9F0A);
  static const _commentColor = Color(0xFF8E8E93);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (withComposing &&
        value.composing.isValid &&
        !value.composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final base = style ?? const TextStyle();
    final children = <InlineSpan>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final token in tokenizeYamlLine(lines[i])) {
        children.add(
          TextSpan(
            text: token.text,
            style: _styleFor(token.type, base),
          ),
        );
      }
      if (i != lines.length - 1) {
        children.add(TextSpan(text: '\n', style: base));
      }
    }
    return TextSpan(style: base, children: children);
  }

  TextStyle _styleFor(YamlTokenType type, TextStyle base) {
    switch (type) {
      case YamlTokenType.key:
        return base.copyWith(
          color: _keyColor,
          fontWeight: FontWeight.w600,
        );
      case YamlTokenType.string:
        return base.copyWith(color: _stringColor);
      case YamlTokenType.literal:
        return base.copyWith(color: _literalColor);
      case YamlTokenType.comment:
        return base.copyWith(
          color: _commentColor,
          fontStyle: FontStyle.italic,
        );
      case YamlTokenType.marker:
        return base.copyWith(
          color: _literalColor,
          fontWeight: FontWeight.w600,
        );
      case YamlTokenType.plain:
        return base;
    }
  }
}
