import 'package:flutter/material.dart';
import 'SearchScreen.dart';

class NoContraIndicationScreen extends StatelessWidget {
  // 1. Add the attributes to hold the data
  final double userLat;
  final double userLng;
  final List<Map<String, dynamic>> requestedMedicines;

  // 2. Update the constructor to require these attributes
  const NoContraIndicationScreen({
    super.key,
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
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(),

          const Text(
            "No Contra Indication!",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF555555),
            ),
          ),

          const SizedBox(height: 40),

          // Green Check Circle
          Container(
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF00C853), width: 4),
            ),
            child: const Icon(Icons.check, size: 50, color: Color(0xFF00C853)),
          ),

          const Spacer(),

          // Buy Medicines Button (Green)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00C853),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SearchScreen(
                        // 3. Pass the attributes into the SearchScreen
                        userLat: userLat,
                        userLng: userLng,
                        requestedMedicines: requestedMedicines,
                      ),
                    ),
                  );
                },
                child: const Text(
                  "Buy Medicines",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
