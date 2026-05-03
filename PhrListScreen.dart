import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Import your NEW combined screens
import 'AddMemberandPHR.dart';
import 'ViewMemberandPHR.dart';
import 'UpdateMemberandPHR.dart';
import 'HomeScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class PhrListScreen extends StatefulWidget {
  const PhrListScreen({super.key});

  @override
  State<PhrListScreen> createState() => _PhrListScreenState();
}

class _PhrListScreenState extends State<PhrListScreen> {
  List<dynamic> _phrList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfiles();
  }

  Future<void> _fetchProfiles() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userIdString = prefs.getString('userId');
      int customerId = int.tryParse(userIdString ?? "0") ?? 0;

      if (customerId == 0) {
        _showError("User not logged in.");
        setState(() => _isLoading = false);
        return;
      }

      var response = await http.get(
        Uri.parse(
          "${ApiConstants.customerEndpoint}/GetProfiles?custId=$customerId",
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _phrList = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        _showError("Failed to load records.");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError("Network error while loading.");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePhr(int profileId, int index) async {
    try {
      var response = await http.delete(
        Uri.parse(
          "${ApiConstants.orderdetailEndpoint}/DeleteProfile?profileId=$profileId",
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _phrList.removeAt(index);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("PHR Deleted Successfully"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showError("Failed to delete profile.");
      }
    } catch (e) {
      _showError("Network error while deleting.");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Color _getAvatarColor(int id) {
    List<Color> colors = [
      Colors.blueAccent,
      Colors.deepPurple,
      Colors.orange,
      Colors.green,
      Colors.teal,
      Colors.redAccent,
    ];
    return colors[id % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          },
        ),
        title: const Text(
          "Family Health Records",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF00C853)),
                )
              : _phrList.isEmpty
              ? const Center(
                  child: Text(
                    "No records found. Add a member!",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _phrList.length,
                  itemBuilder: (context, index) {
                    final data = _phrList[index];
                    return _buildPhrCard(context, index: index, data: data);
                  },
                ),
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              backgroundColor: const Color(0xFF00C853),
              child: const Icon(Icons.add, color: Colors.white, size: 30),
              onPressed: () {
                // 🌟 Navigate to your Combined Add Screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddMemberandPHR(),
                  ),
                ).then((_) => _fetchProfiles());
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhrCard(
    BuildContext context, {
    required int index,
    required Map<String, dynamic> data,
  }) {
    final int profileId = data['id'];
    final String name = data['fullname'] ?? "Unknown";
    final String age = data['age']?.toString() ?? "N/A";
    final String relation = data['relation'] ?? "N/A";

    // Format conditions for the card subtitle
    List<dynamic> phrEntries = data['phr'] ?? [];
    List<String> conditionsList = phrEntries
        .where((entry) => entry['category'] != 'AlreadyTakingMedicine')
        .map((entry) => entry['entry_name'].toString())
        .toList();

    String conditionText = conditionsList.isEmpty
        ? "None"
        : conditionsList.join(", ");
    Color imageColor = _getAvatarColor(profileId);

    return GestureDetector(
      onTap: () {
        // 🌟 LOGIC 1: Navigate to View Screen on Card Tap
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ViewMemberandPHR(profileId: profileId),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF1FBF4), // Soft green background
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0), width: 0.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: imageColor.withOpacity(0.15),
              child: Icon(Icons.person, color: imageColor),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          // 🌟 LOGIC 2: Edit Icon Navigate to Update Screen
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF00C853),
                              size: 22,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      UpdateMemberandPHR(profileId: profileId),
                                ),
                              ).then((_) => _fetchProfiles());
                            },
                          ),
                          const SizedBox(width: 12),
                          // Delete Icon
                          IconButton(
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.delete_outline,
                              color: Colors.red[300],
                              size: 22,
                            ),
                            onPressed: () =>
                                _confirmDelete(profileId, name, index),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Age: $age",
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Conditions: $conditionText",
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF00C853).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      relation,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00C853),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(int profileId, String name, int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Record"),
        content: Text("Are you sure you want to remove the record for $name?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deletePhr(profileId, index);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
