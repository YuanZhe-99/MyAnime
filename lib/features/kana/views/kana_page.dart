import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/adaptive_layout.dart';

enum _KanaScript { hiragana, katakana }

/// Narrowest a kana table may be before the page stops putting two side by
/// side, in logical pixels.
///
/// A five-column table spends 44 on its row label, so 330 leaves about 57 per
/// cell — level with what the same table gets on a phone in one column. Below
/// this the unfolded screen would be showing more, smaller kana than a phone
/// does, which is the opposite of the point.
const _kanaTableMinWidth = 330.0;

/// Narrowest a rule card may be before the rules stop flowing two across.
const _kanaRuleMinWidth = 320.0;

class KanaPage extends StatefulWidget {
  /// Purpose: Create a kana page instance.
  /// Inputs: None.
  /// Returns: A new `KanaPage` instance.
  /// Side effects: None.
  /// Notes: None.
  const KanaPage({super.key});

  /// Purpose: Create the mutable state object for this widget.
  /// Inputs: None.
  /// Returns: A new state object.
  /// Side effects: None.
  /// Notes: Flutter lifecycle override.
  @override
  State<KanaPage> createState() => _KanaPageState();
}

class _KanaPageState extends State<KanaPage> {
  final _searchController = TextEditingController();
  _KanaScript _script = _KanaScript.hiragana;
  String _query = '';

  /// Purpose: Release listeners, controllers, and other owned resources.
  /// Inputs: None.
  /// Returns: None.
  /// Side effects: Disposes controllers, listeners, and other owned resources.
  /// Notes: Flutter lifecycle override.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Purpose: Build the current widget subtree for the active UI state.
  /// Inputs: `context`.
  /// Returns: The widget tree for the current state.
  /// Side effects: Creates UI widgets from the current state.
  /// Notes: Keep this method cheap because Flutter may call it often. The
  /// two-column arrangement is gated twice: by the app-wide [canSplitLayout],
  /// and by whether two tables of [_kanaTableMinWidth] actually fit. The second
  /// gate is what keeps the narrower unfolded foldables on one column without
  /// needing a breakpoint of their own.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final matches = query.isEmpty ? <_KanaEntry>[] : _matchingEntries(query);

    final screen = MediaQuery.sizeOf(context);
    final available = shellContentWidth(screen.width, context: context) - 32;
    final contentWidth = available > 1080 ? 1080.0 : available;
    final twoColumn =
        canSplitLayout(screen.width, screen.height) &&
        columnCapacity(
              contentWidth,
              minItemWidth: _kanaTableMinWidth,
              maxColumns: 2,
            ) >=
            2;

    final scriptPicker = SegmentedButton<_KanaScript>(
      segments: [
        ButtonSegment(
          value: _KanaScript.hiragana,
          icon: const Icon(Icons.text_fields, size: 18),
          label: Text(l10n.kanaScriptHiragana),
        ),
        ButtonSegment(
          value: _KanaScript.katakana,
          icon: const Icon(Icons.title, size: 18),
          label: Text(l10n.kanaScriptKatakana),
        ),
      ],
      selected: {_script},
      onSelectionChanged: (selection) {
        setState(() => _script = selection.first);
      },
    );

    final searchField = TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: l10n.kanaSearchHint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
      ),
      onChanged: (value) => setState(() => _query = value),
    );

    final basicTable = _buildKanaTable(theme, l10n.kanaBasicSection, const [
      'a',
      'i',
      'u',
      'e',
      'o',
    ], _basicRows);
    final voicedTable = _buildKanaTable(theme, l10n.kanaVoicedSection, const [
      'a',
      'i',
      'u',
      'e',
      'o',
    ], _voicedRows);
    final yoonTable = _buildKanaTable(theme, l10n.kanaYoonSection, const [
      'ya',
      'yu',
      'yo',
    ], _yoonRows);
    final rules = _buildRules(theme, l10n);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.kanaTitle)),
      body: ListView(
        padding: navBarAwarePadding(
          context,
          EdgeInsets.fromLTRB(
            16,
            8,
            16,
            shellListBottomInset(screen.width, context: context),
          ),
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Side by side when there is room: the picker sizes to its
                  // content and the field takes the rest, which buys back a
                  // row of vertical space on the axis a foldable is short on.
                  if (twoColumn)
                    Row(
                      children: [
                        scriptPicker,
                        const SizedBox(width: listTileGap),
                        Expanded(child: searchField),
                      ],
                    )
                  else ...[
                    scriptPicker,
                    const SizedBox(height: 12),
                    searchField,
                  ],
                  const SizedBox(height: 20),
                  if (query.isNotEmpty) ...[
                    _buildSearchResults(theme, l10n, matches),
                    const SizedBox(height: 24),
                    rules,
                  ] else if (twoColumn)
                    // The tall basic and yoon tables balance against the short
                    // voiced table plus the rules, so neither column runs far
                    // past the other.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              basicTable,
                              const SizedBox(height: 20),
                              yoonTable,
                            ],
                          ),
                        ),
                        const SizedBox(width: listTileGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              voicedTable,
                              const SizedBox(height: 20),
                              rules,
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    basicTable,
                    const SizedBox(height: 20),
                    voicedTable,
                    const SizedBox(height: 20),
                    yoonTable,
                    const SizedBox(height: 24),
                    rules,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Purpose: Provide the internal matching entries helper for this file.
  /// Inputs: `query`.
  /// Returns: `List<_KanaEntry>`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  List<_KanaEntry> _matchingEntries(String query) {
    final seen = <String>{};
    final entries = <_KanaEntry>[];
    for (final row in [..._basicRows, ..._voicedRows, ..._yoonRows]) {
      for (final entry in row.entries) {
        if (entry == null || !entry.matches(query)) continue;
        final key = '${entry.hiragana}:${entry.romaji}';
        if (seen.add(key)) entries.add(entry);
      }
    }
    return entries;
  }

  /// Purpose: Provide the internal build kana table helper for this file.
  /// Inputs: `theme`, `title`, `columns`, `rows`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildKanaTable(
    ThemeData theme,
    String title,
    List<String> columns,
    List<_KanaRow> rows,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(theme, Icons.grid_on_outlined, title),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              _buildHeaderRow(theme, columns),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              for (var i = 0; i < rows.length; i++) ...[
                _buildKanaRow(theme, rows[i]),
                if (i != rows.length - 1)
                  Divider(
                    height: 1,
                    indent: 44,
                    color: theme.colorScheme.outlineVariant,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Purpose: Provide the internal build header row helper for this file.
  /// Inputs: `theme`, `columns`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildHeaderRow(ThemeData theme, List<String> columns) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          const SizedBox(width: 44),
          for (final column in columns)
            Expanded(
              child: Center(
                child: Text(
                  column,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Purpose: Provide the internal build kana row helper for this file.
  /// Inputs: `theme`, `row`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildKanaRow(ThemeData theme, _KanaRow row) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 44,
          child: Center(
            child: Text(
              row.label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        for (final entry in row.entries) _buildKanaCell(theme, entry),
      ],
    );
  }

  /// Purpose: Provide the internal build kana cell helper for this file.
  /// Inputs: `theme`, `entry`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildKanaCell(ThemeData theme, _KanaEntry? entry) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: entry == null
            ? const SizedBox(height: 58)
            : Tooltip(
                message: '${entry.kana(_script)} / ${entry.romaji}',
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.52,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        entry.kana(_script),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.romaji,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  /// Purpose: Provide the internal build search results helper for this file.
  /// Inputs: `theme`, `l10n`, `matches`.
  /// Returns: `Widget`.
  /// Side effects: May perform network or file-system operations.
  /// Notes: Internal helper used within this file only.
  Widget _buildSearchResults(
    ThemeData theme,
    AppLocalizations l10n,
    List<_KanaEntry> matches,
  ) {
    if (matches.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            l10n.kanaNoMatches,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          theme,
          Icons.manage_search_outlined,
          l10n.kanaSearchResults(matches.length),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: matches
              .map(
                (entry) =>
                    SizedBox(width: 92, child: _buildResultTile(theme, entry)),
              )
              .toList(),
        ),
      ],
    );
  }

  /// Purpose: Provide the internal build result tile helper for this file.
  /// Inputs: `theme`, `entry`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildResultTile(ThemeData theme, _KanaEntry entry) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            entry.kana(_script),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            entry.romaji,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  /// Purpose: Provide the internal build rules helper for this file.
  /// Inputs: `theme`, `l10n`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildRules(ThemeData theme, AppLocalizations l10n) {
    final rules = [
      _KanaRule(
        Icons.graphic_eq_outlined,
        l10n.kanaRuleMoraTitle,
        l10n.kanaRuleMoraBody,
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
      _KanaRule(
        Icons.record_voice_over_outlined,
        l10n.kanaRuleVowelsTitle,
        l10n.kanaRuleVowelsBody,
        theme.colorScheme.secondaryContainer,
        theme.colorScheme.onSecondaryContainer,
      ),
      _KanaRule(
        Icons.blur_on_outlined,
        l10n.kanaRuleDakutenTitle,
        l10n.kanaRuleDakutenBody,
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
      _KanaRule(
        Icons.join_inner_outlined,
        l10n.kanaRuleYoonTitle,
        l10n.kanaRuleYoonBody,
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
      _KanaRule(
        Icons.compress_outlined,
        l10n.kanaRuleSokuonTitle,
        l10n.kanaRuleSokuonBody,
        theme.colorScheme.secondaryContainer,
        theme.colorScheme.onSecondaryContainer,
      ),
      _KanaRule(
        Icons.keyboard_double_arrow_right_outlined,
        l10n.kanaRuleLongVowelsTitle,
        l10n.kanaRuleLongVowelsBody,
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
      _KanaRule(
        Icons.waves_outlined,
        l10n.kanaRuleNTitle,
        l10n.kanaRuleNBody,
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Measured against whatever this section is actually given, which is a
        // whole page width in one column and half of one in two, so the cards
        // reflow on their own rather than needing to know which mode they are
        // in. Capped at two: these are paragraphs, and a third column would
        // take them below a comfortable reading measure.
        final ruleColumns = columnCapacity(
          constraints.maxWidth,
          minItemWidth: _kanaRuleMinWidth,
          maxColumns: 2,
        );
        final width = ruleColumns > 1
            ? (constraints.maxWidth - listTileGap * (ruleColumns - 1)) /
                  ruleColumns
            : constraints.maxWidth;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(
              theme,
              Icons.tips_and_updates_outlined,
              l10n.kanaRulesSection,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final rule in rules)
                  SizedBox(width: width, child: _buildRuleCard(theme, rule)),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Purpose: Provide the internal build rule card helper for this file.
  /// Inputs: `theme`, `rule`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _buildRuleCard(ThemeData theme, _KanaRule rule) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: rule.iconBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(rule.icon, size: 21, color: rule.iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rule.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rule.body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Purpose: Provide the internal section title helper for this file.
  /// Inputs: `theme`, `icon`, `title`.
  /// Returns: `Widget`.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  Widget _sectionTitle(ThemeData theme, IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _KanaEntry {
  final String hiragana;
  final String katakana;
  final String romaji;

  /// Purpose: Create a kana entry instance.
  /// Inputs: `hiragana`, `katakana`, `romaji`.
  /// Returns: A new `_KanaEntry` instance.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  const _KanaEntry(this.hiragana, this.katakana, this.romaji);

  /// Purpose: Implement the kana behavior for this file.
  /// Inputs: `script`.
  /// Returns: `String`.
  /// Side effects: None.
  /// Notes: None.
  String kana(_KanaScript script) {
    return switch (script) {
      _KanaScript.hiragana => hiragana,
      _KanaScript.katakana => katakana,
    };
  }

  /// Purpose: Implement the matches behavior for this file.
  /// Inputs: `query`.
  /// Returns: `bool`.
  /// Side effects: None.
  /// Notes: None.
  bool matches(String query) {
    return hiragana.contains(query) ||
        katakana.contains(query) ||
        romaji.toLowerCase().contains(query);
  }
}

class _KanaRow {
  final String label;
  final List<_KanaEntry?> entries;

  /// Purpose: Create a kana row instance.
  /// Inputs: `label`, `entries`.
  /// Returns: A new `_KanaRow` instance.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  const _KanaRow(this.label, this.entries);
}

class _KanaRule {
  final IconData icon;
  final String title;
  final String body;
  final Color iconBackground;
  final Color iconColor;

  /// Purpose: Create a kana rule instance.
  /// Inputs: `icon`, `title`, `body`, `iconBackground`, `iconColor`.
  /// Returns: A new `_KanaRule` instance.
  /// Side effects: None.
  /// Notes: Internal helper used within this file only.
  const _KanaRule(
    this.icon,
    this.title,
    this.body,
    this.iconBackground,
    this.iconColor,
  );
}

const _basicRows = [
  _KanaRow('v', [
    _KanaEntry('あ', 'ア', 'a'),
    _KanaEntry('い', 'イ', 'i'),
    _KanaEntry('う', 'ウ', 'u'),
    _KanaEntry('え', 'エ', 'e'),
    _KanaEntry('お', 'オ', 'o'),
  ]),
  _KanaRow('k', [
    _KanaEntry('か', 'カ', 'ka'),
    _KanaEntry('き', 'キ', 'ki'),
    _KanaEntry('く', 'ク', 'ku'),
    _KanaEntry('け', 'ケ', 'ke'),
    _KanaEntry('こ', 'コ', 'ko'),
  ]),
  _KanaRow('s', [
    _KanaEntry('さ', 'サ', 'sa'),
    _KanaEntry('し', 'シ', 'shi'),
    _KanaEntry('す', 'ス', 'su'),
    _KanaEntry('せ', 'セ', 'se'),
    _KanaEntry('そ', 'ソ', 'so'),
  ]),
  _KanaRow('t', [
    _KanaEntry('た', 'タ', 'ta'),
    _KanaEntry('ち', 'チ', 'chi'),
    _KanaEntry('つ', 'ツ', 'tsu'),
    _KanaEntry('て', 'テ', 'te'),
    _KanaEntry('と', 'ト', 'to'),
  ]),
  _KanaRow('n', [
    _KanaEntry('な', 'ナ', 'na'),
    _KanaEntry('に', 'ニ', 'ni'),
    _KanaEntry('ぬ', 'ヌ', 'nu'),
    _KanaEntry('ね', 'ネ', 'ne'),
    _KanaEntry('の', 'ノ', 'no'),
  ]),
  _KanaRow('h', [
    _KanaEntry('は', 'ハ', 'ha'),
    _KanaEntry('ひ', 'ヒ', 'hi'),
    _KanaEntry('ふ', 'フ', 'fu'),
    _KanaEntry('へ', 'ヘ', 'he'),
    _KanaEntry('ほ', 'ホ', 'ho'),
  ]),
  _KanaRow('m', [
    _KanaEntry('ま', 'マ', 'ma'),
    _KanaEntry('み', 'ミ', 'mi'),
    _KanaEntry('む', 'ム', 'mu'),
    _KanaEntry('め', 'メ', 'me'),
    _KanaEntry('も', 'モ', 'mo'),
  ]),
  _KanaRow('y', [
    _KanaEntry('や', 'ヤ', 'ya'),
    null,
    _KanaEntry('ゆ', 'ユ', 'yu'),
    null,
    _KanaEntry('よ', 'ヨ', 'yo'),
  ]),
  _KanaRow('r', [
    _KanaEntry('ら', 'ラ', 'ra'),
    _KanaEntry('り', 'リ', 'ri'),
    _KanaEntry('る', 'ル', 'ru'),
    _KanaEntry('れ', 'レ', 're'),
    _KanaEntry('ろ', 'ロ', 'ro'),
  ]),
  _KanaRow('w', [
    _KanaEntry('わ', 'ワ', 'wa'),
    null,
    null,
    null,
    _KanaEntry('を', 'ヲ', 'o/wo'),
  ]),
  _KanaRow('n', [_KanaEntry('ん', 'ン', 'n'), null, null, null, null]),
];

const _voicedRows = [
  _KanaRow('g', [
    _KanaEntry('が', 'ガ', 'ga'),
    _KanaEntry('ぎ', 'ギ', 'gi'),
    _KanaEntry('ぐ', 'グ', 'gu'),
    _KanaEntry('げ', 'ゲ', 'ge'),
    _KanaEntry('ご', 'ゴ', 'go'),
  ]),
  _KanaRow('z', [
    _KanaEntry('ざ', 'ザ', 'za'),
    _KanaEntry('じ', 'ジ', 'ji'),
    _KanaEntry('ず', 'ズ', 'zu'),
    _KanaEntry('ぜ', 'ゼ', 'ze'),
    _KanaEntry('ぞ', 'ゾ', 'zo'),
  ]),
  _KanaRow('d', [
    _KanaEntry('だ', 'ダ', 'da'),
    _KanaEntry('ぢ', 'ヂ', 'ji'),
    _KanaEntry('づ', 'ヅ', 'zu'),
    _KanaEntry('で', 'デ', 'de'),
    _KanaEntry('ど', 'ド', 'do'),
  ]),
  _KanaRow('b', [
    _KanaEntry('ば', 'バ', 'ba'),
    _KanaEntry('び', 'ビ', 'bi'),
    _KanaEntry('ぶ', 'ブ', 'bu'),
    _KanaEntry('べ', 'ベ', 'be'),
    _KanaEntry('ぼ', 'ボ', 'bo'),
  ]),
  _KanaRow('p', [
    _KanaEntry('ぱ', 'パ', 'pa'),
    _KanaEntry('ぴ', 'ピ', 'pi'),
    _KanaEntry('ぷ', 'プ', 'pu'),
    _KanaEntry('ぺ', 'ペ', 'pe'),
    _KanaEntry('ぽ', 'ポ', 'po'),
  ]),
];

const _yoonRows = [
  _KanaRow('k', [
    _KanaEntry('きゃ', 'キャ', 'kya'),
    _KanaEntry('きゅ', 'キュ', 'kyu'),
    _KanaEntry('きょ', 'キョ', 'kyo'),
  ]),
  _KanaRow('s', [
    _KanaEntry('しゃ', 'シャ', 'sha'),
    _KanaEntry('しゅ', 'シュ', 'shu'),
    _KanaEntry('しょ', 'ショ', 'sho'),
  ]),
  _KanaRow('t', [
    _KanaEntry('ちゃ', 'チャ', 'cha'),
    _KanaEntry('ちゅ', 'チュ', 'chu'),
    _KanaEntry('ちょ', 'チョ', 'cho'),
  ]),
  _KanaRow('n', [
    _KanaEntry('にゃ', 'ニャ', 'nya'),
    _KanaEntry('にゅ', 'ニュ', 'nyu'),
    _KanaEntry('にょ', 'ニョ', 'nyo'),
  ]),
  _KanaRow('h', [
    _KanaEntry('ひゃ', 'ヒャ', 'hya'),
    _KanaEntry('ひゅ', 'ヒュ', 'hyu'),
    _KanaEntry('ひょ', 'ヒョ', 'hyo'),
  ]),
  _KanaRow('m', [
    _KanaEntry('みゃ', 'ミャ', 'mya'),
    _KanaEntry('みゅ', 'ミュ', 'myu'),
    _KanaEntry('みょ', 'ミョ', 'myo'),
  ]),
  _KanaRow('r', [
    _KanaEntry('りゃ', 'リャ', 'rya'),
    _KanaEntry('りゅ', 'リュ', 'ryu'),
    _KanaEntry('りょ', 'リョ', 'ryo'),
  ]),
  _KanaRow('g', [
    _KanaEntry('ぎゃ', 'ギャ', 'gya'),
    _KanaEntry('ぎゅ', 'ギュ', 'gyu'),
    _KanaEntry('ぎょ', 'ギョ', 'gyo'),
  ]),
  _KanaRow('j', [
    _KanaEntry('じゃ', 'ジャ', 'ja'),
    _KanaEntry('じゅ', 'ジュ', 'ju'),
    _KanaEntry('じょ', 'ジョ', 'jo'),
  ]),
  _KanaRow('b', [
    _KanaEntry('びゃ', 'ビャ', 'bya'),
    _KanaEntry('びゅ', 'ビュ', 'byu'),
    _KanaEntry('びょ', 'ビョ', 'byo'),
  ]),
  _KanaRow('p', [
    _KanaEntry('ぴゃ', 'ピャ', 'pya'),
    _KanaEntry('ぴゅ', 'ピュ', 'pyu'),
    _KanaEntry('ぴょ', 'ピョ', 'pyo'),
  ]),
];
