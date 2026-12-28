import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/customer/customer_payment_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/other/debt_warning_banner.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  Future<void> pumpBanner(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child))),
    );
    await tester.pumpAndSettle();
  }

  CustomerPaymentModel buildOldPayment({
    double debtCurrent = 0,
    double pendingOutboundDebt = 0,
    double debtLimit = 100000000,
    String paymentType = "custom_days",
    List<int>? closingDays = const [15, 30],
    int paymentTermDays = 3,
  }) {
    return CustomerPaymentModel(
      cusPaymentId: 1,
      customerId: "KH00000001",
      hasCredit: true,
      debtCurrent: debtCurrent,
      pendingOutboundDebt: pendingOutboundDebt,
      debtLimit: debtLimit,
      paymentType: paymentType,
      closingDays: closingDays,
      paymentTermDays: paymentTermDays,
    );
  }

  group("OrderModel.extractGroupPrefix & JSON parsing", () {
    test("cắt đúng 3 số cuối sau /D và giữ nguyên khi đã là prefix", () {
      expect(OrderModel.extractGroupPrefix("100/26/11/D001"), "100/26/11/D");
      expect(OrderModel.extractGroupPrefix("100/26/11/D999"), "100/26/11/D");
      expect(OrderModel.extractGroupPrefix("100/26/11/D1000"), "100/26/11/D");
      expect(OrderModel.extractGroupPrefix("  100/26/11/D  "), "100/26/11/D");
      expect(OrderModel.extractGroupPrefix("DH001"), "DH");
      expect(OrderModel.extractGroupPrefix(""), "");
    });

    test("parse đầy đủ pendingOutboundDebt, groupTotalPriceVAT, itemCount, minDepositRate", () {
      final payment = CustomerPaymentModel.fromJson({
        "cusPaymentId": 10,
        "customerId": "KH00000001",
        "hasCredit": true,
        "debtCurrent": 80000000,
        "pendingOutboundDebt": 20000000,
        "debtLimit": 100000000,
        "paymentTermDays": 3,
      });
      expect(payment.debtCurrent, 80000000);
      expect(payment.pendingOutboundDebt, 20000000);

      final order = OrderModel.fromJson({
        "orderId": "100/26/12/D001",
        "totalPriceVAT": 20000000,
        "groupTotalPriceVAT": 100000000,
        "approvedDeposit": 30000000,
        "usableDeposit": 20000000,
        "itemCount": 3,
        "minDepositRate": 0.3,
        "hasOverdueDebt": true,
        "maxOverdueDays": 8,
        "totalOverdueAmount": 125000.5,
      });
      expect(order.groupTotalPriceVAT, 100000000);
      expect(order.approvedDeposit, 30000000);
      expect(order.usableDeposit, 20000000);
      expect(order.itemCount, 3);
      expect(order.minDepositRate, 0.3);
      expect(order.hasOverdueDebt, isTrue);
      expect(order.maxOverdueDays, 8);
      expect(order.totalOverdueAmount, 125000.5);

      final customer = CustomerModel.fromJson({
        "customerId": "KH0001",
        "customerName": "KH Test",
        "hasOverdueDebt": true,
        "maxOverdueDays": 4,
        "totalOverdueAmount": 0.2,
      });
      expect(customer.hasOverdueDebt, isTrue);
      expect(customer.maxOverdueDays, 4);
      expect(customer.totalOverdueAmount, 0.2);
    });
  });

  group("DebtWarningBanner - Đủ 7 trạng thái, ưu tiên & giá trị biên", () {
    testWidgets("Trạng thái 1: Trễ hạn thanh toán (ưu tiên #1 cho CẢ khách cũ và khách mới)", (
      tester,
    ) async {
      // 1a. Khách cũ vừa trễ hạn vừa vượt hạn mức -> vẫn ưu tiên hiện Banner 1 kèm Dự kiến vượt HM
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 80000000,
            pendingOutboundDebt: 20000000,
            debtLimit: 100000000,
          ),
          orderPrice: 15000000,
          hasOverdueDebt: true,
        ),
      );

      expect(
        find.text("TRỄ HẠN THANH TOÁN: Không thể duyệt đơn vì đang có PXK quá hạn thanh toán"),
        findsOneWidget,
      );
      expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsNothing);
      expect(find.textContaining("Dự kiến vượt HM: 15,000,000 đ"), findsOneWidget);

      // 1b. Khách MỚI đã cọc >= 30% nhưng đang trễ hạn PXK cũ -> ưu tiên Banner 1 (không bị xanh che)
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: CustomerPaymentModel(
            cusPaymentId: 2,
            customerId: "KH00000002",
            hasCredit: false,
            debtCurrent: 70000000,
            debtLimit: 0,
            paymentTermDays: 0,
          ),
          orderPrice: 20000000,
          groupTotalPriceVAT: 100000000,
          approvedDeposit: 30000000,
          hasOverdueDebt: true,
        ),
      );

      expect(
        find.text("TRỄ HẠN THANH TOÁN: Không thể duyệt đơn vì đang có PXK quá hạn thanh toán"),
        findsOneWidget,
      );
      expect(find.text("KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc 30%"), findsNothing);
      expect(find.textContaining("Nợ hiện tại: 70,000,000 đ"), findsOneWidget);
      expect(find.textContaining("Cọc đơn này: 30,000,000 / 30,000,000 đ (30%)"), findsOneWidget);
    });

    testWidgets(
      "Trạng thái 2: Vượt hạn mức công nợ (case 80tr + 20tr + 15tr, biên = HM vs HM + 1đ, guard khách mới)",
      (tester) async {
        // 2a. 80tr + 20tr pendingOutbound + 15tr = 115tr > 100tr -> Vượt hạn mức
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(
              debtCurrent: 80000000,
              pendingOutboundDebt: 20000000,
              debtLimit: 100000000,
            ),
            orderPrice: 15000000,
            alwaysShow: true,
          ),
        );

        expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsOneWidget);
        expect(find.textContaining("Đơn đã duyệt chưa xuất: 20,000,000 đ"), findsOneWidget);

        // 2b. Biên bằng đúng hạn mức (80tr + 0 + 20tr == 100tr) -> Trong hạn mức (Trạng thái 7)
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(
              debtCurrent: 80000000,
              pendingOutboundDebt: 0,
              debtLimit: 100000000,
            ),
            orderPrice: 20000000,
            alwaysShow: true,
          ),
        );

        expect(find.text("THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép"), findsOneWidget);
        expect(find.textContaining("Còn khả dụng: 0 đ"), findsOneWidget);

        // 2c. Biên vượt +1đ (80tr + 0 + 20,000,001 == 100,000,001) -> Vượt hạn mức
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(
              debtCurrent: 80000000,
              pendingOutboundDebt: 0,
              debtLimit: 100000000,
            ),
            orderPrice: 20000001,
            alwaysShow: false,
          ),
        );

        expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsOneWidget);

        // 2d. Guard !isNewCustomer: khách mới (hasCredit=false) dù debtLimit>0 cũ vẫn dùng rule cọc
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: CustomerPaymentModel(
              cusPaymentId: 3,
              customerId: "KH00000003",
              hasCredit: false,
              debtCurrent: 90000000,
              debtLimit: 50000000,
              paymentTermDays: 0,
            ),
            orderPrice: 20000000,
            groupTotalPriceVAT: 100000000,
            approvedDeposit: 30000000,
          ),
        );

        expect(find.text("KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc 30%"), findsOneWidget);
        expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsNothing);
      },
    );

    testWidgets("Trạng thái 3 & 4: Khách mới thiếu cọc (< 30%) vs đủ cọc (>= 30% tổng đơn)", (
      tester,
    ) async {
      // 3a. Chưa có cọc (0đ)
      await pumpBanner(
        tester,
        const DebtWarningBanner(
          payment: null,
          orderPrice: 20000000,
          groupTotalPriceVAT: 100000000,
          approvedDeposit: 0,
        ),
      );
      expect(find.text("KHÁCH HÀNG MỚI: Cần duyệt tiền cọc trước khi duyệt đơn"), findsOneWidget);

      // 3b. Biên dưới -1đ (29,999,999 / 30,000,000) -> vẫn thiếu cọc
      await pumpBanner(
        tester,
        const DebtWarningBanner(
          payment: null,
          orderPrice: 20000000,
          groupTotalPriceVAT: 100000000,
          approvedDeposit: 29999999,
        ),
      );
      expect(find.text("KHÁCH HÀNG MỚI: Cần duyệt tiền cọc trước khi duyệt đơn"), findsOneWidget);

      // 4a. Biên đúng 30% tổng đơn (30,000,000 / 100,000,000) -> đủ cọc
      await pumpBanner(
        tester,
        const DebtWarningBanner(
          payment: null,
          orderPrice: 20000000,
          groupTotalPriceVAT: 100000000,
          approvedDeposit: 30000000,
        ),
      );
      expect(find.text("KHÁCH HÀNG MỚI: Đã đủ điều kiện cọc 30%"), findsOneWidget);

      // 4b. Tỷ lệ cọc động minDepositRate = 0.4 (40%) -> 35tr vẫn thiếu
      await pumpBanner(
        tester,
        const DebtWarningBanner(
          payment: null,
          orderPrice: 20000000,
          groupTotalPriceVAT: 100000000,
          approvedDeposit: 35000000,
          minDepositRate: 0.4,
        ),
      );
      expect(find.text("KHÁCH HÀNG MỚI: Cần duyệt tiền cọc trước khi duyệt đơn"), findsOneWidget);
      expect(find.textContaining("Yêu cầu tối thiểu 40%"), findsOneWidget);
    });

    testWidgets("Trạng thái 5: Khách mới chưa truyền orderPrice (ẩn mặc định, hiện khi alwaysShow)", (
      tester,
    ) async {
      await pumpBanner(tester, const DebtWarningBanner(payment: null));
      expect(find.text("KHÁCH HÀNG MỚI: Chưa cấu hình công nợ"), findsNothing);

      await pumpBanner(tester, const DebtWarningBanner(payment: null, alwaysShow: true));
      expect(find.text("KHÁCH HÀNG MỚI: Chưa cấu hình công nợ"), findsOneWidget);
    });

    testWidgets("Trạng thái 6: Khách cũ không giới hạn hạn mức (debtLimit == 0)", (tester) async {
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(debtCurrent: 10000000, pendingOutboundDebt: 5000000, debtLimit: 0),
          orderPrice: 20000000,
          alwaysShow: false,
        ),
      );
      expect(find.text("THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức công nợ"), findsNothing);

      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(debtCurrent: 10000000, pendingOutboundDebt: 5000000, debtLimit: 0),
          orderPrice: 20000000,
          alwaysShow: true,
        ),
      );
      expect(find.text("THÔNG TIN CÔNG NỢ: Không giới hạn hạn mức công nợ"), findsOneWidget);
      expect(find.textContaining("Đơn đã duyệt chưa xuất: 5,000,000 đ"), findsOneWidget);
    });

    testWidgets("Trạng thái 7: Khách cũ trong hạn mức (ẩn khi alwaysShow=false, hiện khi alwaysShow=true)", (
      tester,
    ) async {
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 20000000,
            pendingOutboundDebt: 10000000,
            debtLimit: 100000000,
          ),
          orderPrice: 20000000,
          alwaysShow: false,
        ),
      );
      expect(find.text("THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép"), findsNothing);

      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 20000000,
            pendingOutboundDebt: 10000000,
            debtLimit: 100000000,
          ),
          orderPrice: 20000000,
          alwaysShow: true,
        ),
      );
      expect(find.text("THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép"), findsOneWidget);
      expect(find.textContaining("Còn khả dụng: 50,000,000 đ"), findsOneWidget);
    });

    testWidgets("Ưu tiên cao nhất: Khách hàng bị khóa quyền bán (isAllowedToSell=false)", (
      tester,
    ) async {
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: CustomerPaymentModel(
            cusPaymentId: 4,
            customerId: "KH00000004",
            hasCredit: false,
            isAllowedToSell: false,
            reason: "Nợ xấu quá hạn",
            paymentTermDays: 0,
          ),
          hasOverdueDebt: true,
          alwaysShow: true,
        ),
      );

      expect(
        find.text("KHÔNG ĐƯỢC PHÉP BÁN: Khách hàng đang bị tạm ngưng giao dịch"),
        findsOneWidget,
      );
      expect(find.textContaining("Lý do: Nợ xấu quá hạn"), findsOneWidget);
      expect(
        find.text("TRỄ HẠN THANH TOÁN: Không thể duyệt đơn vì đang có PXK quá hạn thanh toán"),
        findsNothing,
      );
    });

    testWidgets("Khách có hạn mức cọc tiền đơn hàng: 100%, >= 30% trong HM, < 30% bị chặn, vượt sẵn HM + cọc 100%", (
      tester,
    ) async {
      // Case trong ảnh: 29,667,762 / 30,000,000 + đơn 5,360,472 cọc 100% -> Banner xanh lá ĐÃ CỌC 100%
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 0,
            pendingOutboundDebt: 29667762,
            debtLimit: 30000000,
          ),
          orderPrice: 5360472,
          groupTotalPriceVAT: 5360472,
          approvedDeposit: 5360472,
          usableDeposit: 5360472,
          alwaysShow: true,
        ),
      );
      expect(find.text("ĐÃ CỌC 100% ĐƠN HÀNG: Không phát sinh công nợ mới"), findsOneWidget);
      expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsNothing);

      // Đang vượt sẵn HM (32tr/30tr) + cọc 100% đơn 5tr -> cho duyệt riêng đơn này
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 32000000,
            pendingOutboundDebt: 0,
            debtLimit: 30000000,
          ),
          orderPrice: 5000000,
          groupTotalPriceVAT: 5000000,
          approvedDeposit: 5000000,
          usableDeposit: 5000000,
          alwaysShow: true,
        ),
      );
      expect(find.text("ĐÃ CỌC 100% ĐƠN HÀNG: Không phát sinh công nợ mới"), findsOneWidget);
      expect(
        find.textContaining("Đang vượt HM cũ — chỉ cho phép duyệt riêng đơn đã cọc 100% này"),
        findsOneWidget,
      );

      // Cọc 95% (5,100,000 >= 30%) -> Trong hạn mức cho phép kèm thông tin trừ cọc
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 0,
            pendingOutboundDebt: 29667762,
            debtLimit: 30000000,
          ),
          orderPrice: 5360472,
          groupTotalPriceVAT: 5360472,
          approvedDeposit: 5100000,
          usableDeposit: 5100000,
          alwaysShow: true,
        ),
      );
      expect(find.text("THÔNG TIN CÔNG NỢ: Trong hạn mức cho phép"), findsOneWidget);
      expect(find.textContaining("Cọc 5,100,000 đ = 260,472 đ"), findsOneWidget);

      // Cọc < 30% (1,200,000 / 5,000,000 = 24%) -> không trừ cọc, vẫn báo vượt hạn mức
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 26000000,
            pendingOutboundDebt: 0,
            debtLimit: 30000000,
          ),
          orderPrice: 5000000,
          groupTotalPriceVAT: 5000000,
          approvedDeposit: 1200000,
          usableDeposit: 1200000,
          alwaysShow: true,
        ),
      );
      expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsOneWidget);
      expect(find.textContaining("chưa đạt tối thiểu 30%"), findsOneWidget);

      // Mã con thứ 2 cùng nhóm đã dùng hết cọc khả dụng (approvedDeposit = 5tr, usableDeposit = 0) -> vẫn báo vượt HM
      await pumpBanner(
        tester,
        DebtWarningBanner(
          payment: buildOldPayment(
            debtCurrent: 32000000,
            pendingOutboundDebt: 0,
            debtLimit: 30000000,
          ),
          orderPrice: 5000000,
          groupTotalPriceVAT: 10000000,
          approvedDeposit: 5000000,
          usableDeposit: 0,
          alwaysShow: true,
        ),
      );
      expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsOneWidget);
    });

    testWidgets(
      "Phân cấp PXK quá hạn theo độ ưu tiên: > 5 ngày (kể cả 0.2đ), <= 5 ngày & > 50k, <= 5 ngày & <= 50k",
      (tester) async {
        // 1. Ưu tiên ngày quá hạn: Quá hạn 12 ngày (> 5 ngày) dù chỉ còn nợ 0.2đ -> Banner Đỏ chặn
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(debtCurrent: 1, debtLimit: 100000000),
            orderPrice: 10000000,
            hasOverdueDebt: true,
            maxOverdueDays: 12,
            totalOverdueAmount: 0.2,
            alwaysShow: true,
          ),
        );
        expect(
          find.text(
            "TRỄ HẠN THANH TOÁN (Quá hạn: 12 ngày): Quá hạn > 5 ngày - Cần gửi Admin duyệt",
          ),
          findsOneWidget,
        );
        expect(find.textContaining("Nợ hiện tại: 1 / 100,000,000 đ"), findsOneWidget);

        // 2. Quá hạn <= 5 ngày (3 ngày) nhưng tổng tiền quá hạn > 50,000đ (50,001đ) -> Banner Đỏ chặn
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(debtCurrent: 50001, debtLimit: 100000000),
            orderPrice: 10000000,
            hasOverdueDebt: true,
            maxOverdueDays: 3,
            totalOverdueAmount: 50001,
            alwaysShow: true,
          ),
        );
        expect(
          find.text(
            "TRỄ HẠN THANH TOÁN (Quá hạn: 3 ngày): Tổng nợ quá hạn > 50,000 đ - Cần gửi Admin duyệt",
          ),
          findsOneWidget,
        );
        expect(find.textContaining("Nợ hiện tại: 50,001 / 100,000,000 đ"), findsOneWidget);

        // 3. Quá hạn <= 5 ngày (biên 5 ngày) và tổng tiền quá hạn <= 50,000đ (biên 50,000đ) -> Banner Vàng cảnh báo
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(debtCurrent: 50000, debtLimit: 100000000),
            orderPrice: 10000000,
            hasOverdueDebt: true,
            maxOverdueDays: 5,
            totalOverdueAmount: 50000,
            alwaysShow: true,
          ),
        );
        expect(
          find.text("CẢNH BÁO TRỄ HẠN (Quá hạn: 5 ngày): Quá hạn ≤ 5 ngày & sai số ≤ 50,000 đ"),
          findsOneWidget,
        );
        expect(find.textContaining("Nợ hiện tại: 50,000 / 100,000,000 đ"), findsOneWidget);

        // 4. Quá hạn trong ngưỡng (2 ngày, 10,000đ) nhưng đơn đồng thời Vượt hạn mức -> ưu tiên hiện Banner Vượt HM
        await pumpBanner(
          tester,
          DebtWarningBanner(
            payment: buildOldPayment(debtCurrent: 95000000, debtLimit: 100000000),
            orderPrice: 10000000,
            hasOverdueDebt: true,
            maxOverdueDays: 2,
            totalOverdueAmount: 10000,
            alwaysShow: true,
          ),
        );
        expect(find.text("VƯỢT HẠN MỨC CÔNG NỢ: Tổng nợ vượt hạn mức được cấp"), findsOneWidget);
        expect(find.textContaining("Nợ hiện tại: 95,000,000 đ"), findsOneWidget);
      },
    );
  });
}
