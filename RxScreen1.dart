// ignore_for_file: avoid_print, unused_field, prefer_final_fields

import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'ContraIndicationScreen.dart';
import 'NoContraIndicationScreen.dart'; // Make sure you have this screen created
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class RxScreen1 extends StatefulWidget {
  const RxScreen1({super.key});

  @override
  State<RxScreen1> createState() => _RxScreen1State();
}

class _RxScreen1State extends State<RxScreen1> {
  // --- Profile/UI State ---
  List<dynamic> _profiles = [];
  String? _selectedProfileId;
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _daysController = TextEditingController();
  final TextEditingController _pillsController = TextEditingController();

  // --- Medicine Logic ---
  String? _selectedMedicine;
  String? _selectedMg;
  List<Map<String, dynamic>> _tempMedicines = []; // List for the UI Tags

  // 🌟 NEW: Track Real-Time Risks
  List<dynamic> _currentRisks = [];

  File? _prescriptionImage;
  final ImagePicker _picker = ImagePicker();

  bool _isLoadingProfiles = true;
  bool _isSubmitting = false;

  final Color primaryGreen = const Color(0xFF00C853);
  final Color darkBlue = const Color(0xFF002333);

  @override
  void initState() {
    super.initState();
    _fetchProfiles();
  }

  // ✅ Fetch Profiles
  Future<void> _fetchProfiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userIdString = prefs.getString('userId');
      int customerId = int.tryParse(userIdString ?? "0") ?? 0;

      final response = await http.get(
        Uri.parse(
          "${ApiConstants.baseUrl}/Customer/GetProfiles?custId=$customerId",
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _profiles = jsonDecode(response.body);
          _isLoadingProfiles = false;
        });
      }
    } catch (e) {
      _showError("Error loading profiles");
    }
  }

  // 🌟 NEW: Real-Time Checking Logic
  Future<void> _checkContraindicationsRealTime() async {
    if (_tempMedicines.isEmpty) {
      setState(() => _currentRisks = []);
      return;
    }

    try {
      var contraBody = {
        "profile_id": int.parse(_selectedProfileId!),
        "medicines": _tempMedicines,
      };

      var res = await http.post(
        Uri.parse("${ApiConstants.baseUrl}/Prescription/CheckContraindication"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(contraBody),
      );

      if (res.statusCode == 200) {
        var data = jsonDecode(res.body);
        setState(() {
          if (data['status'] == "HIGH RISK") {
            _currentRisks = data['data']; // Store risks to paint tags Red
          } else {
            _currentRisks = []; // Safe, keep tags Green
          }
        });
      }
    } catch (e) {
      print("Risk check error: $e");
    }
  }

  // ✅ Add Medicine & Trigger Real-Time Check
  Future<void> _addMedicineToList() async {
    if (_selectedProfileId == null) {
      _showError("Please select a profile first to check health risks.");
      return;
    }

    if (_selectedMedicine != null &&
        _daysController.text.isNotEmpty &&
        _pillsController.text.isNotEmpty) {
      setState(() {
        _tempMedicines.add({
          // 🌟 ADDED base_name FOR THE SEARCH API LATER
          "base_name": _selectedMedicine,
          "medicine_name": "$_selectedMedicine ${_selectedMg ?? ''}".trim(),
          "per_day": int.tryParse(_pillsController.text) ?? 1,
          "days": int.tryParse(_daysController.text) ?? 1,
        });
        _daysController.clear();
        _pillsController.clear();
      });

      // 🌟 Check immediately upon adding
      await _checkContraindicationsRealTime();
    } else {
      _showError("Please fill out medicine, days, and pills per day.");
    }
  }

  // ✅ Process "Next" Button
  Future<void> _processPrescription() async {
    if (_selectedProfileId == null || _tempMedicines.isEmpty) {
      _showError("Select a profile and add at least one medicine.");
      return;
    }

    // --- PREPARE SEARCH DATA ---
    // 🌟 NEW: Calculate the total quantity for each medicine (days * pills)
    List<Map<String, dynamic>> requestedMedicines = _tempMedicines.map((m) {
      return {
        "baseName": m['base_name'].toString(),
        "quantity": (m['per_day'] as int) * (m['days'] as int),
      };
    }).toList();

    double lat = 33.6844;
    double lng = 73.0479;

    try {
      final selectedProfileData = _profiles.firstWhere(
        (p) => p['id'].toString() == _selectedProfileId,
      );
      if (selectedProfileData['lat'] != null &&
          selectedProfileData['lng'] != null) {
        lat = double.tryParse(selectedProfileData['lat'].toString()) ?? 33.6844;
        lng = double.tryParse(selectedProfileData['lng'].toString()) ?? 73.0479;
      }
    } catch (e) {
      print("Warning: Could not parse profile coordinates.");
    }

    // 🌟 If risks exist (caught by our real-time checker), navigate to ContraIndicationScreen immediately
    // 🌟 If risks exist (caught by our real-time checker), navigate to ContraIndicationScreen immediately
    if (_currentRisks.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ContraIndicationScreen(
            risks: _currentRisks,
            userLat: lat,
            userLng: lng,
            requestedMedicines: requestedMedicines,
          ),
        ),
      );
      return; // Stop execution, do not save prescription
    }

    // 🔹 If NO RISKS (SAFE), proceed to create Prescription
    setState(() => _isSubmitting = true);

    try {
      var createReq = http.MultipartRequest(
        'POST',
        Uri.parse("${ApiConstants.baseUrl}/Prescription/Create"),
      );
      createReq.fields['profile_id'] = _selectedProfileId!;
      createReq.fields['address'] = _addressController.text;

      if (_prescriptionImage != null) {
        createReq.files.add(
          await http.MultipartFile.fromPath('file', _prescriptionImage!.path),
        );
      }

      var streamRes = await createReq.send();
      var createRes = await http.Response.fromStream(streamRes);
      var createData = jsonDecode(createRes.body);

      if (createRes.statusCode == 200) {
        int newRxId = createData['prescription_id'];

        // Add Medicines to Database
        var medBody = {
          "profile_id": int.parse(_selectedProfileId!),
          "medicines": _tempMedicines,
        };

        await http.post(
          Uri.parse(
            "${ApiConstants.baseUrl}/Prescription/AddMedicines?prescription_id=$newRxId",
          ),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(medBody),
        );

        // ✅ SAFE: Navigate to NoContraindicationScreen with Coordinates & Medicines
        if (mounted) {
          setState(() => _isSubmitting = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NoContraIndicationScreen(
                userLat: lat,
                userLng: lng,
                requestedMedicines: requestedMedicines,
              ),
            ),
          );
        }
      } else {
        _showError("Failed to save prescription.");
      }
    } catch (e) {
      _showError("An error occurred during submission.");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickImage() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.gallery);
    if (photo != null) setState(() => _prescriptionImage = File(photo.path));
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
        title: Text(
          "Create Prescription",
          style: TextStyle(
            color: darkBlue,
            fontWeight: FontWeight.bold,
            fontSize: 26,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // 1. Profile Dropdown
            _buildField(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  hint: const Text("Select Profile"),
                  value: _selectedProfileId,
                  isExpanded: true,
                  icon: Icon(
                    Icons.expand_circle_down_outlined,
                    color: primaryGreen,
                  ),
                  items: _profiles
                      .map(
                        (p) => DropdownMenuItem(
                          value: p['id'].toString(),
                          child: Text(p['fullname'] ?? ''),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedProfileId = val;
                      final data = _profiles.firstWhere(
                        (e) => e['id'].toString() == val,
                      );
                      _addressController.text = data['address'] ?? '';
                    });
                    // Re-check risks if profile changes
                    if (_tempMedicines.isNotEmpty) {
                      _checkContraindicationsRealTime();
                    }
                  },
                ),
              ),
            ),

            // 2. Location
            _buildField(
              child: TextField(
                controller: _addressController,
                readOnly: true,
                decoration: InputDecoration(
                  hintText: "Location",
                  border: InputBorder.none,
                  suffixIcon: Icon(
                    Icons.location_on_outlined,
                    color: primaryGreen,
                  ),
                ),
              ),
            ),

            // 3. Image Picker
            Row(
              children: [
                Expanded(
                  child: _buildField(
                    child: Row(
                      children: [
                        const Text(
                          "RX Picture",
                          style: TextStyle(color: Colors.grey),
                        ),
                        const Spacer(),
                        if (_prescriptionImage != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.file(
                              _prescriptionImage!,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _buildCircleAdd(() {
                  _pickImage();
                }),
              ],
            ),

            // 4. Medicine & MG
            _buildField(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  hint: const Text("Select Medicine"),
                  value: _selectedMedicine,
                  isExpanded: true,
                  icon: Icon(
                    Icons.expand_circle_down_outlined,
                    color: primaryGreen,
                  ),
                  items: ["Amoxil", "Ibuprofen", "Panadol"]
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedMedicine = v),
                ),
              ),
            ),

            Row(
              children: [
                Expanded(
                  child: _buildField(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        hint: const Text("Strength"),
                        value: _selectedMg,
                        isExpanded: true,
                        icon: Icon(
                          Icons.expand_circle_down_outlined,
                          color: primaryGreen,
                        ),
                        items: ["20mg", "200mg", "500mg"]
                            .map(
                              (m) => DropdownMenuItem(value: m, child: Text(m)),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedMg = v),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _buildCircleAdd(() {
                  _addMedicineToList();
                }),
              ],
            ),

            // 5. Days & Pills
            Row(
              children: [
                Expanded(
                  child: _buildField(
                    child: TextField(
                      controller: _daysController,
                      decoration: const InputDecoration(
                        hintText: "Days",
                        border: InputBorder.none,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildField(
                    child: TextField(
                      controller: _pillsController,
                      decoration: const InputDecoration(
                        hintText: "Pills per day",
                        border: InputBorder.none,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ),
              ],
            ),

            // 🌟 6. Tags (Dynamic Color based on Real-Time Risk)
            Wrap(
              spacing: 8,
              children: _tempMedicines.map((med) {
                // Check if this specific medicine is flagged as a risk by the API
                bool isRisk = _currentRisks.any(
                  (r) => med['medicine_name'].toString().toLowerCase().contains(
                    r['medicine'].toString().toLowerCase(),
                  ),
                );

                return Chip(
                  // Turn Red if it's a risk, otherwise keep Green
                  backgroundColor: isRisk
                      ? const Color(0xFFFFEBEE)
                      : const Color(0xFFE8F5E9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: BorderSide.none,
                  label: Text(
                    "${med['medicine_name']} x${med['per_day']}",
                    style: TextStyle(
                      color: isRisk ? Colors.red : Colors.black87,
                      fontWeight: isRisk ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  onDeleted: () {
                    setState(() => _tempMedicines.remove(med));
                    _checkContraindicationsRealTime(); // Re-check when a medicine is removed
                  },
                  deleteIcon: Icon(
                    Icons.horizontal_rule,
                    size: 14,
                    color: isRisk ? Colors.red : primaryGreen,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 30),

            // 7. Submit Button
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: _isSubmitting ? null : _processPrescription,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Next",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI Components ---
  Widget _buildField({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: child,
    );
  }

  Widget _buildCircleAdd(VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 45,
          width: 45,
          decoration: const BoxDecoration(
            color: Color(0xFF00C853),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}
