import "package:dongtam/data/models/warehouse/outbound/outbound_history_model.dart";
import "package:dongtam/presentation/components/dialog/debt/dialog_outbound_allocation.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

OutboundHistoryModel _makeOutbound() {
  return OutboundHistoryModel(
    outboundId: 501,
    dateOutbound: DateTime(2026, 12, 22),
    outboundSlipCode: "XKBH26120531",
    totalPriceOrder: 24656400,
    totalPriceVAT: 0,
    totalPricePayment: 24656400,
    totalOutboundQty: 100,
    paidAmount: 10000000,
    remainingAmount: 14656400,
    outboundBy: "Tester",
    status: OutboundHistoryModel.statusPartial,
    writeOffAmount: 0,
    customerId: "KH001",
  );
}

void main() {
  testWidgets("ConfirmReversePaymentDialog validate lý do rỗng và submit/hủy không lỗi dispose", (
    tester,
  ) async {
    String? returnedReason;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  returnedReason = await showDialog<String>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => ConfirmReversePaymentDialog(outbound: _makeOutbound()),
                  );
                },
                child: const Text("Mở dialog"),
              );
            },
          ),
        ),
      ),
    );

    // 1. Mở dialog và thử bấm Xác nhận khi rỗng -> chặn validate
    await tester.tap(find.text("Mở dialog"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Xác nhận hoàn"));
    await tester.pump();
    expect(find.text("Vui lòng nhập lý do hoàn thanh toán"), findsOneWidget);

    // 2. Nhập lý do có khoảng trắng đầu cuối -> bấm Xác nhận hoàn -> đóng hết animation không lỗi dispose
    await tester.enterText(find.byType(TextFormField), "  Import nhầm phiếu  ");
    await tester.tap(find.text("Xác nhận hoàn"));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(returnedReason, "Import nhầm phiếu");
    expect(find.byType(ConfirmReversePaymentDialog), findsNothing);

    // 3. Mở lại dialog và bấm Hủy -> đóng an toàn không lỗi dispose
    returnedReason = null;
    await tester.tap(find.text("Mở dialog"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Hủy"));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(returnedReason, isNull);
  });
}
