import "package:dongtam/data/models/admin/machine/admin_machine_paper_model.dart";

class RawMachineResult {
  final List<String> machineNames;
  final Map<String, int?> nameToIdMap;
  final List<AdminMachinePaperModel> rawMachines;

  RawMachineResult({
    required this.machineNames,
    required this.nameToIdMap,
    required this.rawMachines,
  });

  static RawMachineResult empty() =>
      RawMachineResult(machineNames: [], nameToIdMap: {}, rawMachines: []);
}
