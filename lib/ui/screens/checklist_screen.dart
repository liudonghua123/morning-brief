import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../models/checklist_item.dart';
import '../../state/app_state.dart';
import '../widgets/animated_background.dart';

/// Leaving-home checklist management screen.
class ChecklistScreen extends StatelessWidget {
  const ChecklistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final items = state.checklist;

    return AnimatedBackground(
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(s.checklistTitle),
            actions: <Widget>[
              IconButton(
                onPressed: () => _openEditor(context, null),
                icon: const Icon(Icons.add_rounded),
                tooltip: s.checklistAdd,
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'reset') _confirmReset(context);
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'reset',
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.restore_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(s.checklistReset),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            children: <Widget>[
              Text(
                s.checklistSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.checklistBuiltInHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: <Widget>[
                    for (var i = 0; i < items.length; i++) ...<Widget>[
                      if (i > 0) const Divider(height: 1),
                      _ChecklistTile(
                        item: items[i],
                        onTap: () => _openEditor(context, items[i]),
                        onToggle: (value) => state.saveChecklistItem(
                          items[i].copyWith(enabled: value),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEditor(BuildContext context, ChecklistItem? item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChecklistEditorScreen(item: item),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.checklistReset),
        content: Text(s.checklistResetConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.checklistReset),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AppState>().resetChecklist();
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.item,
    required this.onTap,
    required this.onToggle,
  });

  final ChecklistItem item;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(
        item.condition == ChecklistCondition.always
            ? Icons.check_circle_outline_rounded
            : Icons.auto_awesome_outlined,
        size: 20,
        color: item.condition == ChecklistCondition.always
            ? theme.colorScheme.onSurfaceVariant
            : theme.colorScheme.primary,
      ),
      title: Text(
        item.title,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: item.enabled
              ? theme.colorScheme.onSurface
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(
        '${s.conditionLabel(item.condition)}'
        '${item.builtIn ? ' · ${s.checklistBuiltIn}' : ''}',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Switch(value: item.enabled, onChanged: onToggle),
    );
  }
}

/// Create or edit a checklist item.
class ChecklistEditorScreen extends StatefulWidget {
  const ChecklistEditorScreen({super.key, this.item});

  final ChecklistItem? item;

  @override
  State<ChecklistEditorScreen> createState() => _ChecklistEditorScreenState();
}

class _ChecklistEditorScreenState extends State<ChecklistEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late ChecklistCondition _condition;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.item?.title ?? '');
    _noteController = TextEditingController(text: widget.item?.note ?? '');
    _condition = widget.item?.condition ?? ChecklistCondition.always;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);
    final isEditing = widget.item != null;
    final builtIn = widget.item?.builtIn ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? s.checklistEdit : s.checklistNew),
        actions: <Widget>[
          if (isEditing && !builtIn)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: s.delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: s.checklistItemLabel,
              prefixIcon: const Icon(Icons.checklist_rounded),
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              labelText: s.checklistNoteLabel,
              prefixIcon: const Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.checklistCondition,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          RadioGroup<ChecklistCondition>(
            groupValue: _condition,
            onChanged: (value) {
              if (value != null) setState(() => _condition = value);
            },
            child: Column(
              children: <Widget>[
                for (final condition in ChecklistCondition.values)
                  RadioListTile<ChecklistCondition>(
                    value: condition,
                    title: Text(s.conditionLabel(condition)),
                    subtitle: Text(
                      s.conditionHint(condition),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(onPressed: _save, child: Text(s.save)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    await context.read<AppState>().deleteChecklistItem(widget.item!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = s.titleRequired);
      return;
    }

    final state = context.read<AppState>();
    final existing = widget.item;
    final item = existing == null
        ? ChecklistItem(
            id: 'chk_${DateTime.now().microsecondsSinceEpoch}',
            title: _titleController.text.trim(),
            note: _noteController.text.trim(),
            condition: _condition,
            sortOrder: state.checklist.length,
          )
        : existing.copyWith(
            title: _titleController.text.trim(),
            note: _noteController.text.trim(),
            condition: _condition,
          );
    await state.saveChecklistItem(item);
    if (mounted) Navigator.of(context).pop();
  }
}
