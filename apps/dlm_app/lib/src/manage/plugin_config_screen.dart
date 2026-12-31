import 'dart:async';

import 'package:dlm_api/dlm_api.dart';
import 'package:dlm_core/dlm_core.dart';
import 'package:dlm_l10n/dlm_l10n.dart';
import 'package:dlm_ui_kit/dlm_ui_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shell/feedback.dart';

/// The settings of one plugin, drawn from the fields it declares, with a box
/// that tries a page address against them.
class PluginConfigDialog extends ConsumerStatefulWidget {
  /// Creates the dialog for [plugin], filled from [config].
  const PluginConfigDialog({
    required this.plugin,
    required this.config,
    super.key,
  });

  /// The plugin.
  final Plugin plugin;

  /// Its fields and current values.
  final PluginConfig config;

  @override
  ConsumerState<PluginConfigDialog> createState() => _PluginConfigDialogState();
}

/// One item of a list setting; [id] keeps its text fields with it when items
/// move.
class _Item {
  _Item(this.id, this.values);
  final int id;
  final Map<String, dynamic> values;
}

class _PluginConfigDialogState extends ConsumerState<PluginConfigDialog> {
  /// The values being edited. Lists of objects are kept as [_Item]s, whole
  /// numbers and lists of texts as they are typed.
  final Map<String, dynamic> _values = {};
  final TextEditingController _testUrl = TextEditingController();
  var _nextId = 0;
  var _busy = false;
  Object? _error;
  String? _testResult;

  List<ConfigField> get _fields =>
      widget.config.form.fields ?? const <ConfigField>[];

  @override
  void initState() {
    super.initState();
    for (final f in _fields) {
      final stored = widget.config.values[f.key];
      if (f.type == ConfigFieldType.list) {
        _values[f.key] = <_Item>[
          if (stored is List)
            for (final item in stored)
              if (item is Map) _Item(_nextId++, _editable(f.fields, item)),
        ];
      } else {
        _values[f.key] = _edit(f.type.json ?? '', stored ?? f.defaultValue);
      }
    }
  }

  Map<String, dynamic> _editable(
    List<ConfigColumn>? columns,
    Map<Object?, Object?> item,
  ) => {
    for (final c in columns ?? const <ConfigColumn>[])
      c.key: _edit(c.type.json ?? '', item[c.key] ?? c.defaultValue),
  };

  static Object _edit(String type, Object? value) => switch (type) {
    'boolean' => value == true,
    'stringList' => value is List ? value.join('\n') : '',
    _ =>
      value == null
          ? ''
          : value is double && value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toString(),
  };

  @override
  void dispose() {
    _testUrl.dispose();
    super.dispose();
  }

  /// The value to send, or null to leave the setting out.
  static Object? _wire(String type, Object? edited) {
    switch (type) {
      case 'boolean':
        return edited;
      case 'stringList':
        return [
          for (final line in '${edited ?? ''}'.split('\n'))
            if (line.trim().isNotEmpty) line.trim(),
        ];
      case 'integer':
        final text = '${edited ?? ''}'.trim();
        // Text that is not a number is sent as it is: the daemon says so.
        return text.isEmpty ? null : int.tryParse(text) ?? text;
      case 'code':
        final text = '${edited ?? ''}';
        return text.trim().isEmpty ? null : text;
      default:
        final text = '${edited ?? ''}'.trim();
        return text.isEmpty ? null : text;
    }
  }

  Map<String, dynamic> _collect() {
    final out = <String, dynamic>{};
    for (final f in _fields) {
      if (f.type == ConfigFieldType.list) {
        out[f.key] = [
          for (final item in _values[f.key] as List<_Item>)
            {
              for (final c in f.fields ?? const <ConfigColumn>[])
                c.key: ?_wire(c.type.json ?? '', item.values[c.key]),
            },
        ];
      } else {
        final v = _wire(f.type.json ?? '', _values[f.key]);
        if (v != null) out[f.key] = v;
      }
    }
    return out;
  }

  Future<bool> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _testResult = null;
    });
    try {
      await ref
          .read(pluginsProvider.notifier)
          .setConfig(widget.plugin.name, _collect());
      return true;
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAndClose() async {
    final l = AppLocalizations.of(context);
    if (!await _save() || !mounted) return;
    showNotice(context, ref, l.pl_config_saved);
    Navigator.of(context).pop();
  }

  Future<void> _test() async {
    final url = _testUrl.text.trim();
    if (url.isEmpty || !await _save() || !mounted) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final found = await ref.read(addRepositoryProvider).resolve(url);
      final links = found.links ?? const <PluginLink>[];
      final urls = links.isEmpty
          ? [found.source.currentUrl]
          : [for (final link in links) link.source.currentUrl];
      if (mounted) {
        setState(
          () => _testResult = [
            l.add_links_found(urls.length),
            ...urls.take(20),
            if (urls.length > 20) l.add_more,
          ].join('\n'),
        );
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _control(
    AppLocalizations l,
    String type,
    String label,
    Map<String, dynamic> into,
    String key,
    Key fieldKey,
  ) {
    if (type == 'boolean') {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: DlmSwitch(
          value: into[key] == true,
          semanticLabel: label,
          onChanged: (v) => setState(() => into[key] = v),
        ),
      );
    }
    final code = type == 'code';
    final lines = type == 'stringList';
    return _Text(
      key: fieldKey,
      initial: '${into[key] ?? ''}',
      label: label,
      minLines: code ? 6 : (lines ? 2 : 1),
      maxLines: code ? 14 : (lines ? 6 : 1),
      monospace: code,
      onChanged: (v) => into[key] = v,
    );
  }

  Widget _labelled(
    DlmThemeData theme,
    String label,
    String? description,
    Widget control,
  ) => Padding(
    padding: EdgeInsets.only(bottom: theme.metrics.spacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.typography.bodyStrong),
        if ((description ?? '').isNotEmpty)
          Text(
            description!,
            style: theme.typography.caption.copyWith(
              color: theme.colors.textSecondary,
            ),
          ),
        SizedBox(height: theme.metrics.spacing.xs),
        control,
      ],
    ),
  );

  Widget _list(AppLocalizations l, DlmThemeData theme, ConfigField f) {
    final items = _values[f.key] as List<_Item>;
    final name = f.label ?? f.key;
    void move(int from, int to) => setState(() {
      items.insert(to, items.removeAt(from));
    });
    return _labelled(
      theme,
      name,
      f.description,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (n, item) in items.indexed)
            Padding(
              key: ValueKey(item.id),
              padding: EdgeInsets.only(bottom: theme.metrics.spacing.sm),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colors.raised,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: EdgeInsets.all(theme.metrics.spacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          DlmIconButton(
                            icon: const DlmIcon(DlmIconName.chevronUp),
                            semanticLabel: l.pl_config_up(name, n + 1),
                            size: DlmControlSize.small,
                            onPressed: n == 0 ? null : () => move(n, n - 1),
                          ),
                          DlmIconButton(
                            icon: const DlmIcon(DlmIconName.chevronDown),
                            semanticLabel: l.pl_config_down(name, n + 1),
                            size: DlmControlSize.small,
                            onPressed: n == items.length - 1
                                ? null
                                : () => move(n, n + 1),
                          ),
                          DlmIconButton(
                            icon: const DlmIcon(DlmIconName.trash),
                            semanticLabel: l.pl_config_remove_item(name, n + 1),
                            size: DlmControlSize.small,
                            onPressed: () => setState(() => items.removeAt(n)),
                          ),
                        ],
                      ),
                      for (final c in f.fields ?? const <ConfigColumn>[])
                        _labelled(
                          theme,
                          c.label ?? c.key,
                          c.description,
                          _control(
                            l,
                            c.type.json ?? '',
                            c.label ?? c.key,
                            item.values,
                            c.key,
                            ValueKey('${item.id}.${c.key}'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DlmButton(
              label: l.pl_config_add_item(name),
              icon: const DlmIcon(DlmIconName.plus),
              onPressed: () => setState(
                () =>
                    items.add(_Item(_nextId++, _editable(f.fields, const {}))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _failure(AppLocalizations l, Object error) {
    final presented = presentFailure(error);
    final text = presented == null
        ? null
        : problemMessage(l, presented.messageKey, presented.params) ??
              presented.fallback;
    return text == null || text.isEmpty ? l.toast_failure_unknown : text;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = DlmTheme.of(context);
    final error = _error;
    final result = _testResult;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 720,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: DlmDialogContent(
        title: l.pl_config_title(widget.plugin.title ?? widget.plugin.name),
        child: Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final f in _fields)
                  if (f.type == ConfigFieldType.list)
                    _list(l, theme, f)
                  else
                    _labelled(
                      theme,
                      f.label ?? f.key,
                      f.description,
                      _control(
                        l,
                        f.type.json ?? '',
                        f.label ?? f.key,
                        _values,
                        f.key,
                        ValueKey(f.key),
                      ),
                    ),
                if ((widget.plugin.hooks ?? const []).contains('resolve'))
                  _labelled(
                    theme,
                    l.pl_config_test_url,
                    l.pl_config_test_hint,
                    Row(
                      children: [
                        Expanded(
                          child: DlmTextField(
                            controller: _testUrl,
                            semanticLabel: l.pl_config_test_url,
                            placeholder: 'https://…',
                          ),
                        ),
                        SizedBox(width: theme.metrics.spacing.xs),
                        DlmButton(
                          label: l.pl_config_test,
                          onPressed: _busy ? null : () => unawaited(_test()),
                        ),
                      ],
                    ),
                  ),
                if (result != null) Text(result, style: theme.typography.mono),
              ],
            ),
          ),
        ),
        actions: [
          if (error != null)
            SizedBox(
              width: 360,
              child: DlmBanner(
                tone: DlmTone.danger,
                message: _failure(l, error),
              ),
            ),
          DlmButton(
            label: l.files_cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
          DlmButton(
            label: l.pl_config_save,
            variant: DlmButtonVariant.primary,
            onPressed: _busy ? null : () => unawaited(_saveAndClose()),
          ),
        ],
      ),
    );
  }
}

/// A text field that owns its controller, so a moved list item keeps its text.
class _Text extends StatefulWidget {
  const _Text({
    required this.initial,
    required this.label,
    required this.minLines,
    required this.maxLines,
    required this.monospace,
    required this.onChanged,
    super.key,
  });

  final String initial;
  final String label;
  final int minLines;
  final int maxLines;
  final bool monospace;
  final ValueChanged<String> onChanged;

  @override
  State<_Text> createState() => _TextState();
}

class _TextState extends State<_Text> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DlmTextField(
    controller: _controller,
    semanticLabel: widget.label,
    minLines: widget.minLines,
    maxLines: widget.maxLines,
    monospace: widget.monospace,
    onChanged: widget.onChanged,
  );
}
