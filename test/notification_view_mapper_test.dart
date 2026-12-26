import "package:dongtam/constant/notification_type.dart";
import "package:dongtam/data/models/notification/notification_model.dart";
import "package:dongtam/presentation/components/dialog/other/notification_card.dart";
import "package:dongtam/presentation/components/dialog/other/notification_view_mapper.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:intl/intl.dart";

NotificationModel buildNotif({
  int notificationId = 1,
  String title = "Thông báo test",
  required String type,
  String senderName = "Nguyễn Văn A",
  Map<String, dynamic> payload = const {},
  DateTime? createdAt,
  bool isRead = false,
}) {
  return NotificationModel(
    notificationId: notificationId,
    title: title,
    type: type,
    targetType: "user",
    senderId: 10,
    senderName: senderName,
    senderDept: "Sale",
    payload: payload,
    createdAt: createdAt,
    isRead: isRead,
    userNotifyId: 100,
  );
}

void main() {
  group("NotificationViewMapper - Action mapping", () {
    test("orderChangeDate và orderCancel xử lý pending, non-pending và response", () {
      for (final type in [
        NotificationType.orderChangeDate.value,
        NotificationType.orderCancel.value,
      ]) {
        // Pending + REQUEST -> approveReject
        final reqPending = NotificationViewMapper.map(
          buildNotif(type: type, payload: {"status": "pending", "action": "REQUEST"}),
        );
        expect(reqPending.action.kind, NotificationActionKind.approveReject);
        expect(reqPending.action.type, "planning");
        expect(reqPending.canQuickConfirm, isFalse);

        // Pending không có action -> approveReject
        final noActionPending = NotificationViewMapper.map(
          buildNotif(type: type, payload: {"status": "pending"}),
        );
        expect(noActionPending.action.kind, NotificationActionKind.approveReject);
        expect(noActionPending.action.type, "planning");
        expect(noActionPending.canQuickConfirm, isFalse);

        // Non-pending + REQUEST -> none
        for (final st in ["confirmed", "approved", "rejected"]) {
          final res = NotificationViewMapper.map(
            buildNotif(type: type, payload: {"status": st, "action": "REQUEST"}),
          );
          expect(res.action.kind, NotificationActionKind.none);
          expect(res.canQuickConfirm, isFalse);
        }

        // RESPONSE + approved -> confirm "Đã chấp nhận"
        final respApproved = NotificationViewMapper.map(
          buildNotif(type: type, payload: {"status": "approved", "action": "RESPONSE"}),
        );
        expect(respApproved.action.kind, NotificationActionKind.confirm);
        expect(respApproved.action.action, "CONFIRM");
        expect(respApproved.action.type, "order");
        expect(respApproved.action.status?.label, "Đã chấp nhận");
        expect(respApproved.action.status?.color, Colors.green);
        expect(respApproved.action.buttonColor, Colors.green.shade500);
        expect(respApproved.canQuickConfirm, isTrue);

        // RESPONSE + rejected -> confirm "Bị từ chối"
        final respRejected = NotificationViewMapper.map(
          buildNotif(type: type, payload: {"status": "rejected", "action": "RESPONSE"}),
        );
        expect(respRejected.action.kind, NotificationActionKind.confirm);
        expect(respRejected.action.type, "order");
        expect(respRejected.action.status?.label, "Bị từ chối");
        expect(respRejected.action.status?.color, Colors.red);
        expect(respRejected.action.buttonColor, Colors.green.shade600);
        expect(respRejected.canQuickConfirm, isTrue);

        // RESPONSE + status null -> none
        final respNoStatus = NotificationViewMapper.map(
          buildNotif(type: type, payload: {"action": "RESPONSE"}),
        );
        expect(respNoStatus.action.kind, NotificationActionKind.none);
        expect(respNoStatus.canQuickConfirm, isFalse);
      }
    });

    test("orderConfirm, orderUpdate, orderReject (cả chữ thường & ưu tiên status approved)", () {
      for (final rawType in ["order_confirm", "order_update"]) {
        final resp = NotificationViewMapper.map(
          buildNotif(type: rawType, payload: {"action": "RESPONSE"}),
        );
        expect(resp.action.kind, NotificationActionKind.confirm);
        expect(resp.action.type, "order");
        expect(resp.action.status?.label, "Đã chấp nhận");
        expect(resp.action.buttonColor, Colors.green.shade500);

        final nonResp = NotificationViewMapper.map(
          buildNotif(type: rawType, payload: {"status": "pending", "action": "REQUEST"}),
        );
        expect(nonResp.action.kind, NotificationActionKind.none);
      }

      // order_reject + RESPONSE với pending / rejected / thiếu status -> Bị từ chối
      for (final payload in [
        {"action": "RESPONSE", "status": "pending"},
        {"action": "RESPONSE", "status": "rejected"},
        {"action": "RESPONSE"},
      ]) {
        final rejected = NotificationViewMapper.map(
          buildNotif(type: "order_reject", payload: payload),
        );
        expect(rejected.action.kind, NotificationActionKind.confirm);
        expect(rejected.action.type, "order");
        expect(rejected.action.status?.label, "Bị từ chối");
        expect(rejected.action.status?.color, Colors.red);
        expect(rejected.action.buttonColor, Colors.green.shade600);
      }

      // orderReject + RESPONSE + approved -> giữ ưu tiên cũ "Đã chấp nhận"
      final rejectApproved = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderReject.value,
          payload: {"action": "RESPONSE", "status": "approved"},
        ),
      );
      expect(rejectApproved.action.status?.label, "Đã chấp nhận");
      expect(rejectApproved.action.buttonColor, Colors.green.shade500);

      // orderReject + !isResponse + pending -> none
      final rejectNonResp = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderReject.value,
          payload: {"status": "pending"},
        ),
      );
      expect(rejectNonResp.action.kind, NotificationActionKind.none);
    });

    test("inspectionRequest & inspectionRemind (kể cả chữ thường)", () {
      for (final rawType in ["inspection_request", NotificationType.inspectionRemind.value]) {
        final view = NotificationViewMapper.map(buildNotif(type: rawType));
        expect(view.action.kind, NotificationActionKind.confirm);
        expect(view.action.action, "receive");
        expect(view.action.type, "inspection");
        expect(view.action.status, isNull);
        expect(view.action.buttonColor, kNotificationGreenBtn);
        expect(view.canQuickConfirm, isTrue);
      }
    });

    test("Nhóm debtDeduction* & orderDeposit* (đủ 8 loại)", () {
      for (final type in [
        NotificationType.debtDeductionRequest.value,
        NotificationType.debtDeductionResubmitted.value,
        NotificationType.orderDepositRequest.value,
      ]) {
        final view = NotificationViewMapper.map(buildNotif(type: type));
        expect(view.action.kind, NotificationActionKind.confirm);
        expect(view.action.action, "CONFIRM");
        expect(view.action.type, "debt_deduction");
        expect(view.action.status, isNull);
        expect(view.action.buttonColor, kNotificationGreenBtn);
      }

      final depositApproved = NotificationViewMapper.map(
        buildNotif(type: NotificationType.orderDepositApproved.value),
      );
      expect(depositApproved.action.status?.label, "Đã duyệt tiền cọc");
      expect(depositApproved.action.status?.color, Colors.green);
      expect(depositApproved.action.type, "debt_deduction");

      final debtApproved = NotificationViewMapper.map(
        buildNotif(type: NotificationType.debtDeductionApproved.value),
      );
      expect(debtApproved.action.status?.label, "Đã duyệt cấn trừ");
      expect(debtApproved.action.status?.color, Colors.green);

      final depositCancelled = NotificationViewMapper.map(
        buildNotif(type: NotificationType.orderDepositCancelled.value),
      );
      expect(depositCancelled.action.status?.label, "Đã hủy phiếu");
      expect(depositCancelled.action.status?.color, Colors.red);

      for (final type in [
        NotificationType.debtDeductionRejected.value,
        NotificationType.orderDepositRejected.value,
      ]) {
        final rejected = NotificationViewMapper.map(buildNotif(type: type));
        expect(rejected.action.status?.label, "Bị từ chối");
        expect(rejected.action.status?.color, Colors.red);
      }
    });

    test("Nhóm creditLimit* (đủ 5 loại)", () {
      for (final type in [
        NotificationType.creditLimitRequest.value,
        NotificationType.creditLimitResubmitted.value,
      ]) {
        final view = NotificationViewMapper.map(buildNotif(type: type));
        expect(view.action.kind, NotificationActionKind.confirm);
        expect(view.action.type, "credit_limit");
        expect(view.action.status, isNull);
        expect(view.action.buttonColor, kNotificationGreenBtn);
      }

      final approved = NotificationViewMapper.map(
        buildNotif(type: NotificationType.creditLimitApproved.value),
      );
      expect(approved.action.status?.label, "Đã duyệt công nợ");
      expect(approved.action.status?.color, Colors.green);

      final rejected = NotificationViewMapper.map(
        buildNotif(type: NotificationType.creditLimitRejected.value),
      );
      expect(rejected.action.status?.label, "Bị từ chối");
      expect(rejected.action.status?.color, Colors.red);

      final escalatedResp = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.creditLimitEscalated.value,
          payload: {"action": "RESPONSE"},
        ),
      );
      expect(escalatedResp.action.status?.label, "Chờ Admin duyệt");
      expect(escalatedResp.action.status?.color, Colors.amber);
      expect(escalatedResp.action.buttonColor, Colors.green.shade600);

      final escalatedReq = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.creditLimitEscalated.value,
          payload: {"action": "REQUEST"},
        ),
      );
      expect(escalatedReq.action.kind, NotificationActionKind.confirm);
      expect(escalatedReq.action.status, isNull);
      expect(escalatedReq.action.buttonColor, kNotificationGreenBtn);
    });

    test("orderEscalateAdmin & nhóm orderDeliveryConfirm*", () {
      final escalate = NotificationViewMapper.map(
        buildNotif(type: NotificationType.orderEscalateAdmin.value),
      );
      expect(escalate.action.kind, NotificationActionKind.confirm);
      expect(escalate.action.type, "order");
      expect(escalate.action.status?.label, "Chờ Admin duyệt vượt HM");
      expect(escalate.action.status?.color, Colors.amber);

      for (final notif in [
        buildNotif(type: "order_delivery_confirm_request"),
        buildNotif(
          type: NotificationType.orderDeliveryConfirmRequest.value,
          payload: {"action": "RESPONSE", "status": "approved"},
        ),
      ]) {
        final nav = NotificationViewMapper.map(notif);
        expect(nav.action.kind, NotificationActionKind.navigateToPlanning);
        expect(nav.canQuickConfirm, isFalse);
        expect(NotificationViewMapper.canQuickConfirm(notif), isFalse);
      }

      final deliveryApproved = NotificationViewMapper.map(
        buildNotif(type: NotificationType.orderDeliveryConfirmApproved.value),
      );
      expect(deliveryApproved.action.kind, NotificationActionKind.confirm);
      expect(deliveryApproved.action.type, "order");
      expect(deliveryApproved.action.status?.label, "Đã xác nhận ngày giao");
      expect(deliveryApproved.action.status?.color, Colors.green);

      final deliveryRejected = NotificationViewMapper.map(
        buildNotif(type: NotificationType.orderDeliveryConfirmRejected.value),
      );
      expect(deliveryRejected.action.kind, NotificationActionKind.confirm);
      expect(deliveryRejected.action.type, "order");
      expect(deliveryRejected.action.status?.label, "Bị từ chối ngày giao");
      expect(deliveryRejected.action.status?.color, Colors.red);
    });
  });

  group("NotificationViewMapper - Edge cases & payload parsing", () {
    test("unknown không rơi vào approveReject khi pending, nhưng vẫn map RESPONSE", () {
      final pendingUnknown = buildNotif(
        type: "SOME_NEW_TYPE",
        payload: {"status": "pending", "action": "REQUEST"},
      );
      final mappedPending = NotificationViewMapper.map(pendingUnknown);
      expect(mappedPending.action.kind, NotificationActionKind.none);
      expect(mappedPending.canQuickConfirm, isFalse);
      expect(NotificationViewMapper.canQuickConfirm(pendingUnknown), isFalse);

      final approvedUnknown = NotificationViewMapper.map(
        buildNotif(
          type: "SOME_NEW_TYPE",
          payload: {"status": "approved", "action": "RESPONSE"},
        ),
      );
      expect(approvedUnknown.action.kind, NotificationActionKind.confirm);
      expect(approvedUnknown.action.status?.label, "Đã chấp nhận");

      final rejectedUnknown = NotificationViewMapper.map(
        buildNotif(
          type: "SOME_NEW_TYPE",
          payload: {"status": "rejected", "action": "RESPONSE"},
        ),
      );
      expect(rejectedUnknown.action.kind, NotificationActionKind.confirm);
      expect(rejectedUnknown.action.status?.label, "Bị từ chối");
    });

    test("canQuickConfirm(notif) khớp tuyệt đối với map(notif).canQuickConfirm theo isRead", () {
      final readNotif = buildNotif(
        type: NotificationType.orderDepositApproved.value,
        isRead: true,
      );
      final unreadNotif = buildNotif(
        type: NotificationType.orderDepositApproved.value,
        isRead: false,
      );

      final readView = NotificationViewMapper.map(readNotif);
      final unreadView = NotificationViewMapper.map(unreadNotif);

      expect(readView.action.kind, NotificationActionKind.confirm);
      expect(readView.canQuickConfirm, isFalse);
      expect(NotificationViewMapper.canQuickConfirm(readNotif), readView.canQuickConfirm);

      expect(unreadView.action.kind, NotificationActionKind.confirm);
      expect(unreadView.canQuickConfirm, isTrue);
      expect(NotificationViewMapper.canQuickConfirm(unreadNotif), unreadView.canQuickConfirm);
    });

    test("payload rỗng trả infoBoxes rỗng", () {
      final view = NotificationViewMapper.map(
        buildNotif(type: NotificationType.inspectionRequest.value, payload: const {}),
      );
      expect(view.infoBoxes, isEmpty);
    });

    test("fallback customerName sang customerId và bỏ qua khi cả hai rỗng", () {
      final withFallback = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderEscalateAdmin.value,
          payload: {"customerName": "   ", "customerId": "KH001"},
        ),
      );
      expect(withFallback.infoBoxes.length, 1);
      expect(withFallback.infoBoxes.first.badges.single.text, "Khách: KH001");

      final bothEmpty = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderEscalateAdmin.value,
          payload: {"customerName": "", "customerId": "   "},
        ),
      );
      expect(bothEmpty.infoBoxes, isEmpty);
    });

    test("parse số tiền từ String & num, bỏ qua chuỗi không hợp lệ", () {
      final valid = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.creditLimitApproved.value,
          payload: {
            "amountRequested": "1500000",
            "proposedDebtLimit": 50000000,
          },
        ),
      );
      expect(valid.infoBoxes.length, 1);
      expect(
        valid.infoBoxes.first.badges.map((b) => b.text).toList(),
        ["Số tiền: 1,500,000 đ", "Hạn mức mới: 50,000,000 đ"],
      );

      final invalid = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.creditLimitApproved.value,
          payload: {"amountRequested": "invalid"},
        ),
      );
      expect(invalid.infoBoxes, isEmpty);
    });

    test("bỏ qua chuỗi trắng cho minRequiredDays, proposedPaymentTermDays, reason, rejectReason", () {
      final view = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderChangeDate.value,
          payload: {
            "orderId": "   ",
            "minRequiredDays": "   ",
            "reason": "   ",
            "proposedPaymentTermDays": "",
            "rejectReason": "   ",
          },
        ),
      );
      expect(view.infoBoxes, isEmpty);
    });

    test("parse newDeliveryDate, requestedShippingDate (.toLocal) và createdAt", () {
      const isoShipping = "2026-12-30T03:00:00.000Z";
      final expectedShipping = DateFormat("dd/MM/yyyy HH:mm").format(
        DateTime.parse(isoShipping).toLocal(),
      );

      final view = NotificationViewMapper.map(
        buildNotif(
          type: NotificationType.orderDeliveryConfirmRequest.value,
          createdAt: null,
          payload: {
            "newDeliveryDate": "2026-12-30",
            "requestedShippingDate": isoShipping,
          },
        ),
      );

      expect(view.createdAtText, isNull);
      expect(view.infoBoxes.length, 1);
      expect(
        view.infoBoxes.first.badges.map((b) => b.text).toList(),
        [
          "Ngày giao mới: 30/12/2026",
          "Ngày giao yêu cầu: $expectedShipping",
        ],
      );
    });
  });

  group("NotificationCard - Widget tests", () {
    Future<void> pumpCard(
      WidgetTester tester, {
      required NotificationModel notif,
      bool isReadOnly = false,
      VoidCallback? onConfirm,
      VoidCallback? onApprove,
      VoidCallback? onReject,
      VoidCallback? onNavigate,
    }) async {
      final viewData = NotificationViewMapper.map(notif);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 600,
              child: NotificationCard(
                notification: notif,
                viewData: viewData,
                isReadOnly: isReadOnly,
                onConfirm: onConfirm ?? () {},
                onApprove: onApprove ?? () {},
                onReject: onReject ?? () {},
                onNavigate: onNavigate ?? () {},
              ),
            ),
          ),
        ),
      );
    }

    testWidgets("approveReject hiển thị Từ chối & Chấp nhận và gọi đúng callbacks", (tester) async {
      var approveCount = 0;
      var rejectCount = 0;

      await pumpCard(
        tester,
        notif: buildNotif(
          type: NotificationType.orderChangeDate.value,
          payload: {"status": "pending", "action": "REQUEST"},
        ),
        onApprove: () => approveCount++,
        onReject: () => rejectCount++,
      );

      expect(find.text("Từ chối"), findsOneWidget);
      expect(find.text("Chấp nhận"), findsOneWidget);

      await tester.tap(find.text("Từ chối"));
      await tester.tap(find.text("Chấp nhận"));

      expect(rejectCount, 1);
      expect(approveCount, 1);
    });

    testWidgets("navigateToPlanning hiển thị Xem & Xác nhận và gọi onNavigate", (tester) async {
      var navCount = 0;

      await pumpCard(
        tester,
        notif: buildNotif(type: NotificationType.orderDeliveryConfirmRequest.value),
        onNavigate: () => navCount++,
      );

      expect(find.text("Xem & Xác nhận"), findsOneWidget);
      await tester.tap(find.text("Xem & Xác nhận"));
      expect(navCount, 1);
    });

    testWidgets("confirm kèm status hiển thị cả label trạng thái lẫn nút Xác nhận", (tester) async {
      var confirmCount = 0;

      await pumpCard(
        tester,
        notif: buildNotif(type: NotificationType.orderDepositApproved.value),
        onConfirm: () => confirmCount++,
      );

      expect(find.text("Đã duyệt tiền cọc"), findsOneWidget);
      expect(find.text("Xác nhận"), findsOneWidget);

      await tester.tap(find.text("Xác nhận"));
      expect(confirmCount, 1);
    });

    testWidgets("isReadOnly = true ẩn toàn bộ nút action dù actionKind != none", (tester) async {
      await pumpCard(
        tester,
        notif: buildNotif(
          type: NotificationType.orderChangeDate.value,
          payload: {"status": "pending", "action": "REQUEST"},
        ),
        isReadOnly: true,
      );

      expect(find.text("Từ chối"), findsNothing);
      expect(find.text("Chấp nhận"), findsNothing);
      expect(find.text("Xác nhận"), findsNothing);
      expect(find.text("Xem & Xác nhận"), findsNothing);
    });
  });
}
