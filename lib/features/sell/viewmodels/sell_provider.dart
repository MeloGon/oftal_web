import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_state.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sell_provider.g.dart';

/// No abruma al vendedor con el inventario entero de una vez.
const catalogPageSize = 10;

/// Lo que queda de la venta recién creada, para el recibo después de reiniciar.
typedef SellSnapshot = ({SalesModel sale, List<SalesDetailsModel> items});

/// Vender (= `SellStore` de Angular): paciente, catálogo, carrito, cobro y confirmar.
/// keepAlive: el carrito no se pierde al cambiar de pantalla.
@Riverpod(keepAlive: true)
class Sell extends _$Sell {
  int _nextLocalId = 1;
  /// Sucursales donde el descuento de un vendedor exige autorización. Fuera del estado:
  /// sobrevive al reinicio que sigue a cada venta.
  List<String> _authBranches = const [];

  @override
  SellState build() {
    Future.microtask(loadDiscountPolicy);
    return _initial();
  }

  SellState _initial() => SellState(
    branch: ref.read(authProvider).profile?.branchName ?? '',
    date: DateTime.now(),
  );

  String? get _role => ref.read(authProvider).profile?.role;

  /// Supervisor y admin descuentan directo; un vendedor, salvo que su sucursal (o la de
  /// la venta) exija autorización. El servidor lo vuelve a comprobar al guardar.
  bool get discountNeedsAuth {
    if (hasRole(_role, 'supervisor')) return false;
    final profileBranch = ref.read(authProvider).profile?.branchName ?? '';
    return _authBranches.contains(state.branch) || _authBranches.contains(profileBranch);
  }

  bool get discountAuthorized =>
      !discountNeedsAuth || state.discount <= 0 || state.discount <= state.authorizedDiscount;

  bool get canConfirm {
    final s = state;
    if (s.patient == null || s.seller == null || s.branch.trim().isEmpty || s.cart.isEmpty) return false;
    if (s.account > 0 && s.paymentMethod == null) return false;
    return discountAuthorized;
  }

  Future<void> loadDiscountPolicy() async {
    try {
      _authBranches = await ref.read(discountRemoteDataSourceProvider).branchesRequiringAuth();
      state = state.copyWith();
    } catch (_) {
      // Si falla, el servidor igual hace cumplir la regla al guardar.
    }
  }

  /// Devuelve el mensaje de error, o null si quedó autorizado hasta el descuento actual.
  Future<String?> authorizeDiscount(String email, String password) async {
    final amount = state.discount;
    try {
      await ref.read(discountRemoteDataSourceProvider).authorize(email, password, amount);
      state = state.copyWith(
        authorizedDiscount: amount > state.authorizedDiscount ? amount : state.authorizedDiscount,
      );
      return null;
    } catch (e) {
      return e.toString().replaceFirst(RegExp(r'^Exception: '), '');
    }
  }

  // ─── Paso 1: paciente ──────────────────────────────────────

  Future<void> searchPatients(String query) async {
    state = state.copyWith(searchingPatients: true, clearPatientsError: true);
    final result = await ref
        .read(patientRepositoryProvider)
        .searchTable(query: query, page: 1, pageSize: 20);
    result.fold(
      (f) => state = state.copyWith(patients: [], searchingPatients: false, patientsSearched: true, patientsError: f.message),
      (r) => state = state.copyWith(patients: r.items, searchingPatients: false, patientsSearched: true),
    );
  }

  /// Fija al paciente y trae los vendedores (paso 3) y su graduación más reciente.
  Future<void> selectPatient(PatientModel patient) async {
    state = state.copyWith(patient: patient, patients: [], patientsSearched: false);
    final sellers = await ref.read(sellerRepositoryProvider).getSellers();
    final reviews = await ref.read(reviewRepositoryProvider).getReviewsByPatient(patient.id);
    state = state.copyWith(
      sellers: sellers.getOrElse((_) => state.sellers),
      reviews: reviews.getOrElse((_) => state.reviews),
    );
  }

  void clearPatientSearch() => state = state.copyWith(patients: [], patientsSearched: false);

  /// Vuelve al inicio: sin paciente ni carrito.
  void reset() => state = _initial();

  // ─── Paso 2: catálogo y carrito ────────────────────────────

  void setCatalogOption(CatalogOption option) => state = state.copyWith(
    catalogOption: option,
    mounts: [],
    resins: [],
    catalogPage: 1,
    catalogTotal: 0,
    catalogSearched: false,
  );

  void setCatalogBranch(String? branch) =>
      state = state.copyWith(catalogBranch: branch, clearCatalogBranch: branch == null, catalogPage: 1);

  Future<void> searchCatalog(String query, [int page = 1]) async {
    state = state.copyWith(
      searchingCatalog: true,
      clearCatalogError: true,
      catalogQuery: query,
      catalogPage: page,
      catalogSearched: true,
    );
    if (state.catalogOption == CatalogOption.mount) {
      final r = await ref
          .read(mountRepositoryProvider)
          .searchForSale(query: query, branch: state.catalogBranch, page: page, pageSize: catalogPageSize);
      r.fold(
        (f) => state = state.copyWith(searchingCatalog: false, mounts: [], catalogTotal: 0, catalogError: f.message),
        (d) => state = state.copyWith(searchingCatalog: false, mounts: d.items, catalogTotal: d.total),
      );
      return;
    }
    final r = await ref
        .read(resinRepositoryProvider)
        .searchPage(query: query, page: page, pageSize: catalogPageSize);
    r.fold(
      (f) => state = state.copyWith(searchingCatalog: false, resins: [], catalogTotal: 0, catalogError: f.message),
      (d) => state = state.copyWith(searchingCatalog: false, resins: d.items, catalogTotal: d.total),
    );
  }

  Future<void> setCatalogPage(int page) => searchCatalog(state.catalogQuery, page);

  int mountCount(MountModel m) => state.cart.where((l) => l.item.idMount == m.id).length;
  int resinCount(ResinModel r) => state.cart.where((l) => !l.isMount && l.item.idOftalmico == r.id).length;
  int remainingStock(MountModel m) => m.stock - mountCount(m);

  void addMount(MountModel m) {
    if (remainingStock(m) <= 0) return;
    _addLine(
      SalesDetailsModel(
        patient: state.patient?.name,
        idMount: m.id,
        mountBrand: m.brand,
        mountModel: m.model,
        mountColor: m.color,
        mountQuantity: '1',
        mountPrice: m.price,
        mountText: m.description,
      ),
      '${m.brand} ${m.model}'.trim(),
    );
  }

  void addResin(ResinModel r) => _addLine(
    SalesDetailsModel(
      patient: state.patient?.name,
      idOftalmico: r.id,
      description: r.description,
      design: r.design,
      line: r.line,
      material: r.material,
      technology: r.technology,
      text: r.text,
      quantity: '1',
      price: r.price,
    ),
    (r.description ?? '').isNotEmpty ? r.description! : (r.text ?? '').isNotEmpty ? r.text! : 'Resina',
  );

  /// Agregar o quitar un producto resetea descuento y cuenta (igual que Flutter/Angular).
  void _addLine(SalesDetailsModel item, String label) => state = state.copyWith(
    cart: [...state.cart, CartLine(localId: _nextLocalId++, item: item, label: label)],
    discount: 0,
    account: 0,
  );

  void removeLine(int localId) => state = state.copyWith(
    cart: state.cart.where((l) => l.localId != localId).toList(),
    discount: 0,
    account: 0,
  );

  /// Quita la última unidad agregada de ese armazón / resina.
  void decrementMount(MountModel m) {
    final line = state.cart.lastWhere((l) => l.item.idMount == m.id);
    removeLine(line.localId);
  }

  void decrementResin(ResinModel r) {
    final line = state.cart.lastWhere((l) => !l.isMount && l.item.idOftalmico == r.id);
    removeLine(line.localId);
  }

  // ─── Paso 3: cobro ─────────────────────────────────────────

  void updatePrice(int localId, double price) => state = state.copyWith(
    cart: [for (final l in state.cart) l.localId == localId ? l.withPrice(price < 0 ? 0 : price) : l],
  );

  void setSeller(SellerModel? s) => state = state.copyWith(seller: s);
  void setBranch(String branch) => state = state.copyWith(branch: branch);
  void setDate(DateTime date) => state = state.copyWith(date: date);
  void setDiscount(double amount, String reason) =>
      state = state.copyWith(discount: amount < 0 ? 0 : amount, discountReason: reason);
  void setAccount(double amount) => state = state.copyWith(account: amount < 0 ? 0 : amount);
  void setPaymentMethod(String method) => state = state.copyWith(paymentMethod: method);

  /// Crea la venta en una sola transacción (`create_sale`). Devuelve el error o la venta.
  Future<({String? error, SellSnapshot? snapshot})> confirmSale() async {
    final s = state;
    String? fail(String m) => m;
    if (s.patient == null) return (error: fail('Selecciona un paciente antes de crear la venta.'), snapshot: null);
    if (s.seller == null) return (error: fail('Selecciona un vendedor antes de crear la venta.'), snapshot: null);
    if (s.branch.trim().isEmpty) return (error: fail('Selecciona una sucursal antes de crear la venta.'), snapshot: null);
    if (s.cart.isEmpty) return (error: fail('Agrega al menos un producto antes de crear la venta.'), snapshot: null);
    if (!discountAuthorized) return (error: fail('El descuento necesita la autorización de un supervisor.'), snapshot: null);
    if (s.account > 0 && s.paymentMethod == null) {
      return (error: fail('Selecciona un método de pago para el monto a cuenta.'), snapshot: null);
    }
    if (s.account > s.totalWithDiscount) {
      return (error: fail('El monto a cuenta no puede ser mayor al total con descuento.'), snapshot: null);
    }

    state = state.copyWith(saving: true);
    final d = s.date;
    final draft = SalesModel(
      id: null,
      branch: s.branch,
      date: null,
      patient: s.patient!.name,
      patientId: s.patient!.id,
      authorName: s.seller!.name,
      total: s.total,
      discount: s.discount,
      totalWithDiscount: s.totalWithDiscount,
      account: s.account,
      rest: s.rest,
      folioSale: null,
      updatedDate: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
    );
    final items = [for (final l in s.cart) l.item];
    final result = await ref
        .read(saleRepositoryProvider)
        .createSale(
          sale: draft,
          items: items,
          discountReason: s.discount > 0 && s.discountReason.trim().isNotEmpty ? s.discountReason.trim() : null,
          paymentMethod: s.account > 0 ? s.paymentMethod ?? 'otro' : null,
        );
    return result.fold(
      (f) {
        state = state.copyWith(saving: false);
        return (error: f.message, snapshot: null);
      },
      (sale) {
        state = _initial();
        return (error: null, snapshot: (sale: sale, items: items));
      },
    );
  }
}
