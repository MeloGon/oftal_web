import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_provider.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const presetColors = [
  '#6366F1', '#EF4444', '#F59E0B', '#10B981', '#0EA5E9',
  '#8B5CF6', '#EC4899', '#14B8A6', '#F97316', '#D97706',
];

Color hexColor(String hex) => Color(0xFF000000 | (int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0x6366F1));

/// Gestionar categorías de egresos.
Future<void> showCategoryDialog(BuildContext context) =>
    showAppDialog<void>(context, (_) => const _CategoryDialog());

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog();

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  final _name = TextEditingController();
  bool _showForm = false;
  String _color = presetColors.first;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final error = await ref.read(expensesProvider.notifier).addCategory(_name.text.trim(), _color);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showToast(context, tone: ToastTone.danger, title: 'No se pudo agregar', text: error);
      return;
    }
    showToast(context, tone: ToastTone.success, title: 'Categoría agregada', text: _name.text.trim());
    _name.clear();
    setState(() => _showForm = false);
  }

  Future<void> _delete(ExpenseCategoryModel cat) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar "${cat.nombre}"?',
      text: 'Si hay egresos con esta categoría, no se podrá eliminar.',
      confirmLabel: 'Eliminar categoría',
    );
    if (!ok || !mounted) return;
    final error = await ref.read(expensesProvider.notifier).removeCategory(cat.id!);
    if (!mounted) return;
    error == null
        ? showToast(context, tone: ToastTone.success, title: 'Categoría eliminada', text: cat.nombre)
        : showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar', text: error);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final categories = ref.watch(expensesProvider).categories;
    return AppDialogFrame(
      width: 480,
      title: 'Gestionar categorías',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (categories.isEmpty)
            Text('No hay categorías. Agrega una a continuación.', style: AppText.bodySm.copyWith(color: c.mutedForeground))
          else
            for (final cat in categories)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: c.muted.withValues(alpha: 0.4),
                  border: Border.all(color: c.border),
                  borderRadius: AppRadius.md,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Container(width: 12, height: 12, decoration: BoxDecoration(color: hexColor(cat.color), shape: BoxShape.circle)),
                    Expanded(child: Text(cat.nombre, style: AppText.label.copyWith(color: c.foreground))),
                    ShadIconButton.ghost(
                      width: 28,
                      height: 28,
                      hoverBackgroundColor: c.dangerSubtle,
                      onPressed: () => _delete(cat),
                      icon: Icon(LucideIcons.trash2, size: 15, color: c.dangerSubtleForeground),
                    ),
                  ],
                ),
              ),
          Divider(height: 1, color: c.border),
          if (!_showForm)
            Align(
              alignment: Alignment.centerLeft,
              child: ShadButton.outline(height: 32, onPressed: () => setState(() => _showForm = true), child: const Text('Nueva categoría')),
            )
          else ...[
            ShadInputFormField(label: const Text('Nombre *'), placeholder: const Text('Ej. Servicios externos'), controller: _name),
            Text('Color', style: AppText.label.copyWith(color: c.foreground)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final col in presetColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = col),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: hexColor(col),
                          shape: BoxShape.circle,
                          border: _color == col ? Border.all(color: c.card, width: 2) : null,
                          boxShadow: _color == col ? [BoxShadow(color: c.foreground, spreadRadius: 2)] : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                ShadButton.ghost(height: 32, onPressed: () => setState(() => _showForm = false), child: const Text('Cancelar')),
                ShadButton(height: 32, enabled: !_saving, onPressed: _saving ? null : _add, child: const Text('Agregar')),
              ],
            ),
          ],
        ],
      ),
      actions: [ShadButton.outline(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar'))],
    );
  }
}
