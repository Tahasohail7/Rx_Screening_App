import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:online_medical_store_and_rx_screening/Reuseable_Components.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class ViewMemberandPHR extends StatefulWidget {
  final int profileId;

  const ViewMemberandPHR({super.key, required this.profileId});

  @override
  State<ViewMemberandPHR> createState() => _ViewMemberandPHRState();
}

class _ViewMemberandPHRState extends State<ViewMemberandPHR> {
  // Update this to your hosted or local IP

  bool _isLoading = true;
  Map<String, dynamic>? _profileData;

  @override
  void initState() {
    super.initState();
    _fetchProfileDetails();
  }

  Future<void> _fetchProfileDetails() async {
    try {
      // Linked to the [HttpGet] Route("GetProfile") in your C# code
      final response = await http.get(
        Uri.parse(
          "${ApiConstants.customerEndpoint}/GetProfile?profileId=${widget.profileId}",
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _profileData = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        _showError(
          "Failed to load member details (Error ${response.statusCode})",
        );
      }
    } catch (e) {
      _showError("Network error. Please check your connection.");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
    setState(() => _isLoading = false);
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
          "Member Details",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C853)),
            )
          : _profileData == null
          ? const Center(child: Text("No data found"))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader("Basic Information"),
                  _buildReadOnlyField("Full Name", _profileData!['fullname']),
                  _buildReadOnlyField(
                    "Relationship",
                    _profileData!['relation'],
                  ),
                  _buildReadOnlyField("Gender", _profileData!['gender']),
                  _buildReadOnlyField("Contact", _profileData!['contact']),
                  _buildReadOnlyField("Age", _profileData!['age'].toString()),
                  _buildReadOnlyField("Address", _profileData!['address']),

                  const SizedBox(height: 30),
                  const Divider(thickness: 1.5),
                  const SizedBox(height: 15),

                  _buildHeader("Personal Health Record"),
                  // Mapping to the specific list names from your C# API
                  _buildViewTags("Allergies", _profileData!['allergies']),
                  _buildViewTags(
                    "Medical History",
                    _profileData!['pastDiseases'],
                  ),
                  _buildViewTags(
                    "Current Medications",
                    _profileData!['alreadyTakingMedicines'],
                  ),

                  const SizedBox(height: 50),
                  PrimaryButton(
                    text: "Back to List",
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF002333),
        ),
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String? value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          const SizedBox(height: 4),
          Text(
            value ?? "Not Provided",
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewTags(String title, dynamic tagsData) {
    List<String> tags = tagsData != null ? List<String>.from(tagsData) : [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[600],
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        tags.isEmpty
            ? const Text(
                "None reported",
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              )
            : Wrap(
                spacing: 10,
                runSpacing: 10,
                children: tags.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(
                        color: Color(0xFF2E7D32),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
        const SizedBox(height: 20),
      ],
    );
  }
}
