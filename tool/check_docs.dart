// ignore_for_file: avoid_print

import 'dart:io';

/// Purpose: Represent the structural skeleton of a Markdown page for mirror checks.
/// Inputs: Heading levels, table row count, fenced code blocks, link targets, and anchors.
/// Returns: Immutable [_DocShape] value object.
/// Side effects: None.
/// Notes: Wording outside fenced code blocks is intentionally ignored across languages.
class _DocShape {
  /// Purpose: Construct a [_DocShape] snapshot for a parsed Markdown file.
  /// Inputs: Structural fields extracted by [_readShape].
  /// Returns: Initialized [_DocShape].
  /// Side effects: None.
  /// Notes: None.
  const _DocShape({
    required this.headings,
    required this.tableRows,
    required this.codeBlocks,
    required this.links,
    required this.anchors,
  });

  final List<int> headings;
  final int tableRows;
  final List<String> codeBlocks;
  final List<String> links;
  final Set<String> anchors;
}

final RegExp _headingPattern = RegExp(r'^(#{1,6})\s+(.*)$');
final RegExp _inlineCodePattern = RegExp(r'`[^`]*`');
final RegExp _linkPattern = RegExp(r'\]\(([^)\s]+)\)');
final RegExp _schemePattern = RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*:');
final RegExp _htmlAnchorPattern =
    RegExp(r'''<a\s+(?:id|name)=["']([^"']+)["']''', caseSensitive: false);
final RegExp _htmlTagPattern = RegExp(r'<[^>]+>');
final RegExp _mdLinkUnwrapPattern = RegExp(r'\[([^\]]+)\]\([^)]*\)');
final RegExp _slugStripPattern =
    RegExp(r'[^\p{L}\p{M}\p{N} \-_]', unicode: true);
final RegExp _forbiddenHostPattern =
    RegExp(r'tail694d4\.ts\.net|:59922\b', caseSensitive: false);
final RegExp _planCitationPattern = RegExp(r'\bPLAN\.md\b');

/// Purpose: Validate doc/en-us and doc/zh-cn structural parity, hygiene rules, and Markdown links/anchors.
/// Inputs: Command-line arguments (unused; run from repository root via `dart run tool/check_docs.dart`).
/// Returns: Process exit code 0 when clean, 1 on validation errors, 2 on I/O errors.
/// Side effects: Reads Markdown files from disk and writes findings to stdout/stderr.
/// Notes: Enforces 1:1 file sets, heading levels, table rows, identical fenced code blocks, single functions/INDEX.md per language, and valid local links and heading anchors.
void main() {
  final problems = <String>[];
  try {
    final docDir = Directory('doc');
    final sourceDir = Directory('doc/en-us');
    if (!sourceDir.existsSync()) {
      stderr.writeln('check_docs: doc/en-us not found (run from repo root)');
      exit(2);
    }

    final shapeCache = <String, _DocShape>{};
    final wantFiles = _listMarkdownFiles(sourceDir);
    _checkFunctionsTree('doc/en-us', wantFiles, problems);

    final langDirs = docDir
        .listSync()
        .whereType<Directory>()
        .where((d) => _slash(d.path) != 'doc/en-us')
        .toList()
      ..sort((a, b) => _slash(a.path).compareTo(_slash(b.path)));

    for (final dir in langDirs) {
      final langPath = _slash(dir.path);
      final gotFiles = _listMarkdownFiles(dir);
      _checkFunctionsTree(langPath, gotFiles, problems);

      for (final f in gotFiles) {
        if (!wantFiles.contains(f)) {
          problems.add('$langPath/$f: no doc/en-us counterpart');
        }
      }
      for (final f in wantFiles) {
        if (!gotFiles.contains(f)) {
          problems.add('$langPath: missing $f');
          continue;
        }
        final enPath = 'doc/en-us/$f';
        final trPath = '$langPath/$f';
        final a = shapeCache.putIfAbsent(enPath, () => _readShape(File(enPath)));
        final b = shapeCache.putIfAbsent(trPath, () => _readShape(File(trPath)));
        if (!_listEquals(a.headings, b.headings)) {
          problems.add(
            '$trPath: heading levels ${b.headings} differ from doc/en-us ${a.headings}',
          );
        }
        if (a.tableRows != b.tableRows) {
          problems.add(
            '$trPath: ${b.tableRows} table rows, doc/en-us has ${a.tableRows}',
          );
        }
        if (!_listEquals(a.codeBlocks, b.codeBlocks)) {
          problems.add('$trPath: fenced code blocks differ from doc/en-us');
        }
      }
    }

    final topFiles = Directory.current
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.md'))
        .toList()
      ..sort((a, b) => _slash(a.path).compareTo(_slash(b.path)));

    final allFiles = <File>[
      ...topFiles,
      for (final rel in _listMarkdownFiles(docDir)) File('doc/$rel'),
    ];

    for (final file in allFiles) {
      final relPath = _relSlash(file.path);
      final raw = file.readAsStringSync();
      if (_forbiddenHostPattern.hasMatch(raw)) {
        problems.add('$relPath: contains unmasked private remote host/port');
      }
      if (relPath != 'AGENTS.md' && _planCitationPattern.hasMatch(raw)) {
        problems.add('$relPath: cites PLAN.md outside AGENTS.md');
      }

      final shape =
          shapeCache.putIfAbsent(relPath, () => _readShape(file, rawText: raw));
      for (final rawLink in shape.links) {
        final parts = rawLink.split('#');
        final targetPart = parts[0];
        final anchorPart = parts.length > 1
            ? _tryDecodePercent(parts.sublist(1).join('#'))
            : '';
        if (_schemePattern.hasMatch(targetPart)) {
          continue;
        }

        File? targetMdFile;
        if (targetPart.isEmpty) {
          targetMdFile = file;
        } else {
          final resolvedUri = file.absolute.parent.uri.resolve(targetPart);
          final resolvedPath = resolvedUri.toFilePath();
          final type = FileSystemEntity.typeSync(resolvedPath);
          if (type == FileSystemEntityType.notFound) {
            problems.add('$relPath: broken link ($rawLink)');
            continue;
          }
          if (type == FileSystemEntityType.file &&
              resolvedPath.toLowerCase().endsWith('.md')) {
            targetMdFile = File(resolvedPath);
          }
        }

        if (anchorPart.isNotEmpty && targetMdFile != null) {
          final targetKey = _relSlash(targetMdFile.path);
          final targetShape = shapeCache.putIfAbsent(
            targetKey,
            () => _readShape(targetMdFile!),
          );
          if (!targetShape.anchors.contains(anchorPart.toLowerCase())) {
            problems.add(
              '$relPath: broken heading anchor #$anchorPart in ($rawLink)',
            );
          }
        }
      }
    }

    if (problems.isNotEmpty) {
      for (final p in problems) {
        stderr.writeln(p);
      }
      exit(1);
    }
    print('docs mirror & links: ok (${wantFiles.length} pages per language)');
  } on IOException catch (e) {
    stderr.writeln('check_docs: $e');
    exit(2);
  }
}

/// Purpose: Enforce that each language's functions/ tree contains only INDEX.md with unique module rows.
/// Inputs: Language root path, discovered relative file set, and mutable problem accumulator.
/// Returns: None.
/// Side effects: Reads `<langPath>/functions/INDEX.md` if present and appends errors to [problems].
/// Notes: Prevents reintroduction of per-file function pages or multi-row/duplicate module rows.
void _checkFunctionsTree(
  String langPath,
  Set<String> files,
  List<String> problems,
) {
  final fnFiles = files.where((f) => f.startsWith('functions/')).toList();
  for (final f in fnFiles) {
    if (f != 'functions/INDEX.md') {
      problems.add(
        '$langPath/$f: only functions/INDEX.md is allowed under functions/',
      );
    }
  }
  final indexFile = File('$langPath/functions/INDEX.md');
  if (!indexFile.existsSync()) {
    problems.add('$langPath/functions/INDEX.md: missing');
    return;
  }
  final seenModules = <String>{};
  var inCode = false;
  var rowIndex = 0;
  for (final rawLine in indexFile.readAsStringSync().split('\n')) {
    final line = rawLine.trimRight();
    if (line.startsWith('```')) {
      inCode = !inCode;
      continue;
    }
    if (inCode || !line.startsWith('|')) {
      continue;
    }
    rowIndex++;
    if (rowIndex <= 2) {
      continue; // Header and separator rows.
    }
    final cells = line.split('|');
    if (cells.length < 3) {
      continue;
    }
    final moduleCell = cells[1].trim();
    if (moduleCell.contains(',')) {
      problems.add(
        '$langPath/functions/INDEX.md: multi-module row "$moduleCell" violates one-package-per-row rule',
      );
    }
    if (!seenModules.add(moduleCell)) {
      problems.add(
        '$langPath/functions/INDEX.md: duplicate module row "$moduleCell"',
      );
    }
  }
}

/// Purpose: Parse a Markdown file into its structural skeleton, outgoing links, and heading anchors.
/// Inputs: Target [file] and optional preloaded [rawText].
/// Returns: Parsed [_DocShape].
/// Side effects: Reads [file] from disk when [rawText] is omitted.
/// Notes: Normalizes CRLF line endings so checks behave identically on Windows, macOS, and Linux.
_DocShape _readShape(File file, {String? rawText}) {
  final text = (rawText ?? file.readAsStringSync()).replaceAll('\r\n', '\n');
  final headings = <int>[];
  final codeBlocks = <String>[];
  final links = <String>[];
  final anchors = <String>{};
  final slugCounts = <String, int>{};
  var tableRows = 0;
  List<String>? currentBlock;

  for (final line in text.split('\n')) {
    if (line.startsWith('```')) {
      if (currentBlock == null) {
        currentBlock = <String>[line];
      } else {
        currentBlock.add(line);
        codeBlocks.add(currentBlock.join('\n'));
        currentBlock = null;
      }
      continue;
    }
    if (currentBlock != null) {
      currentBlock.add(line);
      continue;
    }

    for (final match in _htmlAnchorPattern.allMatches(line)) {
      final id = match.group(1);
      if (id != null && id.isNotEmpty) {
        anchors.add(id.toLowerCase());
      }
    }

    final headingMatch = _headingPattern.firstMatch(line);
    if (headingMatch != null) {
      headings.add(headingMatch.group(1)!.length);
      final baseSlug = _slugifyHeading(headingMatch.group(2)!);
      if (baseSlug.isNotEmpty) {
        final count = slugCounts[baseSlug] ?? 0;
        slugCounts[baseSlug] = count + 1;
        anchors.add(count == 0 ? baseSlug : '$baseSlug-$count');
      }
    } else if (line.startsWith('|')) {
      tableRows++;
    }

    final strippedLine = line.replaceAll(_inlineCodePattern, '');
    for (final linkMatch in _linkPattern.allMatches(strippedLine)) {
      final target = linkMatch.group(1);
      if (target != null && target.isNotEmpty) {
        links.add(target);
      }
    }
  }

  return _DocShape(
    headings: headings,
    tableRows: tableRows,
    codeBlocks: codeBlocks,
    links: links,
    anchors: anchors,
  );
}

/// Purpose: Compute a GitHub-Flavored Markdown heading anchor slug.
/// Inputs: Raw heading text after the leading `#` markers.
/// Returns: Lowercase GFM anchor slug supporting ASCII and CJK characters.
/// Side effects: None.
/// Notes: Strips inline HTML tags, unwraps Markdown links, removes formatting punctuation, and converts spaces to hyphens.
String _slugifyHeading(String headingText) {
  var s = headingText.replaceAll(_htmlTagPattern, '');
  s = s.replaceAllMapped(_mdLinkUnwrapPattern, (m) => m.group(1)!);
  s = s.replaceAll('`', '').replaceAll('*', '').replaceAll('~', '').trim();
  s = s.toLowerCase();
  s = s.replaceAll(_slugStripPattern, '');
  return s.replaceAll(' ', '-');
}

/// Purpose: List all `.md` files recursively under [dir] as sorted forward-slash paths relative to [dir].
/// Inputs: Root [dir] to walk.
/// Returns: Sorted set of relative `.md` paths.
/// Side effects: Traverses [dir] on disk.
/// Notes: None.
Set<String> _listMarkdownFiles(Directory dir) {
  final rootPrefix = '${_slash(dir.path)}/';
  final paths = dir
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => _slash(f.path))
      .where((p) => p.endsWith('.md'))
      .map((p) => p.startsWith(rootPrefix) ? p.substring(rootPrefix.length) : p)
      .toList()
    ..sort();
  return paths.toSet();
}

/// Purpose: Compare two lists for element-by-element equality.
/// Inputs: Lists [a] and [b].
/// Returns: True when lengths and elements at every index match.
/// Side effects: None.
/// Notes: None.
bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Purpose: Decode percent-encoded anchor fragments while keeping literal `%` characters intact.
/// Inputs: Raw anchor string [value].
/// Returns: Decoded string, or [value] unchanged if it contains unescaped `%`.
/// Side effects: None.
/// Notes: None.
String _tryDecodePercent(String value) {
  try {
    return Uri.decodeFull(value);
  } on ArgumentError {
    return value;
  }
}

/// Purpose: Normalize OS path separators to forward slashes.
/// Inputs: Raw path string [path].
/// Returns: Forward-slash path string.
/// Side effects: None.
/// Notes: None.
String _slash(String path) => path.replaceAll('\\', '/');

/// Purpose: Convert a path into a forward-slash path relative to the current working directory.
/// Inputs: Absolute or relative [path].
/// Returns: Normalized repository-relative path.
/// Side effects: Reads [Directory.current].
/// Notes: None.
String _relSlash(String path) {
  final full = _slash(File(path).absolute.path);
  final cwd = '${_slash(Directory.current.absolute.path)}/';
  if (full.startsWith(cwd)) {
    return full.substring(cwd.length);
  }
  final rel = _slash(path);
  return rel.startsWith('./') ? rel.substring(2) : rel;
}
