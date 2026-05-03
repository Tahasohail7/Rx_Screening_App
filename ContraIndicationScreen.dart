import 'package:flutter/material.dart';
import 'SearchScreen.dart';

class ContraIndicationScreen extends StatelessWidget {
  // 🌟 Catching the list of risks passed from RxScreen1
  final List<dynamic> risks;

  // 🌟 ADDED THESE THREE LINES: You must declare the variables here!
  final double userLat;
  final double userLng;
  final List<Map<String, dynamic>> requestedMedicines;

  const ContraIndicationScreen({
    super.key,
    required this.risks,
    required this.userLat,
    required this.userLng,
    required this.requestedMedicines,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: const Column(
          children: [
            Text(
              "Contra Indication",
              style: TextStyle(
                color: Color(0xFF002333),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              "Check",
              style: TextStyle(
                color: Color(0xFF002333),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 🌟 Wrapped the top content in an Expanded + SingleChildScrollView
            // so it doesn't overflow if there are many medicine conflicts.
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Red Warning Icon
                    Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD9534F),
                          width: 4,
                        ),
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        size: 50,
                        color: Color(0xFFD9534F),
                      ),
                    ),

                    const SizedBox(height: 30),

                    const Text(
                      "High-Risk Interaction Detected!",
                      style: TextStyle(
                        color: Color(0xFFD9534F),
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Based on Your PHR and selected Medicines",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),

                    const SizedBox(height: 30),

                    // Clinical Summary Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFD9534F),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Clinical Summary(Major Risks)",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF555555),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 🌟 Loop through all risks sent from the API
                          ...risks.map((risk) {
                            return Column(
                              children: [
                                _buildRiskRow(
                                  Icons.favorite,
                                  "Conflict: ${risk['medicine']} ↔ ${risk['conflict_with']}",
                                ),
                                const SizedBox(height: 15),
                                _buildRiskRow(
                                  Icons.medication_liquid,
                                  "Interaction: ${risk['message']}",
                                ),
                                const SizedBox(height: 15),
                                const Divider(
                                  color: Color(0xFFD9534F),
                                  thickness: 0.5,
                                ),
                                const SizedBox(height: 15),
                              ],
                            );
                          }),

                          _buildRiskRow(
                            Icons.error,
                            "Status: Strictly Contraindicated",
                          ), // Constant
                          const SizedBox(height: 15),
                          _buildRiskRow(
                            Icons.medical_services,
                            "Guidance: Physician Immediately",
                          ), // Constant
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Proceed Button (Red)
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD9534F), // Red Button
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: () {
                  // 🌟 FIXED: Re-added the MaterialPageRoute wrapper!
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SearchScreen(
                        userLat: userLat,
                        userLng: userLng,
                        requestedMedicines: requestedMedicines,
                      ),
                    ),
                  );
                },
                child: const Text(
                  "I Understand the Risk (Proceed)",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFD9534F), size: 22),
        const SizedBox(width: 15),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF333333),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
