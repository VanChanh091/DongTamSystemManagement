import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage = FlutterSecureStorage();

  //clear data
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  //============================TOKEN=================================
  Future<void> saveToken(String token) async {
    await _storage.write(key: "auth_token", value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: "auth_token");
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: "auth_token");
  }

  //============================ROLE=================================
  Future<void> saveRole(String token) async {
    await _storage.write(key: "user_role", value: token);
  }

  Future<String?> getRole() async {
    return await _storage.read(key: "user_role");
  }

  Future<void> deleteRole() async {
    await _storage.delete(key: "user_role");
  }

  //============================DEPARTMENT=================================
  Future<void> saveDepartment(String department) async {
    await _storage.write(key: "user_department", value: department);
  }

  Future<String?> getDepartment() async {
    return await _storage.read(key: "user_department");
  }

  Future<void> deleteDepartment() async {
    await _storage.delete(key: "user_department");
  }

  //============================PERMISSION=================================
  Future<void> savePermission(String token) async {
    await _storage.write(key: "user_permission", value: token);
  }

  Future<String?> getPermission() async {
    return await _storage.read(key: "user_permission");
  }

  Future<void> deletePermission() async {
    await _storage.delete(key: "user_permission");
  }

  //============================USER ID=================================
  Future<void> saveUserId(int userId) async {
    await _storage.write(key: "user_id", value: userId.toString());
  }

  Future<String?> getUserId() async {
    return await _storage.read(key: "user_id");
  }

  Future<void> deleteUserId() async {
    await _storage.delete(key: "user_id");
  }

  //============================FULL NAME=================================
  Future<void> saveFullName(String fullName) async {
    await _storage.write(key: "user_full_name", value: fullName);
  }

  Future<String?> getFullName() async {
    return await _storage.read(key: "user_full_name");
  }

  Future<void> deleteFullName() async {
    await _storage.delete(key: "user_full_name");
  }
}
