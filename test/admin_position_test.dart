import 'package:dongtam/data/models/admin/admin_position_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AdminPositionModel', () {
    test('fromJson và toJson xử lý đầy đủ field và giá trị mặc định', () {
      final model = AdminPositionModel.fromJson({
        'positionId': '12',
        'positionName': '  Trưởng máy sóng  ',
        'department': '  Sản xuất  ',
        'isMachineLeader': true,
      });

      expect(model.positionId, 12);
      expect(model.positionName, '  Trưởng máy sóng  ');
      expect(model.department, '  Sản xuất  ');
      expect(model.isMachineLeader, isTrue);
      expect(model.isActive, isTrue);
      expect(model.toJson(), {
        'positionName': 'Trưởng máy sóng',
        'department': 'Sản xuất',
        'isMachineLeader': true,
        'isActive': true,
      });

      final fallback = AdminPositionModel.fromJson({});
      expect(fallback.positionId, isNull);
      expect(fallback.positionName, '');
      expect(fallback.department, '');
      expect(fallback.isMachineLeader, isFalse);
      expect(fallback.isActive, isTrue);
    });

    test('departmentOptions loại trùng không phân biệt hoa thường và giữ lại giá trị cũ', () {
      final positions = [
        AdminPositionModel(positionId: 1, positionName: 'Trưởng máy', department: 'Sản xuất'),
        AdminPositionModel(positionId: 2, positionName: 'Công nhân', department: 'sản xuất'),
        AdminPositionModel(positionId: 3, positionName: 'Kế toán viên', department: 'Kế toán'),
      ];

      final options = AdminPositionModel.departmentOptions(
        positions,
        currentDepartment: 'Phòng cũ đã xóa',
      );

      expect(options, ['Kế toán', 'Phòng cũ đã xóa', 'Sản xuất']);
    });

    test('positionOptions lọc theo department và chỉ giữ chức vụ cũ khi chưa đổi bộ phận', () {
      final positions = [
        AdminPositionModel(positionId: 1, positionName: 'Trưởng máy sóng', department: 'Sản xuất'),
        AdminPositionModel(positionId: 2, positionName: 'Công nhân', department: 'Sản xuất'),
        AdminPositionModel(positionId: 3, positionName: 'Kế toán viên', department: 'Kế toán'),
      ];

      // Đang sửa nhân viên thuộc Sản xuất với chức vụ cũ đã bị xóa
      final keepOld = AdminPositionModel.positionOptions(
        positions,
        department: 'Sản xuất',
        currentPosition: 'Tổ trưởng cũ',
        initialDepartment: 'Sản xuất',
      );
      expect(keepOld, ['Công nhân', 'Trưởng máy sóng', 'Tổ trưởng cũ']);

      // Đổi sang Kế toán -> không giữ 'Tổ trưởng cũ' của Sản xuất
      final changedDept = AdminPositionModel.positionOptions(
        positions,
        department: 'Kế toán',
        currentPosition: 'Tổ trưởng cũ',
        initialDepartment: 'Sản xuất',
      );
      expect(changedDept, ['Kế toán viên']);

      // Bộ phận rỗng -> trả tất cả chức vụ (giữ chức vụ cũ nếu có)
      final emptyDept = AdminPositionModel.positionOptions(
        positions,
        department: null,
        currentPosition: 'Tổ trưởng cũ',
      );
      expect(emptyDept, ['Công nhân', 'Kế toán viên', 'Trưởng máy sóng', 'Tổ trưởng cũ']);

      // Đang sửa nhân viên có bộ phận cũ không tồn tại trong danh mục -> vẫn xổ toàn bộ chức vụ trong danh mục
      final legacyDept = AdminPositionModel.positionOptions(
        positions,
        department: 'Phòng cũ không khớp',
        currentPosition: 'Chức vụ cũ',
        initialDepartment: 'Phòng cũ không khớp',
      );
      expect(
        legacyDept,
        ['Chức vụ cũ', 'Công nhân', 'Kế toán viên', 'Trưởng máy sóng'],
      );
    });

    test('resolveMatchingOption khớp không phân biệt hoa thường và khoảng trắng thừa', () {
      expect(
        AdminPositionModel.resolveMatchingOption(
          ['Ban giám đốc', 'Sản Xuất'],
          '  Ban  Giám Đốc ',
        ),
        'Ban giám đốc',
      );
      expect(
        AdminPositionModel.resolveMatchingOption(['Ban giám đốc'], 'Kế toán'),
        isNull,
      );
      expect(AdminPositionModel.resolveMatchingOption(['Ban giám đốc'], null), isNull);
    });
  });
}
