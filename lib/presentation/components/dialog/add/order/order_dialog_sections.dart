import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_coordinator.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:dongtam/presentation/components/shared/cardForm/building_card_form.dart";
import "package:dongtam/presentation/components/shared/cardForm/format_key_value_card.dart";
import "package:dongtam/presentation/components/shared/other/auto_complete_field.dart";
import "package:dongtam/presentation/components/shared/other/debt_warning_banner.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:material_symbols_icons/material_symbols_icons.dart";

typedef _FormFieldCell = ({String label, Widget field});

class OrderDeliveryBanner extends StatelessWidget {
  final DateTime? rejectedPlanShippingDate;
  final String? rejectedPlanReason;
  final DateTime? shippingDate;
  final DeliveryLeadTimeResult leadTimeEval;

  const OrderDeliveryBanner({
    super.key,
    required this.rejectedPlanShippingDate,
    required this.rejectedPlanReason,
    required this.shippingDate,
    required this.leadTimeEval,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> banners = [];

    if (rejectedPlanShippingDate != null) {
      final isStillInvalid =
          shippingDate == null ||
          !DeliveryLeadTimeHelper.isLaterCalendarDay(shippingDate!, rejectedPlanShippingDate!);

      banners.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFEF4444), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.event_busy_rounded, color: Color(0xFF991B1B), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "NGÀY GIAO HÀNG BỊ TỪ CHỐI",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                    const SizedBox(height: 3),

                    Text(
                      "${(rejectedPlanReason ?? "").isNotEmpty ? "Lý do: $rejectedPlanReason  |  " : ""}"
                      "${isStillInvalid ? "Bắt buộc chọn ngày giao muộn hơn ngày bị từ chối mới có thể lưu." : "Ngày giao hiện tại đã hợp lệ."}",
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF7F1D1D)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (leadTimeEval.requiresPlanConfirm) {
      banners.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFF59E0B), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.schedule_rounded, color: Color(0xFF92400E), size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CẢNH BÁO NGÀY GIAO HÀNG GẤP: Cần Kế Hoạch xác nhận trước khi duyệt đơn",
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      buildLeadTimeWarningText(leadTimeEval, selectedShippingDate: shippingDate),
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF78350F)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (banners.isEmpty) return const SizedBox.shrink();
    return Column(children: banners);
  }
}

class OrderStageOneSection extends StatelessWidget {
  final OrderFormController form;
  final OrderStageOneState state;
  final OrderStageOneActions actions;

  const OrderStageOneSection({
    super.key,
    required this.form,
    required this.state,
    required this.actions,
  });

  List<Map<String, dynamic>> _toKeyValueRows(List<List<_FormFieldCell>> rows) {
    return rows.map((cells) {
      final row = <String, dynamic>{};
      for (int i = 0; i < cells.length; i++) {
        final prefix = switch (i) {
          0 => "left",
          _ when i == cells.length - 1 => "right",
          _ => cells.length == 3 ? "middle" : "middle_$i",
        };
        row["${prefix}Key"] = cells[i].label;
        row["${prefix}Value"] = cells[i].field;
      }
      return row;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bannerListenable = Listenable.merge([state.leadTimeListenable, state.rejectedPlan]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              "📜 CÔNG ĐOẠN 1",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            SizedBox(
              width: 150,
              child: ValidationHelper.checkboxForBox(
                label: "Đơn FSC?",
                notifier: form.isFSCChecked,
              ),
            ),
          ],
        ),
        ValueListenableBuilder<CustomerBannerState>(
          valueListenable: state.customerBanner,
          builder:
              (context, banner, _) => DebtWarningBanner(
                payment: banner.customer?.payment,
                minDepositRate: banner.minDepositRate,
                hasOverdueDebt: banner.hasOverdueDebt,
                maxOverdueDays: banner.maxOverdueDays,
                totalOverdueAmount: banner.totalOverdueAmount,
                isForAdmin: banner.showDebtBanner,
                alwaysShow: banner.showDebtBanner,
              ),
        ),
        ListenableBuilder(
          listenable: bannerListenable,
          builder: (context, _) {
            final rejected = state.rejectedPlan.value;
            return OrderDeliveryBanner(
              rejectedPlanShippingDate: rejected.shippingDate,
              rejectedPlanReason: rejected.reason,
              shippingDate: form.dateShippingNotifier.value,
              leadTimeEval: state.evaluateLeadTime(),
            );
          },
        ),
        buildingCard(
          title: "📃 Thông Tin Cơ Bản",
          children: formatKeyValueRows(
            rows: _toKeyValueRows(_buildInfoBasicRows(context)),
            labelWidth: 150,
            centerAlign: true,
            columnCount: 3,
          ),
        ),
        buildingCard(
          title: "📃 Chi Phí",
          children: formatKeyValueRows(
            rows: _toKeyValueRows(_buildCostRows()),
            labelWidth: 150,
            centerAlign: true,
            columnCount: 3,
          ),
        ),
        buildingCard(
          title: "🗜 Kết Cấu Giấy",
          children: formatKeyValueRows(
            rows: _toKeyValueRows(_buildStructureRows()),
            labelWidth: 80,
            centerAlign: true,
            columnCount: 4,
          ),
        ),
      ],
    );
  }

  List<List<_FormFieldCell>> _buildInfoBasicRows(BuildContext context) {
    return [
      [
        (
          label: "Mã Đơn Hàng",
          field: AutoCompleteField<OrderModel>(
            controller: form.orderIdController,
            labelText: "Mã Đơn Hàng",
            icon: Symbols.orders,
            readOnly: state.isEdit,
            checkId: !state.isEdit,
            suggestionsCallback: actions.searchOrderIds,
            displayStringForItem: (order) => order.orderId,
            itemBuilder: (context, order) {
              return Material(
                color: Colors.transparent,
                child: ListTile(
                  title: Text(order.orderId),
                  subtitle: Text(order.customer?.customerName ?? ""),
                ),
              );
            },
            onSelected: (order) => actions.onOrderTemplateSelected(order.orderId),
          ),
        ),
        (
          label: "QC Thùng",
          field: ValidationHelper.orderInput(
            label: "QC Thùng",
            controller: form.qcBoxController,
            icon: Symbols.deployed_code,
          ),
        ),
        (
          label: "Ngày Giao",
          field: ValidationHelper.orderInput(
            label: "Ngày Yêu Cầu Giao",
            controller: form.dateShippingController,
            icon: Symbols.calendar_month,
            readOnly: true,
            onTap: actions.onPickShippingDate,
          ),
        ),
      ],
      [
        (
          label: "Mã Khách Hàng",
          field: AutoCompleteField<CustomerModel>(
            controller: form.customerIdController,
            labelText: "Mã Khách Hàng",
            icon: Symbols.badge,
            suggestionsCallback: actions.searchCustomers,
            displayStringForItem: (customer) => customer.customerId,
            itemBuilder: (context, customer) {
              return Material(
                color: Colors.transparent,
                child: ListTile(
                  title: Text(customer.customerId),
                  subtitle: Text(customer.customerName),
                ),
              );
            },
            onSelected: actions.onCustomerSelected,
            onPlusTap: actions.onAddCustomerTap,
            onChanged: (value) {
              if (value.isEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) actions.onCustomerCleared();
                });
              }
            },
          ),
        ),
        (
          label: "Tên Khách Hàng",
          field: ValidationHelper.orderInput(
            label: "Tên Khách Hàng",
            controller: form.customerNameController,
            icon: Symbols.person,
            readOnly: true,
          ),
        ),
        (
          label: "Tên Công Ty",
          field: ValidationHelper.orderInput(
            label: "Tên Công Ty KH",
            controller: form.customerCompanyController,
            icon: Symbols.business,
            readOnly: true,
          ),
        ),
      ],
      [
        (
          label: "Mã Sản Phẩm",
          field: AutoCompleteField<ProductModel>(
            controller: form.productIdController,
            labelText: "Mã Sản Phẩm",
            icon: Symbols.box,
            suggestionsCallback: actions.searchProducts,
            displayStringForItem: (product) => product.productId,
            itemBuilder: (context, product) {
              return Material(
                color: Colors.transparent,
                child: ListTile(
                  title: Text(product.productId),
                  subtitle: Text(product.productName ?? ""),
                ),
              );
            },
            onSelected: actions.onProductSelected,
            onPlusTap: actions.onAddProductTap,
            onChanged: (value) {
              if (value.isEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) actions.onProductCleared();
                });
              } else {
                actions.onProductIdChanged(value);
              }
            },
          ),
        ),
        (
          label: "Loại Sản Phẩm",
          field: ValidationHelper.orderInput(
            label: "Loại Sản Phẩm",
            controller: form.typeProduct,
            icon: Symbols.comment,
            readOnly: true,
          ),
        ),
        (
          label: "Tên Sản Phẩm",
          field: ValidationHelper.orderInput(
            label: "Tên Sản Phẩm",
            controller: form.nameSpController,
            icon: Symbols.box,
            readOnly: true,
          ),
        ),
      ],
      [
        (
          label: "Dài Tính Tiền",
          field: ValidationHelper.orderInput(
            label: "Dài Tính Tiền (cm)",
            controller: form.lengthCustomerController,
            icon: Symbols.vertical_distribute,
          ),
        ),
        (
          label: "Khổ Tính Tiền",
          field: ValidationHelper.orderInput(
            label: "Khổ Tính Tiền (cm)",
            controller: form.sizeCustomerController,
            icon: Symbols.horizontal_distribute,
            isCalculate: true,
          ),
        ),
        (
          label: "Số Lượng",
          field: ValidationHelper.orderInput(
            label: "Số Lượng Tính Tiền",
            controller: form.quantityCustomerController,
            icon: Symbols.filter_9_plus,
          ),
        ),
      ],
      [
        (
          label: "Dài sản xuất",
          field: ValidationHelper.orderInput(
            label: "Dài sản xuất (cm)",
            controller: form.lengthManufactureController,
            icon: Symbols.vertical_distribute,
          ),
        ),
        (
          label: "Khổ sản xuất",
          field: ValidationHelper.orderInput(
            label: "Khổ sản xuất (cm)",
            controller: form.sizeManufactureController,
            icon: Symbols.horizontal_distribute,
          ),
        ),
        (
          label: "Số lượng",
          field: ValidationHelper.orderInput(
            label: "Số lượng (SX)",
            controller: form.quantityManufactureController,
            icon: Symbols.filter_9_plus,
          ),
        ),
      ],
      [
        (
          label: "Dao Tề",
          field: ValueListenableBuilder<String>(
            valueListenable: form.typeDaoXa,
            builder:
                (context, daoXaValue, _) => ValidationHelper.dropdownForTypes(
                  items: OrderFormController.itemsDaoXa,
                  type: daoXaValue,
                  onChanged: (value) {
                    if (value != null) form.typeDaoXa.value = value;
                  },
                ),
          ),
        ),
        (
          label: "Số Con",
          field: ValidationHelper.orderInput(
            label: "Số Con",
            controller: form.numberChildController,
            icon: Symbols.box,
          ),
        ),
        (
          label: "PO Khách",
          field: ValidationHelper.orderInput(
            label: "PO Khách",
            controller: form.orderIdCustomerController,
            icon: Symbols.orders,
          ),
        ),
      ],
    ];
  }

  List<List<_FormFieldCell>> _buildCostRows() {
    return [
      [
        (
          label: "Đơn Giá",
          field: ValidationHelper.orderInput(
            label: "Đơn Giá (M2)",
            controller: form.priceController,
            icon: Symbols.price_change,
          ),
        ),
        (
          label: "Chiết Khấu",
          field: ValidationHelper.orderInput(
            label: "Chiết Khấu",
            controller: form.discountController,
            icon: Symbols.price_change,
          ),
        ),
        (
          label: "Lợi Nhuận",
          field: ValidationHelper.orderInput(
            label: "Lợi Nhuận",
            controller: form.profitController,
            icon: Symbols.price_change,
          ),
        ),
      ],
      [
        (
          label: "VAT",
          field: ValidationHelper.orderInput(
            label: "VAT",
            controller: form.vatController,
            icon: Symbols.percent,
          ),
        ),
        (
          label: "Giá Tấm Bao Khổ",
          field: ValueListenableBuilder<String>(
            valueListenable: form.typeDvt,
            builder:
                (context, dvtValue, _) => ValidationHelper.orderInput(
                  label: "Giá Tấm Bao Khổ (M2)",
                  controller: form.pricePaperController,
                  icon: Symbols.price_change,
                  readOnly: dvtValue != "Tấm Bao Khổ",
                ),
          ),
        ),
        (
          label: "Đơn Vị Tính",
          field: ValueListenableBuilder<String>(
            valueListenable: form.typeDvt,
            builder:
                (context, dvtValue, _) => ValidationHelper.dropdownForTypes(
                  items: OrderFormController.itemsDvt,
                  type: dvtValue,
                  onChanged: (value) {
                    if (value != null) form.typeDvt.value = value;
                  },
                ),
          ),
        ),
      ],
    ];
  }

  List<List<_FormFieldCell>> _buildStructureRows() {
    return [
      [
        (
          label: "Cấn Lằn",
          field: ValidationHelper.orderInput(
            label: "Cấn Lằn",
            controller: form.canLanController,
            icon: Symbols.bottom_sheets,
          ),
        ),
        (
          label: "",
          field: ValidationHelper.checkboxForBox(
            label: "Chống Thấm",
            notifier: form.chongThamPaperChecked,
          ),
        ),
        (label: "", field: const SizedBox()),
        (label: "", field: const SizedBox()),
      ],
      [
        (
          label: "Kết Cấu",
          field: InkWell(
            onTap: actions.onOpenStructureBuilder,
            borderRadius: BorderRadius.circular(8),
            child: AbsorbPointer(
              child: ValidationHelper.orderInput(
                label: "Bấm để thiết lập kết cấu...",
                controller: form.structureController,
                icon: Symbols.layers,
                readOnly: true,
              ),
            ),
          ),
        ),
      ],
    ];
  }
}

class OrderStageTwoSection extends StatelessWidget {
  final OrderFormController form;

  const OrderStageTwoSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              "📦 CÔNG ĐOẠN 2",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            SizedBox(
              width: 150,
              child: ValidationHelper.checkboxForBox(
                label: "Làm thùng?",
                notifier: form.isBoxChecked,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        buildingCard(
          title: "Làm Thùng",
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: form.isBoxChecked,
              builder:
                  (context, isEnabled, _) => Column(
                    children: [
                      buildFieldRow(
                        children: [
                          ValidationHelper.orderInput(
                            label: "Số Màu In Mặt Trước",
                            controller: form.inMatTruocController,
                            icon: Symbols.print,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.orderInput(
                            label: "Số Màu In Mặt Sau",
                            controller: form.inMatSauController,
                            icon: Symbols.print,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.orderInput(
                            label: "Cách Đóng Gói",
                            controller: form.dongGoiController,
                            icon: Symbols.box,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.orderInput(
                            label: "Mã Khuôn",
                            controller: form.maKhuonController,
                            icon: Symbols.box,
                            readOnly: true,
                            enabled: isEnabled,
                          ),
                          const SizedBox(),
                        ],
                      ),
                      buildFieldRow(
                        children: [
                          ValidationHelper.checkboxForBox(
                            label: "Chống Thấm",
                            notifier: form.chongThamChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Xả",
                            notifier: form.xaChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Cắt Khe",
                            notifier: form.catKheChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Dán 1 Mảnh",
                            notifier: form.dan1ManhChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Dán 2 Mảnh",
                            notifier: form.dan2ManhChecked,
                            enabled: isEnabled,
                          ),
                        ],
                      ),
                      buildFieldRow(
                        children: [
                          ValidationHelper.checkboxForBox(
                            label: "Cán Màng",
                            notifier: form.canMangChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Bế",
                            notifier: form.beChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Cấn Lằn",
                            notifier: form.canLanChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Đóng Ghim 1 Mảnh",
                            notifier: form.dongGhim1ManhChecked,
                            enabled: isEnabled,
                          ),
                          ValidationHelper.checkboxForBox(
                            label: "Đóng Ghim 2 Mảnh",
                            notifier: form.dongGhim2ManhChecked,
                            enabled: isEnabled,
                          ),
                        ],
                      ),
                    ],
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Hướng dẫn đặc biệt:",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: form.instructSpecialController,
                        decoration: InputDecoration(
                          hintText: "Nhập nội dung...",
                          fillColor: Colors.white,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Ghi Chú:",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: form.noteController,
                        decoration: InputDecoration(
                          hintText: "Nhập ghi chú...",
                          fillColor: Colors.white,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
