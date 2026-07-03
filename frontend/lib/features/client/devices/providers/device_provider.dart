import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../features/auth/providers/auth_provider.dart';
import '../../../../shared/models/device_model.dart';
import '../../../../shared/models/device_plan_model.dart';
import '../../../../shared/models/server_model.dart';

// Devices list — re-fetches whenever the logged-in user changes
final devicesProvider = FutureProvider<List<DeviceModel>>((ref) async {
  final userId = ref.watch(authProvider).user?.id;
  if (userId == null) return [];
  final res = await ApiClient.instance.get(ApiEndpoints.devices);
  final list = res.data['data'] as List;
  return list.map((e) => DeviceModel.fromJson(e as Map<String, dynamic>)).toList();
});

// Servers list
final clientServersProvider = FutureProvider<List<ServerModel>>((ref) async {
  ref.watch(authProvider);
  final res = await ApiClient.instance.get(ApiEndpoints.servers);
  final list = res.data['data'] as List;
  return list.map((e) => ServerModel.fromJson(e as Map<String, dynamic>)).toList();
});

// Device config (vmess/vless links)
final deviceConfigProvider = FutureProvider.family<Map<String, String>, String>((ref, id) async {
  ref.watch(authProvider);
  final res = await ApiClient.instance.get(ApiEndpoints.deviceConfig(id));
  final data = res.data['data'] as Map<String, dynamic>;
  return {
    'vless_link': data['vless_link'] as String? ?? '',
    'vmess_link': data['vmess_link'] as String? ?? '',
  };
});

// Add device action
Future<DeviceModel> addDevice(String name, int serverId) async {
  final res = await ApiClient.instance.post(ApiEndpoints.devices, data: {
    'name': name,
    'server_id': serverId,
  });
  return DeviceModel.fromJson(res.data['data'] as Map<String, dynamic>);
}

// Delete device
Future<void> deleteDevice(String id) async {
  await ApiClient.instance.delete(ApiEndpoints.deviceById(id));
}

// Toggle device active/inactive
Future<void> toggleDevice(String id, bool isActive) async {
  await ApiClient.instance.patch(
    ApiEndpoints.deviceById(id),
    data: {'is_active': isActive},
  );
}

// Subscription plans
final subscriptionPlansProvider = FutureProvider<List<DevicePlanModel>>((ref) async {
  final res = await ApiClient.instance.get(ApiEndpoints.subscriptionPlans);
  final list = res.data['data'] as List;
  return list.map((e) => DevicePlanModel.fromJson(e as Map<String, dynamic>)).toList();
});

// Subscribe a device to a plan
Future<void> subscribeDevice({
  required String deviceId,
  required int planId,
  required String bankSlipData,
  required String bankSlipName,
}) async {
  await ApiClient.instance.post(ApiEndpoints.deviceSubscribe(deviceId), data: {
    'plan_id': planId,
    'bank_slip_data': bankSlipData,
    'bank_slip_name': bankSlipName,
  });
}

// Extend a device subscription
Future<void> extendDevice({
  required String deviceId,
  required int planId,
  required String bankSlipData,
  required String bankSlipName,
}) async {
  await ApiClient.instance.post(ApiEndpoints.deviceExtend(deviceId), data: {
    'plan_id': planId,
    'bank_slip_data': bankSlipData,
    'bank_slip_name': bankSlipName,
  });
}
