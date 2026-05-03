import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:online_medical_store_and_rx_screening/Reuseable_Components.dart';
import 'PhrListScreen.dart';
import 'MapSelectionScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class UpdateMemberandPHR extends StatefulWidget {
  final int profileId;

  const UpdateMemberandPHR({super.key, required this.profileId});

  @override
  State<UpdateMemberandPHR> createState() => _UpdateMemberandPHRState();
}

class _UpdateMemberandPHRState extends State<UpdateMemberandPHR> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  final TextEditingController _allergyController = TextEditingController();
  final TextEditingController _historyController = TextEditingController();
  final TextEditingController _medicineController = TextEditingController();

  double? _latitude;
  double? _longitude;
  String? _selectedRelationship;
  String? _selectedGender;

  bool _isLoadingData = true;
  bool _isSaving = false;

  final List<String> _relationships = [
    "Father",
    "Mother",
    "Spouse",
    "Child",
    "Sibling",
  ];
  final List<String> _genders = ["Male", "Female"];

  List<String> _allergies = [];
  List<String> _history = [];
  List<String> _medicines = [];

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  // 🌟 Logic: Matches your [HttpGet("GetProfile")]
  Future<void> _fetchProfileData() async {
    try {
      final response = await http.get(
        Uri.parse(
          "${ApiConstants.customerEndpoint}/GetProfile?profileId=${widget.profileId}",
        ),
      );

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);

        setState(() {
          _nameController.text = data['fullname'] ?? "";
          _contactController.text = data['contact'] ?? "";
          _ageController.text = data['age']?.toString() ?? "";
          _addressController.text = data['address'] ?? "";

          // Mapping Dropdowns
          if (_relationships.contains(data['relation']))
            _selectedRelationship = data['relation'];
          if (_genders.contains(data['gender']))
            _selectedGender = data['gender'];

          // Mapping Map Data
          _latitude = data['default_lat'];
          _longitude = data['default_long'];

          // Mapping PHR Lists from API keys
          _allergies = List<String>.from(data['allergies'] ?? []);
          _history = List<String>.from(data['pastDiseases'] ?? []);
          _medicines = List<String>.from(data['alreadyTakingMedicines'] ?? []);

          _isLoadingData = false;
        });
      } else {
        _showError("Failed to load profile.");
        setState(() => _isLoadingData = false);
      }
    } catch (e) {
      _showError("Network error.");
      setState(() => _isLoadingData = false);
    }
  }

  // 🌟 Logic: Update using your existing logic
  Future<void> _updateProfileAndPHR() async {
    if (_nameController.text.isEmpty ||
        _selectedRelationship == null ||
        _selectedGender == null ||
        _latitude == null) {
      _showError("Please fill all required fields.");
      return;
    }

    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userIdString = prefs.getString('userId');
      int customerId = int.tryParse(userIdString ?? "0") ?? 0;

      // Prepare payload to match your AddMemberDto / Update logic
      var requestBody = {
        "profile_id": widget.profileId,
        "cus_id": customerId,
        "fname": _nameController.text,
        "relation": _selectedRelationship,
        "gender": _selectedGender,
        "contact": _contactController.text,
        "age": int.tryParse(_ageController.text) ?? 0,
        "lat": _latitude,
        "lng": _longitude,
        "address": _addressController.text,
        "Allergies": _allergies,
        "PastDiseases": _history,
        "AlreadyTakingMedicines": _medicines,
      };

      // Since your API handles PHR logic inside AddProfile and MemberUpdate,
      // check if you have a combined Update endpoint.
      // If not, we use the MemberUpdate route for basic info.
      var response = await http.put(
        Uri.parse("${ApiConstants.customerEndpoint}/MemberUpdate"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(requestBody),
      );

      // Note: You might need a second call to PhrUpdate if your MemberUpdate doesn't handle tags
      if (response.statusCode == 200) {
        // Now update PHR tags specifically
        await http.put(
          Uri.parse("${ApiConstants.customerEndpoint}/PhrUpdate"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "ProfileId": widget.profileId,
            "Allergies": _allergies,
            "PastDiseases": _history,
            "AlreadyTakingMedicines": _medicines,
          }),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const PhrListScreen()),
        );
      } else {
        _showError(response.body);
      }
    } catch (e) {
      _showError("Connection error.");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // UI building methods (Keep your existing _buildDropdown, _buildTagSection, and build method)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: const Text(
          "Update Member & PHR",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoadingData
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C853)),
            )
          : SingleChildScrollView(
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
                    onChanged: (val) =>
                        setState(() => _selectedRelationship = val),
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
                    "Personal Health Record",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF002333),
                    ),
                  ),
                  const SizedBox(height: 15),
                  _buildTagSection(
                    titleHint: "Allergies",
                    controller: _allergyController,
                    tags: _allergies,
                  ),
                  _buildTagSection(
                    titleHint: "Medical History",
                    controller: _historyController,
                    tags: _history,
                  ),
                  _buildTagSection(
                    titleHint: "Medicines",
                    controller: _medicineController,
                    tags: _medicines,
                  ),
                  const SizedBox(height: 40),
                  _isSaving
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF00C853),
                          ),
                        )
                      : PrimaryButton(
                          text: "Update Profile & PHR",
                          onPressed: _updateProfileAndPHR,
                        ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  // --- UI Helpers (SelectDate, OpenMap, buildDropdown, buildTagSection are identical to Add screen) ---
  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(
        () => _dobController.text =
            "${picked.day}/${picked.month}/${picked.year}",
      );
    }
  }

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
          items: items
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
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
                  decoration: InputDecoration(
                    hintText: titleHint,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              icon: const Icon(
                Icons.add_box,
                color: Color(0xFF00C853),
                size: 40,
              ),
              onPressed: () {
                if (controller.text.isNotEmpty)
                  setState(() {
                    tags.add(controller.text.trim());
                    controller.clear();
                  });
              },
            ),
          ],
        ),
        Wrap(
          children: tags
              .map(
                (t) => Chip(
                  label: Text(t),
                  onDeleted: () => setState(() => tags.remove(t)),
                  deleteIconColor: Colors.red,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
