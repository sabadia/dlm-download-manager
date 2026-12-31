import 'package:dlm_api/dlm_api.dart';
import 'package:dlm_l10n/dlm_l10n.dart';
import 'package:dlm_ui_kit/dlm_ui_kit.dart';
import 'package:flutter/widgets.dart';

import '../format/dlm_format.dart';

/// The files a plugin found on a page, with a checkbox on each, a filter and
/// Select all (which acts on what the filter shows).
class LinkPicker extends StatefulWidget {
  /// Creates the list; [picked] holds indexes into [links].
  const LinkPicker({
    required this.links,
    required this.picked,
    required this.onChanged,
    super.key,
  });

  /// The files.
  final List<PluginLink> links;

  /// The indexes of the ticked files.
  final Set<int> picked;

  /// Called with the new choice.
  final ValueChanged<Set<int>> onChanged;

  @override
  State<LinkPicker> createState() => _LinkPickerState();
}

class _LinkPickerState extends State<LinkPicker> {
  String _filter = '';

  String _title(PluginLink link) {
    final name = link.name ?? '';
    return name.isEmpty ? link.source.currentUrl : name;
  }

  List<int> get _shown {
    final q = _filter.trim().toLowerCase();
    return [
      for (var i = 0; i < widget.links.length; i++)
        if (q.isEmpty ||
            _title(widget.links[i]).toLowerCase().contains(q) ||
            widget.links[i].source.currentUrl.toLowerCase().contains(q))
          i,
    ];
  }

  void _set(Iterable<int> indexes, {required bool on}) {
    final next = {...widget.picked};
    on ? next.addAll(indexes) : next.removeAll(indexes);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = DlmTheme.of(context);
    final caption = theme.typography.caption.copyWith(
      color: theme.colors.textSecondary,
    );
    final shown = _shown;
    final ticked = shown.where(widget.picked.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DlmTextField(
          semanticLabel: l.add_links_filter,
          placeholder: l.add_links_filter,
          onChanged: (v) => setState(() => _filter = v),
        ),
        SizedBox(height: theme.metrics.spacing.xs),
        Row(
          children: [
            DlmCheckbox(
              value: ticked == 0
                  ? DlmCheckState.unchecked
                  : ticked == shown.length
                  ? DlmCheckState.checked
                  : DlmCheckState.mixed,
              label: l.add_links_select_all,
              onChanged: shown.isEmpty
                  ? null
                  : (v) => _set(shown, on: v == DlmCheckState.checked),
            ),
            const Spacer(),
            Text(
              l.add_links_picked(widget.picked.length, widget.links.length),
              style: caption,
            ),
          ],
        ),
        SizedBox(
          height: 220,
          child: shown.isEmpty
              ? Center(child: Text(l.add_links_none_match, style: caption))
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, row) {
                    final i = shown[row];
                    final link = widget.links[i];
                    final size = link.size;
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: theme.metrics.spacing.xs / 2,
                      ),
                      child: Row(
                        children: [
                          DlmCheckbox(
                            value: widget.picked.contains(i)
                                ? DlmCheckState.checked
                                : DlmCheckState.unchecked,
                            semanticLabel: _title(link),
                            onChanged: (v) =>
                                _set([i], on: v == DlmCheckState.checked),
                          ),
                          SizedBox(width: theme.metrics.spacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _title(link),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                                Text(
                                  link.source.currentUrl,
                                  style: caption,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                          if (size != null && size > 0) ...[
                            SizedBox(width: theme.metrics.spacing.sm),
                            Text(context.bytes(size) ?? '', style: caption),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Asks which files of a page to add; null when cancelled.
Future<Set<int>?> showLinkPicker(
  BuildContext context,
  String title,
  List<PluginLink> links,
) {
  final l = AppLocalizations.of(context);
  return showDlmDialog<Set<int>>(
    context,
    semanticLabel: l.add_links_choose_title,
    builder: (_) => _LinkPickerDialog(title: title, links: links),
  );
}

class _LinkPickerDialog extends StatefulWidget {
  const _LinkPickerDialog({required this.title, required this.links});

  final String title;
  final List<PluginLink> links;

  @override
  State<_LinkPickerDialog> createState() => _LinkPickerDialogState();
}

class _LinkPickerDialogState extends State<_LinkPickerDialog> {
  Set<int> _picked = const {};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: DlmDialogContent(
        title: l.add_links_choose_title,
        message: widget.title.isEmpty ? null : widget.title,
        child: LinkPicker(
          links: widget.links,
          picked: _picked,
          onChanged: (v) => setState(() => _picked = v),
        ),
        actions: [
          DlmButton(
            label: l.files_cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
          DlmButton(
            label: l.add_links_choose_add,
            variant: DlmButtonVariant.primary,
            onPressed: _picked.isEmpty
                ? null
                : () => Navigator.of(context).pop(_picked),
          ),
        ],
      ),
    );
  }
}
