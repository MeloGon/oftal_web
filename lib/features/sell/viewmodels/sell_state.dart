import 'package:oftal_web/shared/models/shared_models.dart';

enum CatalogOption { resin, mount }

/// Una línea del carrito: el producto, con el precio editable. Cada "Agregar" es una
/// unidad (dos clics del mismo armazón son dos líneas).
class CartLine {
  const CartLine({required this.localId, required this.item, required this.label});
  final int localId;
  final SalesDetailsModel item;
  final String label;

  bool get isMount => item.idMount != null && item.idMount!.isNotEmpty;
  double get price => (isMount ? item.mountPrice : item.price) ?? 0;

  CartLine withPrice(double p) => CartLine(
    localId: localId,
    label: label,
    item: isMount ? item.copyWith(mountPrice: p) : item.copyWith(price: p),
  );
}

/// Estado de Vender (= `SellState` de Angular).
class SellState {
  const SellState({
    this.patient,
    this.patients = const [],
    this.searchingPatients = false,
    this.patientsSearched = false,
    this.patientsError,
    this.sellers = const [],
    this.seller,
    this.branch = '',
    required this.date,
    this.reviews = const [],
    this.catalogOption = CatalogOption.mount,
    this.catalogBranch,
    this.catalogQuery = '',
    this.catalogSearched = false,
    this.catalogPage = 1,
    this.catalogTotal = 0,
    this.mounts = const [],
    this.resins = const [],
    this.searchingCatalog = false,
    this.catalogError,
    this.cart = const [],
    this.discount = 0,
    this.discountReason = '',
    this.authorizedDiscount = 0,
    this.account = 0,
    this.paymentMethod,
    this.saving = false,
  });

  final PatientModel? patient;
  final List<PatientModel> patients;
  final bool searchingPatients;
  final bool patientsSearched;
  final String? patientsError;
  final List<SellerModel> sellers;
  final SellerModel? seller;
  final String branch;
  final DateTime date;
  /// Medidas del paciente, de la más reciente a la más antigua.
  final List<ReviewModel> reviews;
  final CatalogOption catalogOption;
  /// Filtro del catálogo de armazones; no es la sucursal de la venta.
  final String? catalogBranch;
  final String catalogQuery;
  final bool catalogSearched;
  final int catalogPage;
  final int catalogTotal;
  final List<MountModel> mounts;
  final List<ResinModel> resins;
  final bool searchingCatalog;
  final String? catalogError;
  final List<CartLine> cart;
  final double discount;
  final String discountReason;
  /// Hasta cuánto descuento autorizó un supervisor (0 = nada todavía).
  final double authorizedDiscount;
  final double account;
  final String? paymentMethod;
  final bool saving;

  /// La graduación que se usará: la más reciente.
  ReviewModel? get selectedReview => reviews.isEmpty ? null : reviews.first;
  double get total => cart.fold(0, (s, l) => s + l.price);
  double get totalWithDiscount => (total - discount).clamp(0, double.infinity);
  double get rest => (totalWithDiscount - account).clamp(0, double.infinity);

  SellState copyWith({
    PatientModel? patient,
    List<PatientModel>? patients,
    bool? searchingPatients,
    bool? patientsSearched,
    String? patientsError,
    bool clearPatientsError = false,
    List<SellerModel>? sellers,
    SellerModel? seller,
    String? branch,
    DateTime? date,
    List<ReviewModel>? reviews,
    CatalogOption? catalogOption,
    String? catalogBranch,
    bool clearCatalogBranch = false,
    String? catalogQuery,
    bool? catalogSearched,
    int? catalogPage,
    int? catalogTotal,
    List<MountModel>? mounts,
    List<ResinModel>? resins,
    bool? searchingCatalog,
    String? catalogError,
    bool clearCatalogError = false,
    List<CartLine>? cart,
    double? discount,
    String? discountReason,
    double? authorizedDiscount,
    double? account,
    String? paymentMethod,
    bool? saving,
  }) => SellState(
    patient: patient ?? this.patient,
    patients: patients ?? this.patients,
    searchingPatients: searchingPatients ?? this.searchingPatients,
    patientsSearched: patientsSearched ?? this.patientsSearched,
    patientsError: clearPatientsError ? null : patientsError ?? this.patientsError,
    sellers: sellers ?? this.sellers,
    seller: seller ?? this.seller,
    branch: branch ?? this.branch,
    date: date ?? this.date,
    reviews: reviews ?? this.reviews,
    catalogOption: catalogOption ?? this.catalogOption,
    catalogBranch: clearCatalogBranch ? null : catalogBranch ?? this.catalogBranch,
    catalogQuery: catalogQuery ?? this.catalogQuery,
    catalogSearched: catalogSearched ?? this.catalogSearched,
    catalogPage: catalogPage ?? this.catalogPage,
    catalogTotal: catalogTotal ?? this.catalogTotal,
    mounts: mounts ?? this.mounts,
    resins: resins ?? this.resins,
    searchingCatalog: searchingCatalog ?? this.searchingCatalog,
    catalogError: clearCatalogError ? null : catalogError ?? this.catalogError,
    cart: cart ?? this.cart,
    discount: discount ?? this.discount,
    discountReason: discountReason ?? this.discountReason,
    authorizedDiscount: authorizedDiscount ?? this.authorizedDiscount,
    account: account ?? this.account,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    saving: saving ?? this.saving,
  );
}
