import 'package:flutter/material.dart';
import 'package:frontend/controllers/profile_controller.dart';
import 'package:get/get.dart';

class CardPersonalInfoWidget extends StatelessWidget {
  CardPersonalInfoWidget({super.key});

  final ctr = Get.find<ProfileController>();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: Theme.of(context).colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person_outline_outlined),
                  SizedBox(width: 10),
                  Text(
                    "Personal Info Widget".tr,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Divider(),

              Text(
                "Full Name".tr,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 5),
              Obx(() => cardInfo(context: context, title: ctr.username.value)),
              SizedBox(height: 10),

              Text(
                "Email Address".tr,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 5),
              Obx(() => cardInfo(context: context, title: ctr.email.value)),

              SizedBox(height: 10),
              Text(
                "Phone Number".tr,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 5),
              Obx(
                () => cardInfo(
                  context: context,
                  title: ctr.phone.value.isEmpty ? "-" : ctr.phone.value,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget cardInfo({required BuildContext context, required String title}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Text(
      title,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
