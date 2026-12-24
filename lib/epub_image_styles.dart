import 'package:csslib/parser.dart' as css;
import 'package:csslib/visitor.dart' as ast;
import 'package:html/dom.dart';
import 'local_image_layout.dart';
import 'reader_block_spacing.dart';

/// Only image dimensions are carried into the text reader, not a second HTML
/// renderer. csslib and html handle declarations and matching selectors.
Map<Element, LocalImageLayout> epubImageStyles(
  Document document,
  String? Function(String) readStylesheet,
) {
  final properties = epubStyleProperties(document, readStylesheet);
  return {
    for (final image in document.querySelectorAll('img, image'))
      image: LocalImageLayout.fromProperties(properties[image] ?? {}),
  };
}

Map<Element, Map<String, String>> epubStyleProperties(
  Document document,
  String? Function(String) readStylesheet,
) {
  const supportedProperties = {
    'width',
    'height',
    'max-width',
    'max-height',
    'text-align',
    'writing-mode',
    '-epub-writing-mode',
    'font-weight',
    'font-style',
    'text-decoration',
    'opacity',
    'display',
    'break-before',
    'break-after',
    'page-break-before',
    'page-break-after',
    'margin',
    'margin-top',
    'margin-right',
    'margin-bottom',
    'margin-left',
    'margin-block',
    'margin-block-start',
    'margin-block-end',
    'padding',
    'padding-top',
    'padding-right',
    'padding-bottom',
    'padding-left',
    'padding-block',
    'padding-block-start',
    'padding-block-end',
  };
  final images = document.querySelectorAll('*');
  final values =
      <Element, Map<String, ({String value, bool important, int specificity})>>{
        for (final image in images)
          image: {
            for (final name in ['width', 'height'])
              if (image.attributes[name] case final value?)
                name: (value: value, important: false, specificity: -1),
          },
      };
  void apply(Element image, ast.DeclarationGroup group, int specificity) {
    for (final declaration in group.declarations.whereType<ast.Declaration>()) {
      final name = _propertyName(declaration);
      if (!supportedProperties.contains(name)) {
        continue;
      }
      final printed = _printDeclarationValue(declaration);
      if (printed.isEmpty) continue;
      final value = printed.toLowerCase();
      if ((['width', 'height', 'max-width', 'max-height'].contains(name) &&
          value != 'auto' &&
          value != 'none' &&
          LocalImageLayout.length(value) == null)) {
        continue;
      }
      final expanded = <String, String>{};
      if (name == 'margin' || name == 'padding') {
        final parts = value.split(RegExp(r'\s+'));
        if (parts.isEmpty ||
            parts.length > 4 ||
            parts.any(
              (p) =>
                  ReaderBlockSpacing.length(p) == null &&
                  !(name == 'margin' && p == 'auto'),
            )) {
          continue;
        }
        expanded.addAll({
          '$name-top': parts[0],
          '$name-right': parts.length > 1 ? parts[1] : parts[0],
          '$name-bottom': parts.length > 2 ? parts[2] : parts[0],
          '$name-left': parts.length > 3
              ? parts[3]
              : parts.length > 1
              ? parts[1]
              : parts[0],
        });
      } else if (name == 'margin-block' || name == 'padding-block') {
        final parts = value.split(RegExp(r'\s+'));
        if (parts.isEmpty ||
            parts.length > 2 ||
            parts.any((p) => ReaderBlockSpacing.length(p) == null)) {
          continue;
        }
        expanded.addAll({'$name-start': parts.first, '$name-end': parts.last});
      } else {
        expanded[name] = value;
      }
      for (final entry in expanded.entries) {
        final old = values[image]![entry.key];
        if (old != null &&
            (old.important && !declaration.important ||
                old.important == declaration.important &&
                    old.specificity > specificity)) {
          continue;
        }
        values[image]![entry.key] = (
          value: entry.value,
          important: declaration.important,
          specificity: specificity,
        );
      }
    }
  }

  for (final source in document.querySelectorAll(
    'style, link[rel~="stylesheet"]',
  )) {
    final text = source.localName == 'style'
        ? source.text
        : readStylesheet(source.attributes['href'] ?? '');
    if (text == null || text.isEmpty) continue;
    for (final rule in _styleRules(text, supportedProperties)) {
      if (!rule.declarationGroup.declarations.whereType<ast.Declaration>().any(
        (d) => supportedProperties.contains(_propertyName(d)),
      )) {
        continue;
      }
      for (final selector
          in rule.selectorGroup?.selectors ?? <ast.Selector>[]) {
        final query = selector.span?.text;
        if (query == null) continue;
        final specificity = selector.simpleSelectorSequences.fold<int>(
          0,
          (sum, s) =>
              sum +
              switch (s.simpleSelector) {
                ast.IdSelector() => 1000000,
                ast.ClassSelector() ||
                ast.AttributeSelector() ||
                ast.PseudoClassSelector() => 1000,
                ast.ElementSelector() => 1,
                _ => 0,
              },
        );
        late final List<Element> matches;
        try {
          matches = document.querySelectorAll(query);
        } catch (_) {
          // html reparses selectors and cannot evaluate all valid pseudo-classes.
          continue;
        }
        for (final image in matches.where(values.containsKey)) {
          apply(image, rule.declarationGroup, specificity);
        }
      }
    }
  }
  for (final image in images) {
    final inline = image.attributes['style'];
    if (inline == null) continue;
    for (final rule in _styleRules('img{$inline}', supportedProperties)) {
      apply(image, rule.declarationGroup, 1000000000);
    }
  }
  return {
    for (final image in images)
      image: values[image]!.map((key, value) => MapEntry(key, value.value)),
  };
}

String _propertyName(ast.Declaration declaration) {
  // csslib also represents @include and @extend as nameless declarations.
  try {
    return declaration.property.toLowerCase();
  } catch (_) {
    return '';
  }
}

String _printDeclarationValue(ast.Declaration declaration) {
  try {
    final printer = ast.CssPrinter();
    declaration.expression?.visit(printer);
    return printer.toString().trim();
  } catch (_) {
    // A partially parsed expression may also fail during printing.
    return '';
  }
}

/// A malformed optional declaration must not make the complete book unreadable.
/// Strip empty declarations before csslib can index an empty expression list
/// (e.g. `font-weight: ;`), and fall back to per-rule / per-declaration recovery
/// while preserving valid authored layout rules.
Iterable<ast.RuleSet> _styleRules(String text, Set<String> supported) =>
    _parseSheet(text, supported).whereType<ast.RuleSet>();

List<ast.TreeNode>? _tryParse(String text) {
  try {
    return css.parse(text).topLevels;
  } catch (_) {
    // csslib throws internal errors as well as syntax exceptions for bad CSS.
    return null;
  }
}

List<ast.TreeNode> _parseSheet(String source, Set<String> supported) {
  final text = _withoutEmptyDeclarations(source);
  return _tryParse(text) ?? _recoverRules(text, supported).toList();
}

// Match only an entire declaration between lexer boundaries. A comment must
// stop at its first closing delimiter, even if more comments follow.
const _trivia = r'(?:\s|/\*(?:[^*]|\*(?!/))*\*/)*';
final _emptyDeclaration = RegExp(
  '($_trivia)-?[a-z_][\\w-]*$_trivia:$_trivia(?:!${_trivia}important$_trivia)?',
  caseSensitive: false,
);

/// csslib indexes an empty expression list for e.g. "font-weight: ;".
/// Leave selectors, quoted text and function arguments byte-for-byte intact.
String _withoutEmptyDeclarations(String text) {
  StringBuffer? result;
  var start = 0, copied = 0;
  for (final boundary in _cssBoundaries(text)) {
    final end = boundary.offset;
    if (boundary.character == '}' ||
        boundary.character == ';' && boundary.depth > 0) {
      final match = _emptyDeclaration.matchAsPrefix(text, start);
      if (match != null && match.end == end) {
        result ??= StringBuffer();
        result.write(text.substring(copied, start + match[1]!.length));
        copied = boundary.character == ';' ? end + 1 : end;
      }
    }
    start = end + 1;
  }
  if (result == null) return text;
  result.write(text.substring(copied));
  return result.toString();
}

/// Retry only the damaged sheet, retaining authored cascade order.
Iterable<ast.TreeNode> _recoverRules(
  String text,
  Set<String> supported, [
  int depth = 0,
]) sync* {
  var start = 0, open = -1;
  for (final boundary in _cssBoundaries(text).where((b) => b.depth == 0)) {
    if (boundary.character == '{') {
      open = boundary.offset;
    } else if (boundary.character == ';') {
      yield* _tryParse(text.substring(start, boundary.offset + 1)) ?? const [];
      start = boundary.offset + 1;
    } else if (open >= start) {
      final end = boundary.offset;
      final rule = _tryParse(text.substring(start, end + 1));
      if (rule != null) {
        yield* rule;
      } else {
        final selector = text.substring(start, open);
        final body = text.substring(open + 1, end);
        if (depth < 4 && selector.trimLeft().startsWith('@')) {
          yield* _recoverRules(body, supported, depth + 1);
        } else {
          var declarationStart = 0;
          final ends = [
            for (final part in _cssBoundaries(body))
              if (part.character == ';' && part.depth == 0) part.offset,
            body.length,
          ];
          for (final declarationEnd in ends) {
            final declaration = body.substring(
              declarationStart,
              declarationEnd,
            );
            declarationStart = declarationEnd + 1;
            // Unsupported properties never affect the reader. Do not send their
            // malformed values back through the parser while recovering a rule.
            final property = declaration
                .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
                .split(':')
                .first
                .trim()
                .toLowerCase();
            if (supported.contains(property)) {
              yield* _tryParse('$selector{$declaration}') ?? const [];
            }
          }
        }
      }
      start = end + 1;
      open = -1;
    }
  }
}

/// Separators inside strings, comments and functions are data, not recovery
/// boundaries (for example a data URL or quoted font name).
Iterable<({int offset, String character, int depth})> _cssBoundaries(
  String text,
) sync* {
  var quote = 0, round = 0, square = 0, braces = 0;
  for (var i = 0; i < text.length; i++) {
    final code = text.codeUnitAt(i);
    if (quote != 0) {
      if (code == 92) {
        i++;
      } else if (code == quote) {
        quote = 0;
      }
      continue;
    }
    if (code == 47 && i + 1 < text.length && text.codeUnitAt(i + 1) == 42) {
      final end = text.indexOf('*/', i + 2);
      if (end < 0) return;
      i = end + 1;
      continue;
    }
    if (code == 34 || code == 39) {
      quote = code;
      continue;
    }
    if (code == 92) {
      i++;
      continue;
    }
    if (code == 40) round++;
    if (code == 41 && round > 0) round--;
    if (code == 91) square++;
    if (code == 93 && square > 0) square--;
    if (round != 0 || square != 0) continue;
    if (code == 123) {
      yield (offset: i, character: '{', depth: braces);
      braces++;
    } else if (code == 125 && braces > 0) {
      braces--;
      yield (offset: i, character: '}', depth: braces);
    } else if (code == 59) {
      yield (offset: i, character: ';', depth: braces);
    }
  }
}
