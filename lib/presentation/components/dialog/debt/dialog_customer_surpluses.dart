import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/customer/customer_surplus_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/other/resizable_dialog.dart";
import "package:dongtam/service/customer_service.dart";
import "package:dongtam/service/debt_service.dart";
import "package:dongtam/utils/helper/customer_search_helper.dart";
import "package:dongtam/utils/helper/reponsive/reponsive_dialog.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons/symbols.dart";

class DialogCustomerSurpluses extends StatefulWidget {
  final String? initialCustomerId;

  const DialogCustomerSurpluses({super.key, this.initialCustomerId});

  @override
  State<DialogCustomerSurpluses> createState() => _DialogCustomerSurplusesState();
}

class _DialogCustomerSurplusesState extends State<DialogCustomerSurpluses> {
  final _customerIdController = TextEditingController();
  final _dateFormat = DateFormat("dd/MM/yyyy HH:mm");

  String _selectedSource = "Tất cả";
  final Map<String, String?> _sourceMap = const {
    "Tất cả": null,
    "Cấn trừ nợ": "DEBT_DEDUCTION",
    "Cọc đơn hàng": "ORDER_DEPOSIT",
    "Thanh toán trực tiếp": "DIRECT_PAYMENT",
    "Import Excel": "EXCEL_IMPORT",
    "Hoàn từ PXK": "PAYMENT_REVERSAL",
  };

  late Future<List<CustomerSurplusModel>> _futureSurpluses;

  @override
  void initState() {
    super.initState();
    if (widget.initialCustomerId != null && widget.initialCustomerId!.trim().isNotEmpty) {
      _customerIdController.text = widget.initialCustomerId!.trim();
    }
    CustomerService().getCachedAllCustomers().catchError((_) => <CustomerModel>[]);
    _fetchData();
  }

  void _fetchData() {
    final custId = _customerIdController.text.trim();
    _futureSurpluses = DebtService().getCustomerSurpluses(
      customerId: custId.isNotEmpty ? custId : null,
      status: "available",
      sourceType: _sourceMap[_selectedSource],
    );
  }

  void _reload() {
    setState(() {
      _fetchData();
    });
  }

  @override
  void dispose() {
    _customerIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResizableDialog(
      initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.large),
      minWidth: 820,
      maxWidth: 1160,
      minHeight: 540,
      maxHeight: MediaQuery.of(context).size.height * 0.88,
      backgroundColor: Colors.white,
      title: _buildHeaderTitle(),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF334155),
            side: const BorderSide(color: Color(0xFFCBD5E1)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text("Đóng", style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFilterBar(),
          const SizedBox(height: 12),
          Expanded(child: _buildListBody()),
        ],
      ),
    );
  }

  Widget _buildHeaderTitle() {
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade600, Colors.teal.shade800],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.teal.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Symbols.account_balance_wallet, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tiền Dư Khách Hàng Khả Dụng",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18.5,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Theo dõi các khoản tiền dư đang khả dụng để tự động cấn trừ vào PXK",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: "Đóng",
            icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            child: AutoCompleteField<CustomerModel>(
              controller: _customerIdController,
              labelText: "Mã Khách Hàng",
              icon: Symbols.badge,
              iconColor: Colors.teal.shade700,
              suggestionsCallback: (pattern) async {
                final customers = await CustomerService().getCachedAllCustomers();
                return CustomerSearchHelper.search(customers, pattern);
              },
              displayStringForItem: (customer) => customer.customerId,
              itemBuilder:
                  (context, customer) => Material(
                    color: Colors.transparent,
                    child: ListTile(
                      title: Text(customer.customerId),
                      subtitle: Text(customer.customerName),
                    ),
                  ),
              onSelected: (customer) {
                _customerIdController.text = customer.customerId;
                _reload();
              },
              onChanged: (value) {
                if (value.trim().isEmpty) {
                  _reload();
                }
              },
            ),
          ),
          SizedBox(
            width: 225,
            child: DropdownButtonFormField<String>(
              initialValue: _selectedSource,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: "Nguồn Phát Sinh",
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items:
                  _sourceMap.keys
                      .map(
                        (k) => DropdownMenuItem<String>(
                          value: k,
                          child: Text(k, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
              onChanged: (val) {
                if (val == null) return;
                _selectedSource = val;
                _reload();
              },
            ),
          ),
          ElevatedButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
            label: const Text(
              "Tải lại",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal.shade700,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody() {
    return FutureBuilder<List<CustomerSurplusModel>>(
      future: _futureSurpluses,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 40, color: Colors.red.shade400),
                const SizedBox(height: 8),
                Text(
                  "Lỗi tải tiền dư: ${snapshot.error}",
                  style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }

        final list = snapshot.data ?? [];

        if (list.isEmpty) {
          return Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(color: Color(0xFFE2E8F0), shape: BoxShape.circle),
                  child: const Icon(
                    Symbols.account_balance_wallet,
                    size: 30,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Không có khoản tiền dư khả dụng nào",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Thử xóa bộ lọc khách hàng hoặc chọn nguồn phát sinh khác",
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          );
        }

        final totalRemaining = list.fold<double>(0, (sum, e) => sum + e.remainingAmount);

        return Column(
          children: [
            _buildSummaryStrip(count: list.length, totalRemaining: totalRemaining),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _buildTableHeader(),
                    const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
                    Expanded(
                      child: ListView.separated(
                        itemCount: list.length,
                        separatorBuilder:
                            (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) => _buildSurplusRow(list[index], index),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryStrip({required int count, required double totalRemaining}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.teal.shade50.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Row(
        children: [
          Icon(Symbols.info, size: 18, color: Colors.teal.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Đang hiển thị $count khoản khả dụng",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.teal.shade900,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.teal.shade200),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Tổng còn lại: ",
                  style: TextStyle(fontSize: 12.5, color: Colors.teal.shade800),
                ),
                Text(
                  "${OrderModel.formatCurrency(totalRemaining)} đ",
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal.shade800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    const headerStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 11.5,
      color: Color(0xFF475569),
      letterSpacing: 0.3,
    );

    return Container(
      color: const Color(0xFFF1F5F9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: const Row(
        children: [
          SizedBox(width: 68, child: Text("MÃ", style: headerStyle)),
          SizedBox(width: 12),
          Expanded(child: Text("KHÁCH HÀNG & NGUỒN PHÁT SINH", style: headerStyle)),
          SizedBox(width: 12),
          SizedBox(
            width: 125,
            child: Text("BAN ĐẦU", textAlign: TextAlign.right, style: headerStyle),
          ),
          SizedBox(width: 10),
          SizedBox(
            width: 125,
            child: Text("ĐÃ TRỪ", textAlign: TextAlign.right, style: headerStyle),
          ),
          SizedBox(width: 10),
          SizedBox(
            width: 135,
            child: Text("CÒN LẠI", textAlign: TextAlign.right, style: headerStyle),
          ),
        ],
      ),
    );
  }

  Widget _buildSurplusRow(CustomerSurplusModel item, int index) {
    final custDisplay =
        item.customer != null
            ? "${item.customerId} - ${item.customer!.customerName}"
            : item.customerId;
    final refParts = <String>[
      if (item.orderGroupCode != null && item.orderGroupCode!.isNotEmpty)
        "Nhóm ${item.orderGroupCode}",
    ];
    final dateStr = item.createdAt != null ? _dateFormat.format(item.createdAt!) : "-";

    return Container(
      color: index.isEven ? Colors.white : const Color(0xFFFAFCFF),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 68,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Text(
                  "#${item.surplusId}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.teal.shade800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  custDisplay,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildSourceBadge(item.sourceType),
                    if (item.sourceType == "ORDER_DEPOSIT" && item.paymentMethod == "surplus")
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          "Trích từ tiền dư",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                    if (refParts.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          refParts.join(" • "),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    Text(dateStr, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                  ],
                ),
                if (item.note != null && item.note!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.note!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 125,
            child: Text(
              "${OrderModel.formatCurrency(item.initialAmount)} đ",
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF334155),
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 125,
            child: Text(
              "${OrderModel.formatCurrency(item.usedAmount)} đ",
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: item.usedAmount > 0 ? FontWeight.w600 : FontWeight.w400,
                color: item.usedAmount > 0 ? Colors.orange.shade800 : const Color(0xFF94A3B8),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 135,
            child: Text(
              "${OrderModel.formatCurrency(item.remainingAmount)} đ",
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: Colors.green.shade700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSourceBadge(String sourceType) {
    final (label, bg, fg) = switch (sourceType) {
      "DEBT_DEDUCTION" => ("Cấn trừ nợ", const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
      "ORDER_DEPOSIT" => ("Cọc đơn hàng", const Color(0xFFF3E8FF), const Color(0xFF7E22CE)),
      "DIRECT_PAYMENT" => (
        "Thanh toán trực tiếp",
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
      ),
      "EXCEL_IMPORT" => ("Import Excel", const Color(0xFFDCFCE7), const Color(0xFF166534)),
      "PAYMENT_REVERSAL" => ("Hoàn từ PXK", const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
      _ => (sourceType, const Color(0xFFF1F5F9), const Color(0xFF334155)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}
