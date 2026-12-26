import "package:dongtam/data/models/notification/notification_model.dart";
import "package:dongtam/presentation/components/dialog/other/notification_view_mapper.dart";
import "package:flutter/material.dart";

class NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final NotificationViewData viewData;
  final bool isReadOnly;
  final VoidCallback onConfirm;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onNavigate;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.viewData,
    required this.isReadOnly,
    required this.onConfirm,
    required this.onApprove,
    required this.onReject,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    final hasAction = !isReadOnly && viewData.action.kind != NotificationActionKind.none;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kNotificationCardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isRead
                  ? Colors.white.withValues(alpha: 0.08)
                  : kNotificationYellow.withValues(alpha: 0.6),
          width: isRead ? 1 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Người gửi + Thời gian
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text(
                    "Từ:",
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.cyanAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      notification.senderName,
                      style: TextStyle(
                        color: Colors.cyan.shade300,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (viewData.createdAtText != null)
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      viewData.createdAtText!,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Tiêu đề
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: "Tiêu đề: ",
                  style: TextStyle(
                    color: Colors.white60,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
                TextSpan(
                  text: notification.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),

          for (final box in viewData.infoBoxes) _NotificationInfoBox(box: box),

          if (hasAction) ...[
            const SizedBox(height: 14),
            _buildActionRow(),
          ],
        ],
      ),
    );
  }

  Widget _buildActionRow() {
    final action = viewData.action;

    return switch (action.kind) {
      NotificationActionKind.confirm => _buildConfirmRow(action),
      NotificationActionKind.approveReject => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: BorderSide(color: Colors.redAccent.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              minimumSize: const Size(0, 36),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            onPressed: onReject,
            child: const Text(
              "Từ chối",
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          _actionBtn(
            "Chấp nhận",
            action.buttonColor ?? kNotificationAmberBtn,
            onApprove,
            fg: Colors.black,
          ),
        ],
      ),
      NotificationActionKind.navigateToPlanning => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _actionBtn(
            "Xem & Xác nhận",
            action.buttonColor ?? kNotificationAmberBtn,
            onNavigate,
            fg: Colors.black,
          ),
        ],
      ),
      NotificationActionKind.none => const SizedBox.shrink(),
    };
  }

  Widget _buildConfirmRow(NotificationActionData action) {
    final confirmBtn = _actionBtn(
      "Xác nhận",
      action.buttonColor ?? kNotificationGreenBtn,
      onConfirm,
    );
    final status = action.status;

    if (status == null) {
      return Row(mainAxisAlignment: MainAxisAlignment.end, children: [confirmBtn]);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(status.icon, size: 16, color: status.color.shade400),
            const SizedBox(width: 4),
            Text(
              status.label,
              style: TextStyle(
                color: status.color.shade300,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        confirmBtn,
      ],
    );
  }

  Widget _actionBtn(String label, Color bg, VoidCallback onPressed, {Color fg = Colors.white}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        minimumSize: const Size(0, 36),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        elevation: 0,
      ),
      onPressed: onPressed,
      child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
    );
  }
}

class _NotificationInfoBox extends StatelessWidget {
  final NotificationInfoBoxData box;

  const _NotificationInfoBox({required this.box});

  @override
  Widget build(BuildContext context) {
    final note = box.note;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (box.badges.isNotEmpty)
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: box.badges.map((b) => _MiniBadge(badge: b)).toList(),
            ),
          if (box.badges.isNotEmpty && note != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
            ),
          if (note != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.label,
                  style: TextStyle(
                    color: note.labelColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Text(
                    note.text,
                    style: TextStyle(color: note.textColor, fontSize: 12.5, height: 1.3),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final NotificationBadgeData badge;

  const _MiniBadge({required this.badge});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(badge.icon, size: 12.5, color: badge.color.withValues(alpha: 0.6)),
        const SizedBox(width: 4),
        Text(
          badge.text,
          style: TextStyle(color: badge.color, fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
