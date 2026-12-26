import "package:dongtam/data/models/admin/admin_vehicle_model.dart";

class DeliveryTrip {
  final String sequence;
  final List<AdminVehicleModel> vehicles;

  DeliveryTrip({required this.sequence, required this.vehicles});
}

class DeliveryPlanItemPayload {
  final int requestId;
  final int vehicleId;
  final String sequence;
  final int idxOrder;

  const DeliveryPlanItemPayload({
    required this.requestId,
    required this.vehicleId,
    required this.sequence,
    required this.idxOrder,
  });

  Map<String, dynamic> toJson() => {
    "requestId": requestId,
    "vehicleId": vehicleId,
    "sequence": sequence,
    "idxOrder": idxOrder,
  };
}
