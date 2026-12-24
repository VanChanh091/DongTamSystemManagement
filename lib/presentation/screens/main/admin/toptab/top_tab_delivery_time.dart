import 'package:dongtam/data/controller/theme_controller.dart';
import 'package:dongtam/presentation/screens/main/admin/admin_vehicle.dart';
import 'package:dongtam/presentation/screens/main/admin/tabChildAdmin/orderConfig/admin_delivery_lead_time.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TopTabDeliveryTime extends StatefulWidget {
  const TopTabDeliveryTime({super.key});

  @override
  State<TopTabDeliveryTime> createState() => _TopTabDeliveryTimeState();
}

class _TopTabDeliveryTimeState extends State<TopTabDeliveryTime> {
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
              tabs: const [Tab(text: "Thời Gian Giao Hàng"), Tab(text: "Xe Giao Hàng")],
            ),
          ),
          Expanded(child: TabBarView(children: const [AdminDeliveryLeadTime(), AdminVehicle()])),
        ],
      ),
    );
  }
}
