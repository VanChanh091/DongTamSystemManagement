import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/data/models/admin/delivery_lead_time_model.dart";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_classification_item.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_coordinator.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_dialog_sections.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:dongtam/utils/helper/orderHelper/delivery_lead_time_helper.dart";
import "package:dongtam/utils/validation/validation_helper.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get/get.dart";
import "package:shared_preferences/shared_preferences.dart";

class _DummyLookup implements OrderLookupDataSource {
  @override
  Future<List<CustomerModel>> fetchAllCustomers({bool forceRefresh = false}) async => [];
  @override
  Future<List<PaperClassificationItem>> fetchAllPaperCodes() async => [];
  @override
  Future<List<ProductModel>> fetchAllProducts({bool forceRefresh = false}) async => [];
  @override
  Future<CustomerModel?> fetchCustomerById(String customerId) async => null;
  @override
  Future<List<DeliveryLeadTimeModel>> fetchDeliveryLeadTimes() async => [];
  @override
  Future<OrderModel?> fetchOrderDetail(String orderId) async => null;
  @override
  Future<List<OrderModel>> searchOrderIds(String pattern) async => [];
  @override
  Future<List<ProductModel>> searchProducts(String pattern) async => [];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Get.put(ThemeController());
  });

  tearDown(() {
    Get.reset();
  });

  group("OrderDeliveryBanner", () {
    testWidgets("ẩn hoàn toàn khi không bị từ chối và không giao gấp", (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OrderDeliveryBanner(
              rejectedPlanShippingDate: null,
              rejectedPlanReason: null,
              shippingDate: null,
              leadTimeEval: DeliveryLeadTimeResult(
                requiresPlanConfirm: false,
                layerCount: 3,
                isBox: false,
                paperDays: 2,
                boxDays: 0,
                minRequiredDays: 2,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Container), findsNothing);
    });

    testWidgets("hiển thị cả banner đỏ bị từ chối và banner vàng giao gấp", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OrderDeliveryBanner(
                rejectedPlanShippingDate: DateTime(2026, 12, 25),
                rejectedPlanReason: "Quá tải sản xuất",
                shippingDate: DateTime(2026, 12, 25),
                leadTimeEval: DeliveryLeadTimeResult(
                  requiresPlanConfirm: true,
                  layerCount: 5,
                  isBox: true,
                  paperDays: 3,
                  boxDays: 2,
                  minRequiredDays: 5,
                  earliestValidDate: DateTime(2026, 12, 30),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining("NGÀY GIAO HÀNG BỊ TỪ CHỐI"), findsOneWidget);
      expect(find.textContaining("Bắt buộc chọn ngày giao muộn hơn"), findsOneWidget);
      expect(find.textContaining("CẢNH BÁO NGÀY GIAO HÀNG GẤP"), findsOneWidget);
      expect(find.textContaining("Giấy 5 lớp: 3 ngày + CĐ 2: 2 ngày"), findsOneWidget);
    });
  });

  group("OrderStageOneSection", () {
    EditableText findEditableByLabel(WidgetTester tester, String label) {
      final field = find.ancestor(
        of: find.text(label),
        matching: find.byType(TextFormField),
      );
      return tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
    }

    testWidgets("đổi typeDvt chỉ cập nhật trạng thái readOnly của Giá Tấm Bao Khổ", (tester) async {
      final form = OrderFormController();
      final coordinator = OrderDialogCoordinator(form: form, lookup: _DummyLookup());
      addTearDown(() {
        coordinator.dispose();
        form.dispose();
      });

      final actions = OrderStageOneActions(
        searchOrderIds: coordinator.searchOrderIds,
        onOrderTemplateSelected: coordinator.selectOrderTemplate,
        searchCustomers: coordinator.searchCustomers,
        onCustomerSelected: coordinator.selectCustomer,
        onCustomerCleared: coordinator.clearCustomerIfEmpty,
        onAddCustomerTap: () {},
        searchProducts: coordinator.searchProducts,
        onProductSelected: coordinator.selectProduct,
        onProductIdChanged: coordinator.onProductIdChanged,
        onProductCleared: coordinator.clearProductIfEmpty,
        onAddProductTap: () {},
        onPickShippingDate: () async {},
        onOpenStructureBuilder: () async {},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 1200,
                child: OrderStageOneSection(
                  form: form,
                  state: coordinator.buildStageOneState(isEdit: false),
                  actions: actions,
                ),
              ),
            ),
          ),
        ),
      );

      expect(findEditableByLabel(tester, "Giá Tấm Bao Khổ (M2)").readOnly, isTrue);

      form.typeDvt.value = "Tấm Bao Khổ";
      await tester.pump();
      expect(findEditableByLabel(tester, "Giá Tấm Bao Khổ (M2)").readOnly, isFalse);

      form.typeDvt.value = "Cái";
      await tester.pump();
      expect(findEditableByLabel(tester, "Giá Tấm Bao Khổ (M2)").readOnly, isTrue);
    });
  });

  group("OrderStageTwoSection", () {
    EditableText findEditableByLabel(WidgetTester tester, String label) {
      final field = find.ancestor(
        of: find.text(label),
        matching: find.byType(TextFormField),
      );
      return tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
    }

    testWidgets("disable 4 ô input khi bỏ tick Làm thùng? và mở lại khi tick", (tester) async {
      final form = OrderFormController();
      addTearDown(form.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 1200, child: OrderStageTwoSection(form: form)),
            ),
          ),
        ),
      );

      expect(findEditableByLabel(tester, "Số Màu In Mặt Trước").readOnly, isTrue);
      expect(findEditableByLabel(tester, "Số Màu In Mặt Sau").readOnly, isTrue);
      expect(findEditableByLabel(tester, "Cách Đóng Gói").readOnly, isTrue);
      expect(findEditableByLabel(tester, "Mã Khuôn").readOnly, isTrue);

      form.isBoxChecked.value = true;
      await tester.pump();

      expect(findEditableByLabel(tester, "Số Màu In Mặt Trước").readOnly, isFalse);
      expect(findEditableByLabel(tester, "Số Màu In Mặt Sau").readOnly, isFalse);
      expect(findEditableByLabel(tester, "Cách Đóng Gói").readOnly, isFalse);
      expect(findEditableByLabel(tester, "Mã Khuôn").readOnly, isTrue);
    });
  });

  group("ValidationHelper.orderInput", () {
    testWidgets("bắt lỗi khi để trống Khổ Tính Tiền (cm)", (tester) async {
      final formKey = GlobalKey<FormState>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: ValidationHelper.orderInput(
                controller: controller,
                label: "Khổ Tính Tiền (cm)",
                icon: Icons.straighten,
              ),
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text("Không được để trống"), findsOneWidget);
    });
  });
}
