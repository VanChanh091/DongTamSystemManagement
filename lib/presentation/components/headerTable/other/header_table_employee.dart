import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/utils/helper/style_table.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

const List<Map<String, dynamic>> _headerEmployee = [
  {"key": "index", "title": "STT"},
  {"key": "employeeCode", "title": "Mã Nhân Viên"},
  {"key": "fullName", "title": "Tên Nhân Viên"},
  {"key": "joinDate", "title": "Ngày Vào Làm"},
  {"key": "status", "title": "Tình Trạng"},

  {"key": "department", "title": "Bộ Phận"},
  {"key": "position", "title": "Chức Vụ"},
  {"key": "gender", "title": "Giới Tính"},
  {"key": "birthday", "title": "Ngày Sinh"},
  {"key": "birthPlace", "title": "Nơi Sinh"},
  {"key": "homeTown", "title": "Nguyên Quán"},
  {"key": "citizenId", "title": "Số CCCD"},
  {"key": "citizenDate", "title": "Ngày Cấp"},
  {"key": "citizenIssuedPlace", "title": "Nơi Cấp"},
  {"key": "permanentAddress", "title": "ĐC Thường Trú"},
  {"key": "temporaryAddress", "title": "ĐC Tạm Trú"},
  {"key": "ethnicity", "title": "Dân Tộc"},
  {"key": "educationLevel", "title": "Trình Độ Văn Hóa"},
  {"key": "educationSystem", "title": "Hệ Đào Tạo"},
  {"key": "major", "title": "Chuyên Ngành"},
  {"key": "phoneNumber", "title": "Số Điện Thoại"},
  {"key": "emergencyPhone", "title": "SDT (Khẩn Cấp)"},
  {"key": "emergencyContact", "title": "Người LH (Khẩn Cấp)"},

  //hidden
  {"key": "employeeId", "title": "", "visible": false},
];

List<GridColumn> buildEmployeeColumn({
  required ThemeController themeController,
  required ValueNotifier<double> zoomNotifier,
}) => buildGridColumns(
  headerConfig: _headerEmployee,
  themeController: themeController,
  zoomNotifier: zoomNotifier,
);
