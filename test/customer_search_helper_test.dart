import "package:dongtam/data/models/customer/customer_model.dart";
import "package:dongtam/utils/helper/customer_search_helper.dart";
import "package:flutter_test/flutter_test.dart";

CustomerModel _makeCustomer({
  required String id,
  required String name,
  String company = "",
}) {
  return CustomerModel(
    customerId: id,
    customerName: name,
    companyName: company,
    companyAddress: "",
    shippingAddress: "",
    customerSource: "",
    mst: "",
    phone: "",
    cskh: "",
  );
}

void main() {
  final sampleCustomers = [
    _makeCustomer(id: "TH0001", name: "Thuận Hòa", company: "Công ty TNHH Thuận Hòa"),
    _makeCustomer(id: "CTH0012", name: "Minh Thư", company: "Bao bì Minh Thư"),
    _makeCustomer(id: "CUSTOM0005", name: "Tân Hưng", company: "Công ty Tân Hưng"),
    _makeCustomer(id: "ABC0099", name: "Trần Minh Hoàng", company: "Công ty Hoàng Gia"),
    _makeCustomer(id: "DT0008", name: "Đông Tâm", company: "Công ty Cổ phần Đông Tâm"),
  ];

  group("CustomerSearchHelper.normalize", () {
    test("bỏ dấu tiếng Việt kể cả đ/Đ và gom khoảng trắng", () {
      expect(CustomerSearchHelper.normalize("  Công ty   Đông Tâm  "), "cong ty dong tam");
      expect(CustomerSearchHelper.normalize("Đặng Thị Thúy"), "dang thi thuy");
    });
  });

  group("CustomerSearchHelper.search", () {
    test("tìm được mã khách hàng ở phần đầu, giữa và cuối", () {
      final byMiddle = CustomerSearchHelper.search(sampleCustomers, "STOM");
      expect(byMiddle.map((c) => c.customerId), contains("CUSTOM0005"));

      final byEnd = CustomerSearchHelper.search(sampleCustomers, "0005");
      expect(byEnd.map((c) => c.customerId), contains("CUSTOM0005"));

      final byPrefix = CustomerSearchHelper.search(sampleCustomers, "CUS");
      expect(byPrefix.first.customerId, "CUSTOM0005");
    });

    test("gõ TH tìm được theo độ khớp: Prefix > Substring > Chữ cái đầu > Subsequence", () {
      final results = CustomerSearchHelper.search(sampleCustomers, "TH");
      final ids = results.map((c) => c.customerId).toList();

      expect(ids, containsAll(["TH0001", "CTH0012", "CUSTOM0005", "ABC0099"]));
      expect(ids.first, "TH0001");
      expect(ids.indexOf("CTH0012"), lessThan(ids.indexOf("CUSTOM0005")));
      expect(ids.indexOf("CUSTOM0005"), lessThan(ids.indexOf("ABC0099")));
    });

    test("gõ càng dài kết quả càng thu hẹp chính xác", () {
      final midNarrow = CustomerSearchHelper.search(sampleCustomers, "TH00");
      expect(midNarrow.map((c) => c.customerId).toList(), ["TH0001", "CTH0012"]);

      final narrow = CustomerSearchHelper.search(sampleCustomers, "TH000");
      expect(narrow.map((c) => c.customerId).toList(), ["TH0001"]);

      final byName = CustomerSearchHelper.search(sampleCustomers, "dong tam");
      expect(byName.first.customerId, "DT0008");
    });

    test("hỗ trợ gõ nhiều từ kết hợp mã/tên", () {
      final results = CustomerSearchHelper.search(sampleCustomers, "hung 0005");
      expect(results.map((c) => c.customerId), contains("CUSTOM0005"));
    });

    test("query rỗng trả về danh sách rỗng", () {
      expect(CustomerSearchHelper.search(sampleCustomers, "   "), isEmpty);
    });
  });
}
