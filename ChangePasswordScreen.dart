import 'package:flutter/material.dart';
import 'package:online_medical_store_and_rx_screening/Reuseable_Components.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: const Text(
          "Change Password",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 40),

            const CustomTextField(hint: "Old Password", isPassword: true),
            const CustomTextField(hint: "New Password", isPassword: true),
            const CustomTextField(hint: "Confirm Password", isPassword: true),

            const Spacer(),

            PrimaryButton(
              text: "Save",
              onPressed: () {
                Navigator.pop(context); // Go back
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
