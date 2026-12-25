import "dart:typed_data";
import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/data/models/order/model_helper/paper_structure_result.dart";
import "package:dongtam/data/models/order/order_delivery_confirmation_model.dart";
import "package:dongtam/data/models/order/order_images.dart";
import "package:dongtam/data/models/order/order_model.dart";
import "package:dongtam/data/models/product/product_model.dart";
import "package:dongtam/presentation/components/dialog/add/order/order_form_controller.dart";
import "package:flutter_test/flutter_test.dart";

OrderModel _makeOrder({
  String orderId = "DH001/12/26/D001",
  String customerId = "KH0000000A",
  String productId = "SP001",
  CustomerModel? customer,
  ProductModel? product,
  DateTime? dateRequestShipping,
  OrderImageModel? orderImage,
  String dvt = "M2",
  String daoXa = "Tề Gọn",
  String status = "pending",
  OrderDeliveryConfirmationModel? latestDeliveryConfirmation,
}) {
  return OrderModel(
    orderId: orderId,
    dayReceiveOrder: DateTime(2026, 12, 1),
    customerId: customerId,
    productId: productId,
    daoXa: daoXa,
    day: "DAY1",
    songB: "B150",
    matB: "MAT150",
    lengthPaperCustomer: 100,
    lengthPaperManufacture: 102,
    paperSizeCustomer: 50,
    paperSizeManufacture: 52,
    quantityCustomer: 1000,
    quantityManufacture: 1020,
    numberChild: 2,
    dvt: dvt,
    price: 12000,
    profit: 10,
    dateRequestShipping: dateRequestShipping,
    chongTham: false,
    isBox: false,
    isFSC: false,
    status: status,
    customer: customer,
    product: product,
    orderImage: orderImage,
    latestDeliveryConfirmation: latestDeliveryConfirmation,
  );
}

void main() {
  late OrderFormController controller;

  setUp(() {
    controller = OrderFormController();
  });

  tearDown(() {
    controller.dispose();
  });

  group("OrderFormController.fillFromOrder", () {
    test("reset đầy đủ field cũ khi đơn mẫu mới thiếu customer, product, ảnh và ngày giao", () {
      final firstOrder = _makeOrder(
        dateRequestShipping: DateTime(2026, 12, 20),
        customer: CustomerModel(
          customerId: "KH0000000A",
          customerName: "Nguyen Van A",
          companyName: "Cong ty A",
          companyAddress: "Addr",
          shippingAddress: "Ship",
          customerSource: "Web",
          mst: "123",
          phone: "0900",
          cskh: "CSKH",
        ),
        product: ProductModel(
          productId: "SP001",
          typeProduct: "Thùng/hộp",
          productName: "Thung carton",
          maKhuon: "MK-01",
        ),
        orderImage: OrderImageModel(
          imageId: 1,
          imageUrl: "https://example.com/order.jpg",
          publicId: "pub_1",
          orderId: "DH001/12/26/D001",
        ),
        dvt: "Cái",
        daoXa: "Tề Biên Đẹp",
      );

      controller.fillFromOrder(firstOrder);
      controller.pickedOrderImage = Uint8List.fromList([1, 2, 3]);
      controller.isDeleteImage = true;
      controller.hasChangedShippingDate = true;

      final secondOrder = _makeOrder(
        orderId: "DH002/12/26/D001",
        customerId: "",
        productId: "",
        customer: null,
        product: null,
        dateRequestShipping: null,
        orderImage: null,
        dvt: "M2",
        daoXa: "Tề Gọn",
      );

      controller.fillFromOrder(secondOrder);

      expect(controller.customerNameController.text, "");
      expect(controller.customerCompanyController.text, "");
      expect(controller.typeProduct.text, "");
      expect(controller.nameSpController.text, "");
      expect(controller.maKhuonController.text, "");
      expect(controller.dateShippingNotifier.value, isNull);
      expect(controller.dateShippingController.text, "");
      expect(controller.structureVersion.value, 2);
      expect(controller.orderImageUrl, isNull);
      expect(controller.pickedOrderImage, isNull);
      expect(controller.isDeleteImage, isFalse);
      expect(controller.hasChangedShippingDate, isFalse);
      expect(controller.typeDvt.value, "M2");
      expect(controller.typeDaoXa.value, "Tề Gọn");
    });
  });

  group("OrderFormController helpers", () {
    test("autoSetDvtByProduct cập nhật đúng DVT và auto-fill cho Phí Khác", () {
      controller.autoSetDvtByProduct("Phí Khác");
      expect(controller.typeDvt.value, "Lần");
      expect(controller.lengthCustomerController.text, "0");
      expect(controller.sizeCustomerController.text, "0");
      expect(controller.quantityCustomerController.text, "1");
      expect(controller.numberChildController.text, "1");

      controller.autoSetDvtByProduct("Thùng/hộp");
      expect(controller.typeDvt.value, "Cái");

      controller.autoSetDvtByProduct("Giấy Quấn Cuồn");
      expect(controller.typeDvt.value, "Kg");

      controller.autoSetDvtByProduct("Giấy tấm");
      expect(controller.typeDvt.value, "M2");
    });

    test("countLayersFromForm & detectWaveFromForm nhận diện đúng sóng và số lớp", () {
      controller.applyStructureResult(
        PaperStructureResult(
          formattedString: "D/E/ME/B/MB",
          day: "D",
          songE: "E120",
          matE: "ME120",
          songB: "B150",
          matB: "MB150",
        ),
      );
      expect(controller.countLayersFromForm(), 5);
      expect(controller.detectWaveFromForm(), "EB");

      controller.songE2Controller.text = "E100";
      expect(controller.detectWaveFromForm(), "EBE");
    });

    test("setShippingDate cập nhật ValueNotifier, text controller và flag thay đổi", () {
      controller.setShippingDate(DateTime(2026, 12, 30), now: DateTime(2026, 12, 24, 14, 25, 36));
      expect(controller.hasChangedShippingDate, isTrue);
      expect(controller.dateShippingController.text, "30/12/2026");
      expect(controller.dateShippingNotifier.value, DateTime(2026, 12, 30, 14, 25, 36));
    });

    test("buildOrderModel chuẩn hóa prefix sóng, DVT, DaoXa và giữ effectiveShippingDate", () {
      controller.orderIdController.text = "dh1";
      controller.customerIdController.text = "kh01";
      controller.productIdController.text = "sp01";
      controller.songBController.text = "150";
      controller.typeDvt.value = "Cái";
      controller.typeDaoXa.value = "Quấn Cuồn";

      final shipping = DateTime(2026, 12, 29, 9, 0, 0);
      final order = controller.buildOrderModel(effectiveShippingDate: shipping);

      expect(order.songB, "B150");
      expect(order.dvt, "Cái");
      expect(order.daoXa, "Quấn Cuồn");
      expect(order.customerId, "KH01");
      expect(order.productId, "SP01");
      expect(order.dateRequestShipping, shipping);
    });
  });

  group("OrderModel rejected by plan getters", () {
    test("ưu tiên dữ liệu từ latestDeliveryConfirmation khi bị từ chối", () {
      final order = _makeOrder(
        status: "reject",
        dateRequestShipping: DateTime(2026, 12, 25),
        latestDeliveryConfirmation: OrderDeliveryConfirmationModel(
          confirmationId: 1,
          orderId: "DH001/12/26/D001",
          requestedShippingDate: DateTime(2026, 12, 26),
          minRequiredDays: 3,
          status: "rejected",
          rejectReason: "Kẹt máy",
        ),
      );

      expect(order.isRejectedByPlan, isTrue);
      expect(order.rejectedPlanShippingDate, DateTime(2026, 12, 26));
      expect(order.rejectedPlanReason, "Kẹt máy");
    });

    test("trả false / null khi không phải rejected bởi kế hoạch", () {
      final order = _makeOrder(
        status: "pending",
        latestDeliveryConfirmation: OrderDeliveryConfirmationModel(
          confirmationId: 2,
          orderId: "DH001/12/26/D001",
          minRequiredDays: 3,
          status: "rejected",
          rejectReason: "Old",
        ),
      );

      expect(order.isRejectedByPlan, isFalse);
      expect(order.rejectedPlanShippingDate, isNull);
      expect(order.rejectedPlanReason, isNull);
    });
  });
}
