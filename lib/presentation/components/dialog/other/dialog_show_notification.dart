import "package:dongtam/data/controller/notification_controller.dart";
import "package:dongtam/data/controller/sidebar_controller.dart";
import "package:dongtam/data/controller/user_controller.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/dialog/other/notification_card.dart";
import "package:dongtam/presentation/components/dialog/other/notification_view_mapper.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";

void showNotificationDialog(NotificationController controller) {
  Get.dialog(
    Builder(
      builder: (dialogContext) {
        final isReadOnly =
            Get.isRegistered<UserController>() && Get.find<UserController>().isReadOnly;

        return AlertDialog(
          backgroundColor: Colors.white,
          title: Row(
            children: [
              const Icon(Icons.hub_outlined, color: kNotificationYellow),
              const SizedBox(width: 10),
              const Text(
                "Trung Tâm Quản Lý Thông Báo",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),

              if (!isReadOnly)
                Obx(() {
                  final confirmable =
                      controller.notifications
                          .where(NotificationViewMapper.canQuickConfirm)
                          .toList();
                  final isBusy = controller.isLoading.value || controller.isConfirmingAll.value;
                  final canConfirm = !isBusy && confirmable.isNotEmpty;

                  return IconButton(
                    icon:
                        controller.isConfirmingAll.value
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
                            )
                            : Icon(
                              Icons.done_all,
                              color: canConfirm ? Colors.green.shade700 : Colors.black26,
                              size: 20,
                            ),
                    onPressed:
                        canConfirm
                            ? () => controller.quickConfirmNotifications(
                              context: dialogContext,
                              targets: confirmable,
                            )
                            : null,
                    tooltip:
                        confirmable.isNotEmpty
                            ? "Xác nhận nhanh (${confirmable.length} thông báo)"
                            : "",
                  );
                }),
              Obx(
                () => IconButton(
                  icon:
                      controller.isLoading.value
                          ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
                          )
                          : const Icon(Icons.refresh, color: Colors.black87, size: 20),
                  onPressed:
                      (controller.isLoading.value || controller.isConfirmingAll.value)
                          ? null
                          : controller.fetchOldNotifications,
                  tooltip: "Tải lại dữ liệu",
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.black, size: 20),
                onPressed: Get.back,
                tooltip: "Đóng",
              ),
            ],
          ),
          content: SizedBox(
            width: 600,
            height: 750,
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator(color: kNotificationYellow));
              }
              if (controller.notifications.isEmpty) {
                return const Center(
                  child: Text(
                    "Không có thông báo hoặc tác vụ nào đang chờ",
                    style: TextStyle(color: Colors.black, fontSize: 15),
                  ),
                );
              }
              return ListView.builder(
                itemCount: controller.notifications.length,
                itemBuilder: (context, i) {
                  final notif = controller.notifications[i];
                  final viewData = NotificationViewMapper.map(notif);

                  return NotificationCard(
                    notification: notif,
                    viewData: viewData,
                    isReadOnly: isReadOnly,
                    onConfirm:
                        () => controller.executeAction(
                          context: dialogContext,
                          notif: notif,
                          action: viewData.action.action,
                          type: viewData.action.type,
                        ),
                    onApprove:
                        () => controller.executeAction(
                          context: dialogContext,
                          notif: notif,
                          action: "approved",
                          type: viewData.action.type,
                        ),
                    onReject:
                        () => controller.executeAction(
                          context: dialogContext,
                          notif: notif,
                          action: "rejected",
                          type: viewData.action.type,
                        ),
                    onNavigate: () {
                      if (!Get.isRegistered<SidebarController>()) return;
                      Get.back();
                      Get.find<SidebarController>().openWaitingForPlanning(
                        filter: OrderModel.statusWaitingConfirm,
                      );
                    },
                  );
                },
              );
            }),
          ),
        );
      },
    ),
  );
}
