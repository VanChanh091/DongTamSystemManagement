import "package:dongtam/data/models/employee/employee_basic_info.dart";
import "package:dongtam/data/models/employee/employee_company_info.dart";
import "package:dongtam/utils/helper/build_color_row.dart";
import "package:dongtam/utils/helper/style_table.dart";
import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "package:syncfusion_flutter_datagrid/datagrid.dart";

class EmployeeDataSource extends DataGridSource {
  List<EmployeeBasicInfoModel> employee = [];
  int? selectedEmployeeId;
  int currentPage;
  int pageSize;
  double zoom;

  late List<DataGridRow> employeeDataGridRows;
  final formatter = DateFormat("dd/MM/yyyy");

  EmployeeDataSource({
    required this.employee,
    this.selectedEmployeeId,
    required this.currentPage,
    required this.pageSize,
    this.zoom = 1.0,
  }) {
    buildDataGridRows();
  }

  List<DataGridCell> buildEmployeeCells(EmployeeBasicInfoModel employee, int index) {
    final companyInfo = employee.companyInfo;

    return [
      DataGridCell<int>(columnName: "index", value: index + 1),
      DataGridCell<String>(columnName: "employeeCode", value: companyInfo?.employeeCode ?? ""),
      DataGridCell<String>(columnName: "fullName", value: employee.fullName),
      DataGridCell<String>(
        columnName: "joinDate",
        value: companyInfo?.joinDate != null ? formatter.format(companyInfo!.joinDate!) : "",
      ),
      DataGridCell<String>(columnName: "status", value: companyInfo?.status ?? ""),

      DataGridCell<String>(columnName: "department", value: companyInfo?.department ?? ""),
      DataGridCell<String>(columnName: "position", value: companyInfo?.position ?? ""),
      DataGridCell<String>(columnName: "gender", value: employee.gender),
      DataGridCell<String>(
        columnName: "birthday",
        value: employee.birthday != null ? formatter.format(employee.birthday!) : "",
      ),
      DataGridCell<String>(columnName: "birthPlace", value: employee.birthPlace),
      DataGridCell<String>(columnName: "homeTown", value: employee.homeTown),
      DataGridCell<String>(columnName: "citizenId", value: employee.citizenId),
      DataGridCell<String>(
        columnName: "citizenDate",
        value:
            employee.citizenIssuedDate != null ? formatter.format(employee.citizenIssuedDate!) : "",
      ),
      DataGridCell<String>(columnName: "citizenIssuedPlace", value: employee.citizenIssuedPlace),
      DataGridCell<String>(columnName: "permanentAddress", value: employee.permanentAddress),
      DataGridCell<String>(columnName: "temporaryAddress", value: employee.temporaryAddress),
      DataGridCell<String>(columnName: "ethnicity", value: employee.ethnicity),
      DataGridCell<String>(columnName: "educationLevel", value: employee.educationLevel),
      DataGridCell<String>(columnName: "educationSystem", value: employee.educationSystem),
      DataGridCell<String>(columnName: "major", value: employee.major),
      DataGridCell<String>(columnName: "phoneNumber", value: employee.phoneNumber),
      DataGridCell<String>(columnName: "emergencyPhone", value: companyInfo?.emergencyPhone ?? ""),
      DataGridCell<String>(
        columnName: "emergencyContact",
        value: companyInfo?.emergencyContact ?? "",
      ),

      //hidden
      DataGridCell<int>(columnName: "employeeId", value: employee.employeeId),
    ];
  }

  @override
  List<DataGridRow> get rows => employeeDataGridRows;

  void buildDataGridRows() {
    final int offset = (currentPage - 1) * pageSize;

    employeeDataGridRows =
        employee.asMap().entries.map<DataGridRow>((entry) {
          int globalIndex = offset + entry.key;

          return DataGridRow(cells: buildEmployeeCells(entry.value, globalIndex));
        }).toList();
  }

  @override
  DataGridRowAdapter? buildRow(DataGridRow row) {
    final status = getCellValue<String>(row, "status", "");

    Color? rowColor;
    if (status == EmployeeCompanyInfoModel.statusResigned) {
      rowColor = Colors.red.withValues(alpha: 0.3);
    } else if (status == EmployeeCompanyInfoModel.statusOnLeave) {
      rowColor = Colors.orange.withValues(alpha: 0.3);
    }

    return DataGridRowAdapter(
      color: rowColor,
      cells:
          row.getCells().map<Widget>((dataCell) {
            String displayValue = dataCell.value?.toString() ?? "";

            Alignment alignment;
            if (dataCell.value is num) {
              alignment = Alignment.centerRight;
            } else {
              alignment = Alignment.centerLeft;

              if (dataCell.columnName == "status") {
                displayValue = EmployeeCompanyInfoModel.statusLabel(displayValue);
              }
            }

            return formatDataTable(label: displayValue, alignment: alignment, zoom: zoom);
          }).toList(),
    );
  }
}
