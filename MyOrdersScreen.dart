import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'OrderStatusScreen.dart';
import 'OrderDetailsScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  bool _showCompleted = false; // false = To Receive, true = Completed
  bool _isLoading = true;

  List<Map<String, dynamic>> _activeOrders = [];
  List<Map<String, dynamic>> _completedOrders = [];

  @override
  void initState() {
    super.initState();
    _fetchMyOrders();
  }

  Future<void> _fetchMyOrders() async {
    try {
      // 1. Get the current Customer ID
      final prefs = await SharedPreferences.getInstance();
      final String? userIdStr = prefs.getString('userId');
      int custId = int.tryParse(userIdStr ?? "0") ?? 0;

      if (custId == 0) {
        setState(() => _isLoading = false);
        return; // User not logged in
      }

      // 2. Hit the API
      final Uri url = Uri.parse(
        "${ApiConstants.baseUrl}/Order/GetByCustomer?custId=$custId",
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        List<Map<String, dynamic>> active = [];
        List<Map<String, dynamic>> completed = [];

        // 3. Sort data into Active and Completed
        for (var item in data) {
          String status = item['status']?.toString().toLowerCase() ?? 'pending';
          bool isCompleted =
              (status == 'delivered' ||
              status == 'cancelled' ||
              status == 'rated');

          // Map API data to your UI format
          var formattedOrder = {
            "realId": item['order_id'], // Needed for navigation
            "id": "OID-${item['order_id']}",
            "status": isCompleted
                ? "Delivered on ${item['orderDate']}"
                : "Status: ${status.toUpperCase()}",
            "name": item['storeName'] ?? "Medical Store",
            "details": "${item['itemCount']} Items",
            "qty": "", // You can leave this blank or put a generic icon
            "price": "${item['total_bill']} Rs",
            "isCompleted": isCompleted,
          };

          if (isCompleted) {
            completed.add(formattedOrder);
          } else {
            active.add(formattedOrder);
          }
        }

        setState(() {
          _activeOrders = active;
          _completedOrders = completed;
          _isLoading = false;
        });
      } else {
        debugPrint("Failed to fetch orders: ${response.body}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching orders: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // 1. Header
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              children: [
                const SizedBox(width: 10),
                const Expanded(
                  child: Center(
                    child: Text(
                      "My Orders",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF002333),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),

          // 2. Toggle Buttons
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTabButton("TO RECEIVE", !_showCompleted),
                const SizedBox(width: 15),
                _buildTabButton("COMPLETED", _showCompleted),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Search Bar
          if (_showCompleted)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const TextField(
                  decoration: InputDecoration(
                    hintText: "Find Orders By Month",
                    hintStyle: TextStyle(color: Colors.grey),
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),

          // 4. Order List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00C853)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _showCompleted
                        ? _completedOrders.length
                        : _activeOrders.length,
                    itemBuilder: (context, index) {
                      final order = _showCompleted
                          ? _completedOrders[index]
                          : _activeOrders[index];

                      // Show empty state if lists are empty
                      if (_showCompleted && _completedOrders.isEmpty) {
                        return const Center(
                          child: Text("No completed orders."),
                        );
                      }
                      if (!_showCompleted && _activeOrders.isEmpty) {
                        return const Center(child: Text("No active orders."));
                      }

                      return GestureDetector(
                        onTap: () {
                          // Pass the real Order ID to the next screen!
                          if (_showCompleted) {
                            // Navigate to details (Assuming OrderDetailsScreen accepts orderId)
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => OrderDetailsScreen(
                                  orderId: order['realId'],
                                ),
                              ),
                            );
                          } else {
                            // Navigate to Tracking
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    OrderStatusScreen(orderId: order['realId']),
                              ),
                            );
                          }
                        },
                        child: _buildOrderCard(order),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // --- Helper 1: Tab Button ---
  Widget _buildTabButton(String text, bool isActive) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showCompleted = (text == "COMPLETED");
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF00C853) : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: isActive ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  // --- Helper 2: Order Card ---
  Widget _buildOrderCard(Map<String, dynamic> data) {
    bool isCompleted = data['isCompleted'] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            spreadRadius: 2,
            blurRadius: 5,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header (Status & ID)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isCompleted
                      ? Icons.inventory_2_outlined
                      : Icons.hourglass_top,
                  size: 18,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    data['status'] ?? "",
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    data['id'] ?? "",
                    style: const TextStyle(
                      color: Color(0xFF00C853),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),

          // Body (Product Details)
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.storefront, color: Colors.grey),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['name'] ?? "",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Text(
                                data['details'] ?? "",
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      data['price'] ?? "",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // Footer
                Row(
                  children: [
                    if (isCompleted) ...[
                      Icon(
                        Icons.receipt_long,
                        size: 16,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(width: 5),
                      Text(
                        "Receipt available",
                        style: TextStyle(color: Colors.grey[500], fontSize: 12),
                      ),
                    ] else ...[
                      const Text(
                        "Total Bill",
                        style: TextStyle(
                          color: Color(0xFF00C853),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text("|", style: TextStyle(color: Colors.grey)),
                      const SizedBox(width: 10),
                      Text(
                        data['price'] ?? "",
                        style: const TextStyle(
                          color: Color(0xFF00C853),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (isCompleted) ...[
                      const Text(
                        "Re-Order",
                        style: TextStyle(
                          color: Color(0xFF00C853),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.refresh,
                        color: Color(0xFF00C853),
                        size: 16,
                      ),
                    ] else ...[
                      const Text(
                        "Track",
                        style: TextStyle(
                          color: Color(0xFF00C853),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.chevron_right,
                        color: Color(0xFF00C853),
                        size: 20,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
