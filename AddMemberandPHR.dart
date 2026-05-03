import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:online_medical_store_and_rx_screening/Reuseable_Components.dart';
import 'HomeScreen.dart';
import 'MapSelectionScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class AddMemberandPHR extends StatefulWidget {
  const AddMemberandPHR({super.key});

  @override
  State<AddMemberandPHR> createState() => _AddMemberandPHRState();
}

class _AddMemberandPHRState extends State<AddMemberandPHR> {
  // Replace this with your actual local IP address!

  // --- Basic Info Controllers ---
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // --- PHR Controllers ---
  final TextEditingController _allergyController = TextEditingController();
  final TextEditingController _historyController = TextEditingController();
  final TextEditingController _medicineController = TextEditingController();

  // Location Data
  double? _latitude;
  double? _longitude;

  // Dropdown Values
  String? _selectedRelationship;
  String? _selectedGender;

  // Loading State
  bool _isLoading = false;

  // Dropdown Lists
  final List<String> _relationships = [
    "Father",
    "Mother",
    "Spouse",
    "Child",
    "Sibling",
  ];
  final List<String> _genders = ["Male", "Female"];

  // PHR Tag Lists
  final List<String> _allergies = [];
  final List<String> _history = [];
  final List<String> _medicines = [];

  // Date Picker Logic
  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00C853),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      String formattedDate =
          "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      setState(() {
        _dobController.text = formattedDate;
      });
    }
  }

  // Open Map Screen
  Future<void> _openMapScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapSelectionScreen()),
    );

    if (result != null) {
      setState(() {
        _latitude = result['latitude'];
        _longitude = result['longitude'];
        _addressController.text = result['address'];
      });
    }
  }

  // Combined API Submit
  Future<void> _submitProfileAndPHR() async {
    // Validate Basic Form Fields (PHR fields are optional)
    if (_nameController.text.isEmpty ||
        _selectedRelationship == null ||
        _selectedGender == null ||
        _contactController.text.isEmpty ||
        _ageController.text.isEmpty ||
        _latitude == null ||
        _longitude == null) {
      _showError(
        "Please fill all required profile fields and select a location.",
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userIdString = prefs.getString('userId');
      int customerId = int.tryParse(userIdString ?? "0") ?? 0;

      if (customerId == 0) {
        _showError("Session expired. Please log out and log in again.");
        setState(() => _isLoading = false);
        return;
      }

      // Prepare Combined Data Payload
      var requestBody = {
        "cus_id": customerId,
        "fname": _nameController.text,
        "relation": _selectedRelationship,
        "gender": _selectedGender,
        "contact": _contactController.text,
        "age": int.tryParse(_ageController.text) ?? 0,
        "lat": _latitude,
        "lng": _longitude,
        "address": _addressController.text,
        // Insert PHR Tag lists directly here!
        "Allergies": _allergies,
        "PastDiseases": _history,
        "AlreadyTakingMedicines": _medicines,
      };

      var response = await http.post(
        Uri.parse("${ApiConstants.customerEndpoint}/AddProfile"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Member and PHR added successfully!"),
            backgroundColor: Colors.green,
          ),
        );

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      } else {
        print("🚨 API ERROR: ${response.body}");
        _showError(response.body);
      }
    } catch (e) {
      _showError("Network error. Please check your connection.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: const Text(
          "Add Member & PHR",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Basic Information",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF002333),
              ),
            ),
            const SizedBox(height: 15),

            CustomTextField(
              hint: "Enter Full Name",
              controller: _nameController,
            ),
            CustomTextField(
              hint: "Date of Birth",
              suffixIcon: Icons.calendar_today_outlined,
              controller: _dobController,
              onSuffixPressed: _selectDate,
            ),
            _buildDropdown(
              hint: "Select Relationship",
              value: _selectedRelationship,
              items: _relationships,
              onChanged: (val) => setState(() => _selectedRelationship = val),
            ),
            _buildDropdown(
              hint: "Select Gender",
              value: _selectedGender,
              items: _genders,
              onChanged: (val) => setState(() => _selectedGender = val),
            ),
            CustomTextField(
              hint: "Contact",
              controller: _contactController,
              keyboardType: TextInputType.phone,
            ),
            CustomTextField(
              hint: "Age",
              controller: _ageController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),

            // Map Field
            GestureDetector(
              onTap: _openMapScreen,
              child: AbsorbPointer(
                child: CustomTextField(
                  hint: "Select Location on Map",
                  controller: _addressController,
                  suffixIcon: Icons.map_outlined,
                ),
              ),
            ),

            const SizedBox(height: 30),
            const Divider(thickness: 1.5),
            const SizedBox(height: 15),

            const Text(
              "Personal Health Record (Optional)",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF002333),
              ),
            ),
            const SizedBox(height: 15),

            // Allergies Section
            _buildTagSection(
              titleHint: "Allergies (e.g., Peanuts, Dust)",
              controller: _allergyController,
              tags: _allergies,
            ),

            // Medical History Section
            _buildTagSection(
              titleHint: "Medical History (e.g., Diabetes)",
              controller: _historyController,
              tags: _history,
            ),

            // Medicine Section
            _buildTagSection(
              titleHint: "Current Medications",
              controller: _medicineController,
              tags: _medicines,
            ),

            const SizedBox(height: 40),

            // Submit Button
            _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00C853)),
                  )
                : PrimaryButton(
                    text: "Save Profile & PHR",
                    onPressed: _submitProfileAndPHR,
                  ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // --- Helpers ---

  Widget _buildDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(hint, style: TextStyle(color: Colors.grey[400])),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF00C853)),
          items: items.map((String item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildTagSection({
    required String titleHint,
    required TextEditingController controller,
    required List<String> tags,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: controller,
                  onSubmitted: (value) {
                    if (value.isNotEmpty) {
                      setState(() {
                        tags.add(value.trim());
                        controller.clear();
                      });
                    }
                  },
                  decoration: InputDecoration(
                    hintText: titleHint,
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                if (controller.text.isNotEmpty) {
                  setState(() {
                    tags.add(controller.text.trim());
                    controller.clear();
                  });
                }
              },
              child: Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF00C853),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (tags.isNotEmpty)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: tags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tag, style: const TextStyle(color: Colors.black87)),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          tags.remove(tag);
                        });
                      },
                      child: const Text(
                        "—",
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 20),
      ],
    );
  }
}
