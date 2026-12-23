import "package:intl/intl.dart";

class EmployeeCompanyInfoModel {
  static const String statusWorking = "working";
  static const String statusOnLeave = "on_leave";
  static const String statusResigned = "resigned";

  static const List<String> statusValues = [
    statusWorking,
    statusOnLeave,
    statusResigned,
  ];

  static String statusLabel(String status) {
    switch (status) {
      case statusWorking:
        return "Đang làm việc";
      case statusOnLeave:
        return "Tạm nghỉ";
      case statusResigned:
        return "Nghỉ việc";
      default:
        return status;
    }
  }

  final int companyInfoId;
  final String employeeCode;
  final DateTime? joinDate;
  final String department;
  final String position;
  final String? emergencyPhone;
  final String? emergencyContact;
  final String status;

  EmployeeCompanyInfoModel({
    required this.companyInfoId,
    required this.employeeCode,
    required this.joinDate,
    required this.department,
    required this.position,
    this.emergencyPhone,
    this.emergencyContact,
    required this.status,
  });

  factory EmployeeCompanyInfoModel.fromJson(Map<String, dynamic> json) {
    return EmployeeCompanyInfoModel(
      companyInfoId: json["companyInfoId"] ?? 0,
      employeeCode: json["employeeCode"] ?? "",
      joinDate:
          json["joinDate"] != null && json["joinDate"] != ""
              ? DateTime.tryParse(json["joinDate"])
              : null,
      department: json["department"] ?? "",
      position: json["position"] ?? "",
      emergencyPhone: json["emergencyPhone"] ?? "",
      emergencyContact: json["emergencyContact"] ?? "",
      status:
          (json["status"]?.toString().isNotEmpty ?? false)
              ? json["status"].toString()
              : statusWorking,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "employeeCode": employeeCode,
      "joinDate": DateFormat("yyyy-MM-dd").format(joinDate!),
      "department": department,
      "position": position,
      "emergencyPhone": emergencyPhone,
      "emergencyContact": emergencyContact,
      "status": status,
    };
  }
}
