import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Ensure you have this package
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class OrderStatusScreen extends StatefulWidget {
  final int orderId; // 🌟 Pass this from the previous screen

  const OrderStatusScreen({super.key, required this.orderId});

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _orderData;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
  }

  Future<void> _fetchStatus() async {
    try {
      final response = await http.get(
        Uri.parse(
          "${ApiConstants.orderdetailEndpoint}?orderId=${widget.orderId}",
        ),
      );
      if (response.statusCode == 200) {
        setState(() {
          _orderData = jsonDecode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  // Helper to determine timeline progress
  bool _isStepActive(String status, List<String> applicableStatuses) {
    return applicableStatuses.contains(status.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final status = _orderData?['status'] ?? "pending";
    final rider = _orderData?['rider'];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: const Text(
          "Order Status",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C853)),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  // 1. Map Section
                  Container(
                    height: 250,
                    width: double.infinity,
                    color: Colors.grey[200],
                    child: rider != null
                        ? GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: LatLng(
                                rider['currentLat'] ?? 33.6844,
                                rider['currentLng'] ?? 73.0479,
                              ),
                              zoom: 15,
                            ),
                            markers: {
                              Marker(
                                markerId: const MarkerId("rider"),
                                position: LatLng(
                                  rider['currentLat'],
                                  rider['currentLng'],
                                ),
                                icon: BitmapDescriptor.defaultMarkerWithHue(
                                  BitmapDescriptor.hueAzure,
                                ),
                              ),
                            },
                          )
                        : const Center(
                            child: Text("Waiting for rider assignment..."),
                          ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // 2. Estimated Time (Hardcoded or based on status)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Status",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              status.toString().toUpperCase(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00C853),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // 3. Driver Card (Dynamic)
                        if (rider != null)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2F1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 30,
                                  backgroundImage: NetworkImage(
                                    "https://via.placeholder.com/60",
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rider['name'] ?? "Rider",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const Text(
                                        "Your delivery guy",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        "Contact: ${rider['contact']}",
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.phone,
                                    color: Colors.white,
                                  ),
                                  onPressed:
                                      () {}, // Add URL Launcher for phone
                                  style: IconButton.styleFrom(
                                    backgroundColor: const Color(0xFF00C853),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          const Text(
                            "Finding a nearby rider...",
                            style: TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                        const SizedBox(height: 30),
                        const Divider(),
                        const SizedBox(height: 20),

                        // 4. Track Your Order (Timeline Logic)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "TRACK YOUR ORDER",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        _buildTimelineItem(
                          "Order Confirmed",
                          "Your order has been received",
                          _isStepActive(status, [
                            "confirmed",
                            "ready",
                            "dispatched",
                            "delivered",
                          ]),
                          false,
                        ),
                        _buildTimelineItem(
                          "Order Prepared",
                          "Store has packed your medicine",
                          _isStepActive(status, [
                            "ready",
                            "dispatched",
                            "delivered",
                          ]),
                          false,
                        ),
                        _buildTimelineItem(
                          "Delivery in process",
                          "Rider is on the way",
                          _isStepActive(status, ["dispatched", "delivered"]),
                          false,
                        ),
                        _buildTimelineItem(
                          "Delivery successfully done",
                          "Enjoy your medicine!",
                          _isStepActive(status, ["delivered"]),
                          true,
                        ),

                        const SizedBox(height: 40),

                        // 5. Cancel Button (Only if pending)
                        if (status == "pending")
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFE57373),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              onPressed: () {
                                /* Call UpdateStatus to 'cancelled' */
                              },
                              child: const Text(
                                "Cancel Order",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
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

  Widget _buildTimelineItem(
    String title,
    String subtitle,
    bool isActive,
    bool isLast,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              height: 20,
              width: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive ? const Color(0xFF00C853) : Colors.grey,
                  width: 2,
                ),
              ),
              child: isActive
                  ? const Padding(
                      padding: EdgeInsets.all(2.0),
                      child: CircleAvatar(backgroundColor: Color(0xFF00C853)),
                    )
                  : null,
            ),
            if (!isLast)
              Container(
                height: 40,
                width: 2,
                color: isActive ? const Color(0xFF00C853) : Colors.grey[300],
              ),
          ],
        ),
        const SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.black : Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[400], fontSize: 12),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ],
    );
  }
}
