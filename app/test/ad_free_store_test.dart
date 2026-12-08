import 'dart:async';

import 'package:calendar_check/core/ad_free.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

typedef _Emit = void Function(StreamController<List<PurchaseDetails>> stream);

/// Play de mentira: responde a la compra y a la restauración con los eventos
/// que cada prueba indique, igual que lo hace el plugin real.
class _FakeIap implements InAppPurchase {
  _FakeIap({this.onBuy, this.onRestore});

  final _Emit? onBuy;
  final _Emit? onRestore;
  final _controller = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String>[];
  int restores = 0;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          ProductDetails(
            id: removeAdsProductId,
            title: 'Quitar anuncios',
            description: 'Quita los anuncios',
            price: r'MX$49.00',
            rawPrice: 49,
            currencyCode: 'MXN',
          ),
        ],
        notFoundIDs: const [],
      );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    // Play contesta después de abrir su hoja de pago.
    Timer.run(() => onBuy?.call(_controller));
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restores++;
    Timer.run(() => onRestore?.call(_controller));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseDetails _event({
  String product = removeAdsProductId,
  required PurchaseStatus status,
  String token = 'tok-1',
  String? errorMessage,
  bool pendingComplete = false,
}) {
  final event = PurchaseDetails(
    purchaseID: product.isEmpty ? '' : 'GPA.1',
    productID: product,
    status: status,
    transactionDate: null,
    verificationData: PurchaseVerificationData(
      localVerificationData: token,
      serverVerificationData: token,
      source: 'google_play',
    ),
  )..pendingCompletePurchase = pendingComplete;
  if (errorMessage != null) {
    event.error = IAPError(
      source: 'google_play',
      code: 'purchase_error',
      message: errorMessage,
      details: '',
    );
  }
  return event;
}

/// Un buy() que se queda esperando fallaría aquí en 3 s en vez de los 5 minutos
/// reales: justo el congelamiento que se corrigió.
Future<PurchaseResult> _buy(_FakeIap iap) =>
    PlayAdFreeStore(iap).buy().timeout(const Duration(seconds: 3));

void main() {
  test('compra normal: devuelve el token y confirma la compra', () async {
    final iap = _FakeIap(
      onBuy: (s) => s.add([
        _event(status: PurchaseStatus.purchased, pendingComplete: true),
      ]),
    );

    final result = await _buy(iap);

    expect(result.outcome, PurchaseOutcome.purchased);
    expect(result.token, 'tok-1');
    expect(iap.completed, [removeAdsProductId]);
  });

  test(
    'cancelar la compra termina en seguida (no se queda esperando)',
    () async {
      final iap = _FakeIap(
        onBuy: (s) =>
            s.add([_event(product: '', status: PurchaseStatus.canceled)]),
      );

      final result = await _buy(iap);

      expect(result.outcome, PurchaseOutcome.cancelled);
    },
  );

  test('un error de Play sin producto termina en seguida como fallo', () async {
    final iap = _FakeIap(
      onBuy: (s) => s.add([
        _event(
          product: '',
          status: PurchaseStatus.error,
          errorMessage: 'BillingResponse.error',
        ),
      ]),
    );

    final result = await _buy(iap);

    expect(result.outcome, PurchaseOutcome.failed);
    expect(iap.restores, 0);
  });

  test(
    'si ya la había comprado, recupera la compra en vez de fallar',
    () async {
      final iap = _FakeIap(
        onBuy: (s) => s.add([
          _event(
            product: '',
            status: PurchaseStatus.error,
            errorMessage: 'BillingResponse.itemAlreadyOwned',
          ),
        ]),
        onRestore: (s) => s.add([
          _event(status: PurchaseStatus.restored, token: 'tok-restaurado'),
        ]),
      );

      final result = await _buy(iap);

      expect(result.outcome, PurchaseOutcome.purchased);
      expect(result.token, 'tok-restaurado');
      expect(iap.restores, 1);
    },
  );

  test(
    'ya comprada pero sin nada que restaurar: falla sin congelarse',
    () async {
      final iap = _FakeIap(
        onBuy: (s) => s.add([
          _event(
            product: '',
            status: PurchaseStatus.error,
            errorMessage: 'BillingResponse.itemAlreadyOwned',
          ),
        ]),
        onRestore: (s) => s.add([
          _event(product: '', status: PurchaseStatus.error, errorMessage: 'x'),
        ]),
      );

      final result = await _buy(iap);

      expect(result.outcome, PurchaseOutcome.failed);
      expect(iap.restores, 1);
    },
  );

  test('ignora eventos de otros productos y espera el nuestro', () async {
    final iap = _FakeIap(
      onBuy: (s) {
        s.add([_event(product: 'otro', status: PurchaseStatus.purchased)]);
        Timer.run(
          () => s.add([_event(status: PurchaseStatus.purchased, token: 'ok')]),
        );
      },
    );

    final result = await _buy(iap);

    expect(result.outcome, PurchaseOutcome.purchased);
    expect(result.token, 'ok');
  });
}
