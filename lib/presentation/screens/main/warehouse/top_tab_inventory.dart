import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/presentation/screens/main/warehouse/inventory.dart';
import 'package:dongtam/presentation/screens/main/warehouse/inventory_wip.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TopTabInventory extends StatefulWidget {
  const TopTabInventory({super.key});

  @override
  State<TopTabInventory> createState() => _TopTabSyntheticRevenueState();
}

class _TopTabSyntheticRevenueState extends State<TopTabInventory> {
  final themeController = Get.find<ThemeController>();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: themeController.backgroundColor.value,
            child: TabBar(
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.red,
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              tabs: const [Tab(text: "Kho Thành Phẩm"), Tab(text: "Kho Bán Thành Phẩm")],
            ),
          ),
          Expanded(child: TabBarView(children: [Inventory(), InventoryWip()])),
        ],
      ),
    );
  }
}
