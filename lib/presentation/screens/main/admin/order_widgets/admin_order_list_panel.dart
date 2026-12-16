import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/utils/helper/skeleton/skeleton_loading.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

/// Panel bên trái hiển thị 2 tab lọc và danh sách đơn chờ duyệt được nhóm theo tiền tố mã đơn.
class AdminOrderListPanel extends StatelessWidget {
  final List<OrderModel> normalOrders;
  final List<OrderModel> escalatedOrders;
  final int selectedFilterTab;
  final bool isLoading;
  final OrderModel? selectedOrder;
  final Color activeColor;
  final ValueChanged<int> onTabChanged;
  final ValueChanged<OrderModel> onSelectOrder;

  const AdminOrderListPanel({
    super.key,
    required this.normalOrders,
    required this.escalatedOrders,
    required this.selectedFilterTab,
    required this.isLoading,
    required this.selectedOrder,
    required this.activeColor,
    required this.onTabChanged,
    required this.onSelectOrder,
  });

  /// Gom nhóm danh sách đơn hàng theo 3 chữ số đầu của mã đơn (`orderId`).
  Map<String, List<OrderModel>> _groupOrdersByPrefix(List<OrderModel> orders) {
    final Map<String, List<OrderModel>> grouped = {};
    for (final order in orders) {
      final prefix = order.orderId.split("/").first; // lấy 3 số đầu
      grouped.putIfAbsent(prefix, () => []);
      grouped[prefix]!.add(order);
    }
    return grouped;
  }

  /// Dựng giao diện panel trái gồm thanh tab lọc, skeleton loading, trạng thái trống và danh sách nhóm đơn.
  @override
  Widget build(BuildContext context) {
    final displayedOrders = selectedFilterTab == 0 ? normalOrders : escalatedOrders;
    final groupedOrders = _groupOrdersByPrefix(displayedOrders);

    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // 2 Tab phân tách đơn duyệt thường và đơn xin Admin duyệt vượt hạn mức
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: _buildFilterTabButton(
                    label: "Chờ duyệt",
                    count: normalOrders.length,
                    isSelected: selectedFilterTab == 0,
                    onTap: () {
                      if (selectedFilterTab != 0) onTabChanged(0);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildFilterTabButton(
                    label: "Xin Admin duyệt",
                    count: escalatedOrders.length,
                    isSelected: selectedFilterTab == 1,
                    onTap: () {
                      if (selectedFilterTab != 1) onTabChanged(1);
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child:
                isLoading
                    ? buildShimmerSkeletonTable(context: context)
                    : displayedOrders.isEmpty
                    ? Center(
                      child: Text(
                        selectedFilterTab == 0
                            ? "Không có đơn chờ duyệt"
                            : "Không có đơn xin Admin duyệt",
                        style: GoogleFonts.inter(fontSize: 15, color: Colors.grey.shade600),
                      ),
                    )
                    : ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      children:
                          groupedOrders.entries.map((entry) {
                            final prefix = entry.key;
                            final ordersInGroup = entry.value;
                            final customerNames = ordersInGroup
                                .map((c) => c.customer?.customerName ?? "Không rõ")
                                .toSet()
                                .join(", ");

                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade300, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                child: Material(
                                  color: Colors.transparent,
                                  child: ExpansionTile(
                                    tilePadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 6,
                                    ),
                                    collapsedBackgroundColor: Colors.transparent,
                                    backgroundColor: Colors.transparent,
                                    childrenPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    title: Row(
                                      children: [
                                        const Icon(
                                          Icons.receipt_outlined,
                                          color: Colors.blueGrey,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            "Đơn $prefix • $customerNames • ${ordersInGroup.length} đơn",
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 16,
                                              color: Colors.blueGrey.shade800,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Colors.grey,
                                    ),
                                    children: ordersInGroup.map(_buildOrderItemTile).toList(),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
          ),
        ],
      ),
    );
  }

  /// Dựng thẻ hiển thị tóm tắt một đơn hàng con bên trong nhóm (mã đơn, sản phẩm, tổng tiền).
  Widget _buildOrderItemTile(OrderModel ordersPending) {
    final isSelected = selectedOrder == ordersPending;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? Colors.blue.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? Colors.blue.shade400 : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  "Mã đơn: ${ordersPending.orderId}",
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                ordersPending.isBox ? Symbols.package_2 : Symbols.article,
                size: 18,
                color: Colors.orange,
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              "Sản phẩm: ${ordersPending.product?.productName ?? ""}",
              style: GoogleFonts.inter(color: Colors.grey.shade700, fontSize: 13),
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "Tổng: ${OrderModel.formatCurrency(ordersPending.totalPriceVAT ?? 0)} đ",
                style: GoogleFonts.inter(
                  color: Colors.blue.shade600,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          selected: isSelected,
          onTap: () => onSelectOrder(ordersPending),
        ),
      ),
    );
  }

  /// Dựng nút tab lọc ("Chờ duyệt" / "Xin Admin duyệt") kèm badge số lượng đơn.
  Widget _buildFilterTabButton({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? activeColor : Colors.grey.shade300, width: 1.2),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.blueGrey.shade800,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.25) : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "$count",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.blueGrey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
