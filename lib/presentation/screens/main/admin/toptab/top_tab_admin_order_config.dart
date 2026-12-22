import "package:dongtam/data/controller/theme_controller.dart";
import "package:dongtam/presentation/screens/main/admin/tabChildAdmin/orderConfig/admin_debt_banner_config.dart";
import "package:dongtam/presentation/screens/main/admin/tabChildAdmin/orderConfig/admin_delivery_lead_time.dart";
import "package:flutter/material.dart";
import "package:get/get.dart";

class TopTabAdminOrderConfig extends StatefulWidget {
  const TopTabAdminOrderConfig({super.key});

  @override
  State<TopTabAdminOrderConfig> createState() => _TopTabAdminOrderConfigState();
}

class _TopTabAdminOrderConfigState extends State<TopTabAdminOrderConfig> {
  final themeController = Get.find<ThemeController>();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: themeController.backgroundColor.value,
            child: const TabBar(
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.red,
              tabs: [
                Tab(text: "Tiêu Đề Cảnh Báo Công Nợ"),
                Tab(text: "Định Mức Ngày Giao Hàng"),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                AdminDebtBannerConfig(),
                AdminDeliveryLeadTime(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
