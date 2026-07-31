import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:himmah/core/router/app_router.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/goals/domain/entities/goal.dart';
import 'package:himmah/features/goals/domain/entities/goal_enums.dart';
import 'package:himmah/features/goals/domain/entities/recurrence.dart';
import 'package:himmah/features/goals/presentation/goal_ui.dart';
import 'package:himmah/features/goals/presentation/providers/goal_form_providers.dart';
import 'package:himmah/l10n/generated/app_localizations.dart';

/// Maximum accepted title length (the domain only forbids blank titles;
/// this is a presentation guard that keeps list rows readable).
const int kTitleMaxLength = 100;

/// Maximum accepted description length.
const int kDescriptionMaxLength = 500;

/// The recurrence options offered by the form. A presentation-side enum:
/// the domain union carries parameters (weekdays, day-of-month) that a
/// radio group cannot, so the UI picks a kind and the form assembles the
/// real [Recurrence] on submit.
enum RecurrenceKind {
  /// A single occurrence on the start date.
  oneTime,

  /// Every day.
  daily,

  /// On chosen weekdays.
  weekly,

  /// Monthly, on the start date's day-of-month.
  monthly,
}

/// Create/edit screen for a goal (Milestone 1, Slice 2).
///
/// [goalId] `null` creates; otherwise the goal is loaded and edited. Edit
/// mode resolves the goal through `goalByIdProvider`, so a deep link to
/// `/goals/{id}/edit` works without any state handed through navigation.
class GoalFormScreen extends ConsumerWidget {
  /// Creates the screen.
  const GoalFormScreen({super.key, this.goalId});

  /// The goal being edited, or `null` when creating.
  final String? goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = goalId;
    if (id == null) {
      return const _GoalFormView();
    }

    final l10n = AppLocalizations.of(context);
    return ref.watch(goalByIdProvider(id)).when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.goalNotFound)),
          ),
          data: (goal) => _GoalFormView(initial: goal),
        );
  }
}

class _GoalFormView extends ConsumerStatefulWidget {
  const _GoalFormView({this.initial});

  final Goal? initial;

  @override
  ConsumerState<_GoalFormView> createState() => _GoalFormViewState();
}

class _GoalFormViewState extends ConsumerState<_GoalFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;

  late GoalCategory _category;
  late GoalPriority _priority;
  late RecurrenceKind _recurrenceKind;
  late Set<int> _weekdays;
  late LocalDate _startDate;

  Goal? get _initial => widget.initial;

  bool get _isEditing => _initial != null;

  @override
  void initState() {
    super.initState();
    final goal = _initial;
    _title = TextEditingController(text: goal?.title ?? '');
    _description = TextEditingController(text: goal?.description ?? '');
    _category = goal?.category ?? GoalCategory.worship;
    _priority = goal?.priority ?? GoalPriority.medium;
    _startDate = goal?.startDate ?? LocalDate.today();

    final recurrence = goal?.recurrence;
    _recurrenceKind = switch (recurrence) {
      OneTimeRecurrence() => RecurrenceKind.oneTime,
      WeeklyRecurrence() => RecurrenceKind.weekly,
      MonthlyRecurrence() => RecurrenceKind.monthly,
      // Quarterly and yearly are valid domain patterns that this form
      // does not offer yet; they degrade to the closest option rather
      // than silently rewriting the user's schedule on open.
      _ => RecurrenceKind.daily,
    };
    _weekdays = switch (recurrence) {
      WeeklyRecurrence(:final weekdays) => {...weekdays},
      _ => <int>{DateTime.monday},
    };
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Recurrence _buildRecurrence() => switch (_recurrenceKind) {
        RecurrenceKind.oneTime => const Recurrence.oneTime(),
        RecurrenceKind.daily => const Recurrence.daily(),
        RecurrenceKind.weekly => Recurrence.weekly(weekdays: _weekdays),
        RecurrenceKind.monthly =>
          Recurrence.monthly(dayOfMonth: _startDate.day),
      };

  Future<void> _submit() async {
    // Validation runs BEFORE any entity is constructed: domain invariants
    // are asserts, so a blank title would throw rather than fail softly.
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(goalFormControllerProvider.notifier);
    final goal = _initial;

    final result = goal == null
        ? await controller.create(
            title: _title.text,
            description: _description.text,
            category: _category,
            priority: _priority,
            recurrence: _buildRecurrence(),
            startDate: _startDate,
          )
        : await controller.updateGoal(
            goal.copyWith(
              title: _title.text.trim(),
              description: _description.text.trim(),
              category: _category,
              priority: _priority,
              recurrence: _buildRecurrence(),
              startDate: _startDate,
            ),
          );

    if (!mounted) {
      return;
    }
    result.fold(
      onSuccess: (_) {
        _showMessage(l10n.goalSaved);
        context.pop();
      },
      onFailure: (_) => _showMessage(l10n.saveFailed),
    );
  }

  Future<void> _confirmDelete() async {
    final goal = _initial;
    if (goal == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final result =
        await ref.read(goalFormControllerProvider.notifier).delete(goal.id);
    if (!mounted) {
      return;
    }
    result.fold(
      onSuccess: (_) {
        _showMessage(l10n.goalDeleted);
        // Return to the list rather than popping: the details screen
        // beneath this form is showing the goal that no longer exists.
        context.go(AppRoutes.goals);
      },
      onFailure: (_) => _showMessage(l10n.deleteFailed),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
      ),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _startDate = LocalDate(picked.year, picked.month, picked.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(goalFormControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editGoalTitle : l10n.newGoalTitle),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: busy ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            // A non-lazy scroll body: every field is always built, so form
            // state, validation, and widget-test finders never depend on
            // what happens to be on screen.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                TextFormField(
                  controller: _title,
                  autofocus: !_isEditing,
                  textInputAction: TextInputAction.next,
                  maxLength: kTitleMaxLength,
                  decoration: InputDecoration(
                    labelText: l10n.fieldTitle,
                    hintText: l10n.fieldTitleHint,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) {
                      return l10n.validationTitleRequired;
                    }
                    if (text.length > kTitleMaxLength) {
                      return l10n.validationTitleTooLong;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  maxLength: kDescriptionMaxLength,
                  decoration: InputDecoration(
                    labelText: l10n.fieldDescription,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) =>
                      (value ?? '').trim().length > kDescriptionMaxLength
                          ? l10n.validationDescriptionTooLong
                          : null,
                ),
                const SizedBox(height: 8),
                _FieldLabel(l10n.fieldCategory),
                DropdownButtonFormField<GoalCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final category in GoalCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Row(
                          children: [
                            Icon(category.icon, size: 20),
                            const SizedBox(width: 12),
                            Text(category.label(l10n)),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(
                    () => _category = value ?? _category,
                  ),
                ),
                const SizedBox(height: 20),
                _FieldLabel(l10n.fieldPriority),
                SegmentedButton<GoalPriority>(
                  segments: [
                    for (final priority in GoalPriority.values)
                      ButtonSegment(
                        value: priority,
                        label: Text(priority.label(l10n)),
                      ),
                  ],
                  selected: {_priority},
                  onSelectionChanged: (selection) => setState(
                    () => _priority = selection.first,
                  ),
                ),
                const SizedBox(height: 20),
                _FieldLabel(l10n.fieldRecurrence),
                _RecurrencePicker(
                  kind: _recurrenceKind,
                  onChanged: (kind) => setState(
                    () => _recurrenceKind = kind,
                  ),
                ),
                if (_recurrenceKind == RecurrenceKind.weekly) ...[
                  const SizedBox(height: 12),
                  FormField<Set<int>>(
                    initialValue: _weekdays,
                    validator: (value) => (value ?? const <int>{}).isEmpty
                        ? l10n.validationWeekdaysRequired
                        : null,
                    builder: (field) => _WeekdayPicker(
                      selected: _weekdays,
                      errorText: field.errorText,
                      onChanged: (days) {
                        setState(() => _weekdays = days);
                        field.didChange(days);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _FieldLabel(l10n.fieldStartDate),
                OutlinedButton.icon(
                  onPressed: _pickStartDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(_startDate.isoString),
                ),
                const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      // Persistent CTA (M3 form pattern): always visible, thumb-reachable,
      // and never hidden below the fold on small screens.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: FilledButton(
          onPressed: busy ? null : _submit,
          child: busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.save),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );
}

class _RecurrencePicker extends StatelessWidget {
  const _RecurrencePicker({required this.kind, required this.onChanged});

  final RecurrenceKind kind;
  final ValueChanged<RecurrenceKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String label(RecurrenceKind value) => switch (value) {
          RecurrenceKind.oneTime => l10n.recurrenceOneTime,
          RecurrenceKind.daily => l10n.recurrenceDaily,
          RecurrenceKind.weekly => l10n.recurrenceWeekly,
          RecurrenceKind.monthly => l10n.recurrenceMonthly,
        };

    return Wrap(
      spacing: 8,
      children: [
        for (final value in RecurrenceKind.values)
          ChoiceChip(
            label: Text(label(value)),
            selected: kind == value,
            onSelected: (_) => onChanged(value),
          ),
      ],
    );
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({
    required this.selected,
    required this.onChanged,
    this.errorText,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final labels = <int, String>{
      DateTime.monday: l10n.weekdayMon,
      DateTime.tuesday: l10n.weekdayTue,
      DateTime.wednesday: l10n.weekdayWed,
      DateTime.thursday: l10n.weekdayThu,
      DateTime.friday: l10n.weekdayFri,
      DateTime.saturday: l10n.weekdaySat,
      DateTime.sunday: l10n.weekdaySun,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in labels.entries)
              FilterChip(
                label: Text(entry.value),
                selected: selected.contains(entry.key),
                onSelected: (isSelected) {
                  final next = {...selected};
                  if (isSelected) {
                    next.add(entry.key);
                  } else {
                    next.remove(entry.key);
                  }
                  onChanged(next);
                },
              ),
          ],
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              errorText!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }
}
