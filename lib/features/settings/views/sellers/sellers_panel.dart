import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/datasources/remote/seller_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Panel reutilizable de catálogo de vendedores (usado en `SellersView` y en el Hub de Empresas).
/// - `admin` / roles con módulo `sellers`: crear, renombrar y activar/desactivar.
/// - `megadmin`: además puede eliminar del catálogo (`eliminar_vendedor`), conservando ventas históricas.
class SellersPanel extends ConsumerStatefulWidget {
  const SellersPanel({
    super.key,
    this.organizationId,
    this.organizationName,
    this.showCompanyBadge = false,
  });

  final String? organizationId;
  final String? organizationName;
  final bool showCompanyBadge;

  @override
  ConsumerState<SellersPanel> createState() => _SellersPanelState();
}

class _SellersPanelState extends ConsumerState<SellersPanel> {
  int? _savingId;

  void _invalidateSellers() {
    ref.invalidate(managedSellersProvider);
    ref.invalidate(activeSellersProvider);
  }

  Future<void> _toggleActive(ManagedSeller seller, bool nextActive) async {
    setState(() => _savingId = seller.id);
    try {
      await ref
          .read(sellerRemoteDataSourceProvider)
          .updateSeller(id: seller.id, active: nextActive);
      _invalidateSellers();
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.success,
          title: nextActive ? '${seller.name} activado' : '${seller.name} desactivado',
        );
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se pudo actualizar el estado',
          text: mapSupabaseErrorMessage(e),
        );
      }
    } finally {
      if (mounted) setState(() => _savingId = null);
    }
  }

  Future<void> _openForm({ManagedSeller? seller}) async {
    final result = await showAppDialog<String>(
      context,
      (_) => _SellerFormDialog(
        seller: seller,
        companyId: widget.organizationId,
        companyName: widget.organizationName,
      ),
    );
    if (result != null && mounted) {
      _invalidateSellers();
      showToast(context, tone: ToastTone.success, title: result);
    }
  }

  Future<void> _confirmDelete(ManagedSeller seller) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar a «${seller.name}»?',
      text:
          'Se eliminará del catálogo de vendedores y dejará de aparecer en Nueva venta y en el filtro principal. Sus ventas históricas se conservan intactas y seguirán visibles en reportes y en Historial de ventas al activar Históricos.',
      confirmLabel: 'Eliminar vendedor',
    );
    if (!ok || !mounted) return;
    setState(() => _savingId = seller.id);
    try {
      await ref.read(sellerRemoteDataSourceProvider).deleteSeller(seller.id);
      _invalidateSellers();
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.success,
          title: 'Vendedor «${seller.name}» eliminado',
        );
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se pudo eliminar el vendedor',
          text: mapSupabaseErrorMessage(e),
        );
      }
    } finally {
      if (mounted) setState(() => _savingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final role = ref.watch(authProvider.select((s) => s.profile?.role));
    final isMegadmin = hasRole(role, 'megadmin');
    final async = ref.watch(managedSellersProvider);
    final allSellers = async.value ?? const <ManagedSeller>[];
    final orgId = widget.organizationId;
    final visible = orgId != null && orgId.isNotEmpty
        ? allSellers.where((s) => s.companyId == orgId).toList()
        : allSellers;
    final activeCount = visible.where((s) => s.active).length;
    final inactiveCount = visible.length - activeCount;
    final loading = async.isLoading && !async.hasValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (widget.showCompanyBadge &&
                    (widget.organizationName?.isNotEmpty ?? false))
                  AppBadge(widget.organizationName!, tone: BadgeTone.neutral),
                AppBadge('$activeCount activos', tone: BadgeTone.info),
                AppBadge('$inactiveCount inactivos', tone: BadgeTone.neutral),
              ],
            ),
            ShadButton(
              onPressed: () => _openForm(),
              leading: const Icon(LucideIcons.plus, size: 16),
              child: const Text('Nuevo vendedor'),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.muted.withValues(alpha: 0.45),
            border: Border.all(color: c.border),
            borderRadius: AppRadius.lg,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(LucideIcons.info, size: 16, color: c.primary),
              Expanded(
                child: Text(
                  'Los vendedores son independientes de las cuentas de inicio de sesión y pueden registrar ventas en cualquier sucursal de la empresa. Desactivar un vendedor lo oculta de Nueva venta y del filtro principal de Historial de ventas sin alterar sus ventas pasadas.',
                  style: AppText.caption.copyWith(color: c.mutedForeground, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        if (async.hasError) FormError(mapSupabaseErrorMessage(async.error!)),
        if (loading)
          _SellersSkeleton(borderColor: c.border, cardColor: c.card)
        else if (visible.isEmpty)
          SectionCard(
            padding: EdgeInsets.zero,
            child: EmptyStateView(
              icon: LucideIcons.userCheck,
              title: 'Sin vendedores registrados',
              text: (widget.organizationName?.isNotEmpty ?? false)
                  ? 'Aún no hay vendedores registrados en ${widget.organizationName}.'
                  : 'Agrega tu primer vendedor para seleccionarlo al registrar ventas.',
            ),
          )
        else
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.border),
              borderRadius: AppRadius.lg,
              boxShadow: AppShadows.sm,
            ),
            child: Column(
              children: [
                for (final (i, seller) in visible.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      border: i == visible.length - 1
                          ? null
                          : Border(bottom: BorderSide(color: c.border)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              Text(
                                seller.name,
                                style: AppText.body.copyWith(
                                  fontWeight: seller.active ? FontWeight.w500 : FontWeight.w400,
                                  color: seller.active ? c.foreground : c.mutedForeground,
                                  decoration: seller.active
                                      ? TextDecoration.none
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                              AppBadge(
                                seller.active ? 'Activo' : 'Inactivo',
                                tone: seller.active ? BadgeTone.success : BadgeTone.neutral,
                              ),
                            ],
                          ),
                        ),
                        ShadSwitch(
                          value: seller.active,
                          enabled: _savingId != seller.id,
                          onChanged: (next) => _toggleActive(seller, next),
                        ),
                        RowMenu(
                          items: [
                            RowMenuItem(
                              'Editar',
                              () => _openForm(seller: seller),
                              icon: LucideIcons.pencil,
                            ),
                            if (isMegadmin)
                              RowMenuItem(
                                'Eliminar',
                                () => _confirmDelete(seller),
                                icon: LucideIcons.trash2,
                                danger: true,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SellerFormDialog extends ConsumerStatefulWidget {
  const _SellerFormDialog({this.seller, this.companyId, this.companyName});

  final ManagedSeller? seller;
  final String? companyId;
  final String? companyName;

  @override
  ConsumerState<_SellerFormDialog> createState() => _SellerFormDialogState();
}

class _SellerFormDialogState extends ConsumerState<_SellerFormDialog> {
  final _form = GlobalKey<ShadFormState>();
  late final _name = TextEditingController(text: widget.seller?.name ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final trimmed = _name.text.trim();
    final existing = widget.seller;
    if (existing != null && trimmed == existing.name) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ds = ref.read(sellerRemoteDataSourceProvider);
    try {
      if (existing == null) {
        await ds.createSeller(name: trimmed, companyId: widget.companyId);
      } else {
        await ds.updateSeller(id: existing.id, name: trimmed);
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        existing == null ? 'Vendedor creado' : 'Vendedor actualizado',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = mapSupabaseErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.seller != null;
    return AppDialogFrame(
      width: 440,
      title: editing ? 'Editar vendedor' : 'Nuevo vendedor',
      description: editing
          ? 'Cambia el nombre visible en el catálogo (las ventas anteriores conservan su registro histórico).'
          : (widget.companyName?.isNotEmpty ?? false)
          ? 'Se agregará como vendedor activo en ${widget.companyName}.'
          : 'Se agregará al catálogo de vendedores activos.',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            ShadInputFormField(
              label: const Text('Nombre del vendedor *'),
              placeholder: const Text('Ej. Mitzi'),
              controller: _name,
              autofocus: true,
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre del vendedor.' : null,
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ShadButton(
          enabled: !_saving,
          onPressed: _saving ? null : _submit,
          child: Text(
            _saving
                ? 'Guardando…'
                : editing
                ? 'Guardar cambios'
                : 'Crear vendedor',
          ),
        ),
      ],
    );
  }
}

class _SellersSkeleton extends StatelessWidget {
  const _SellersSkeleton({required this.borderColor, required this.cardColor});
  final Color borderColor;
  final Color cardColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: AppRadius.lg,
      ),
      child: Column(
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: i == 3 ? null : Border(bottom: BorderSide(color: borderColor)),
              ),
              child: const Row(
                children: [
                  Skeleton(width: 140, height: 14),
                  SizedBox(width: 10),
                  Skeleton(width: 60, height: 20),
                  Spacer(),
                  Skeleton(width: 36, height: 20),
                  SizedBox(width: 12),
                  Skeleton(width: 28, height: 28),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
