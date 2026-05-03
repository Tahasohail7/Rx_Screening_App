// ignore_for_file: no_logic_in_create_state
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'OrderStatusScreen.dart';
import 'HomeScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class OrderPlacedMessageScreen extends StatefulWidget {
  final int orderId;

  const OrderPlacedMessageScreen({super.key, required this.orderId});

  @override
  State<OrderPlacedMessageScreen> createState() =>
      _OrderPlacedMessageScreenState();
}

class _OrderPlacedMessageScreenState extends State<OrderPlacedMessageScreen> {
  // 🌟 Unified naming to match your API structure

  bool _isLoading = true;
  Map<String, dynamic>? _orderDetail;

  @override
  void initState() {
    super.initState();
    _fetchOrderDetails();
  }

  Future<void> _fetchOrderDetails() async {
    try {
      // 🌟 Fixed: Changed _apiUrl to _baseUrl to match your variable declaration
      final response = await http.get(
        Uri.parse(
          "${ApiConstants.orderdetailEndpoint}?orderId=${widget.orderId}",
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          _orderDetail = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching receipt: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.home_outlined,
            color: Color(0xFF002333),
            size: 28,
          ),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
              (route) => false,
            );
          },
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C853)),
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.shopping_basket_outlined,
                      size: 80,
                      color: Color(0xFF00C853),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Order Placed Successfully",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF00C853),
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // --- DYNAMIC RECEIPT CARD ---
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5F5),
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long,
                                color: Colors.grey[600],
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Order # OID-${_orderDetail?['order_id'] ?? widget.orderId}",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 30, thickness: 1),

                          _buildDetailRow(
                            "Status:",
                            _orderDetail?['status']?.toString().toUpperCase() ??
                                "PENDING",
                          ),
                          _buildDetailRow(
                            "Delivery to:",
                            _orderDetail?['location'] ?? "Current Location",
                          ),
                          _buildDetailRow(
                            "Pick From:",
                            _orderDetail?['storeName'] ?? "Medical Store",
                          ),
                          _buildDetailRow(
                            "Total Bill:",
                            "Rs. ${_orderDetail?['total_bill'] ?? '0'}",
                          ),
                          _buildDetailRow(
                            "Rider Details:",
                            _orderDetail?['rider'] == null
                                ? "Pending Assignment"
                                : _orderDetail!['rider']['name'],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00C853),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OrderStatusScreen(
                                orderId: widget.orderId,
                              ), // 🌟 Pass ID here
                            ),
                          );
                        },
                        child: const Text(
                          "See Order Status",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailRow(String key, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              key,
              style: TextStyle(
                color: Colors.grey[800],
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey[800],
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
