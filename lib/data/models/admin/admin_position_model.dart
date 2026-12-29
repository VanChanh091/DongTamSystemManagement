class AdminPositionModel {
  final int? positionId;
  String positionName;
  String department;
  bool isMachineLeader;
  bool isActive;
  bool isDraft;

  AdminPositionModel({
    this.positionId,
    required this.positionName,
    required this.department,
    this.isMachineLeader = false,
    this.isActive = true,
    this.isDraft = false,
  });

  factory AdminPositionModel.fromJson(Map<String, dynamic> json) {
    return AdminPositionModel(
      positionId: json["positionId"] != null ? int.tryParse(json["positionId"].toString()) : null,
      positionName: json["positionName"]?.toString() ?? "",
      department: json["department"]?.toString() ?? "",
      isMachineLeader: json["isMachineLeader"] == true,
      isActive: json["isActive"] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "positionName": positionName.trim(),
      "department": department.trim(),
      "isMachineLeader": isMachineLeader,
      "isActive": isActive,
    };
  }

  static String _normKey(String? value) =>
      (value ?? "").trim().toLowerCase().replaceAll(RegExp(r"\s+"), " ");

  /// Khớp giá trị hiện tại với option trong danh sách không phân biệt hoa/thường và khoảng trắng thừa.
  static String? resolveMatchingOption(List<String> options, String? value) {
    final target = _normKey(value);
    if (target.isEmpty) return null;
    for (final option in options) {
      if (_normKey(option) == target) return option;
    }
    return null;
  }

  /// Trả về danh sách bộ phận duy nhất từ bảng chức vụ, giữ lại giá trị cũ nếu đã bị xóa.
  static List<String> departmentOptions(
    List<AdminPositionModel> positions, {
    String? currentDepartment,
  }) {
    final map = <String, String>{};
    for (final item in positions) {
      final dept = item.department.trim();
      final key = _normKey(dept);
      if (key.isEmpty) continue;
      map.putIfAbsent(key, () => dept);
    }

    final current = currentDepartment?.trim() ?? "";
    final currentKey = _normKey(current);
    if (currentKey.isNotEmpty) {
      map.putIfAbsent(currentKey, () => current);
    }

    final list = map.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  /// Trả về danh sách chức vụ lọc theo bộ phận (nếu bộ phận tồn tại trong danh mục).
  /// Nếu bộ phận rỗng hoặc là bộ phận cũ không còn trong danh mục thì xổ toàn bộ chức vụ.
  static List<String> positionOptions(
    List<AdminPositionModel> positions, {
    String? department,
    String? currentPosition,
    String? initialDepartment,
  }) {
    final targetDept = _normKey(department);
    final initDept = _normKey(initialDepartment);
    final hasDeptInCatalog =
        targetDept.isNotEmpty && positions.any((item) => _normKey(item.department) == targetDept);

    final map = <String, String>{};
    for (final item in positions) {
      final pos = item.positionName.trim();
      final posKey = _normKey(pos);
      final deptKey = _normKey(item.department);
      if (posKey.isEmpty) continue;
      if (hasDeptInCatalog && deptKey != targetDept) continue;
      map.putIfAbsent(posKey, () => pos);
    }

    final current = currentPosition?.trim() ?? "";
    final currentKey = _normKey(current);
    if (currentKey.isNotEmpty && (!hasDeptInCatalog || targetDept == initDept)) {
      map.putIfAbsent(currentKey, () => current);
    }

    final list = map.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }
}
