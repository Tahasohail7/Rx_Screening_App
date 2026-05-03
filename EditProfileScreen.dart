import 'package:flutter/material.dart';
import 'package:online_medical_store_and_rx_screening/Reuseable_Components.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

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
          "Edit Profile",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            // Avatar with Green Edit Badge
            Center(
              child: Stack(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundImage: AssetImage(
                      "assets/Mypic.png",
                    ), // Replace with asset if needed
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF00C853),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Form Fields
            _buildIconTextField(Icons.calendar_month_outlined, "21 Years"),
            _buildIconTextField(
              Icons.email_outlined,
              "tahasohail123@gmail.com",
            ),
            _buildIconTextField(Icons.phone_outlined, "+92 3345133424"),
            _buildIconTextField(
              Icons.home_outlined,
              "Tench Bhatta, Rawalpindi",
            ),

            const SizedBox(height: 40),

            // Update Button
            PrimaryButton(
              text: "Update",
              onPressed: () {
                Navigator.pop(context); // Go back to Profile
              },
            ),
          ],
        ),
      ),
    );
  }

  // Helper to add icons to the left of your text fields
  Widget _buildIconTextField(IconData icon, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00C853), size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Container(
              height: 55,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.centerLeft,
              child: TextField(
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: const TextStyle(
                    color: Colors.black87,
                  ), // Show as filled text
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
