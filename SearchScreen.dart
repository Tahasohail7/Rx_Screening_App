// ignore_for_file: use_build_context_synchronously
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'OrderPlacedMessageScreen.dart';
import 'package:online_medical_store_and_rx_screening/api_constants.dart';

class SearchScreen extends StatefulWidget {
  final double userLat;
  final double userLng;
  // This now contains List<Map<String, dynamic>> like {"baseName": "Panadol", "quantity": 10}
  final List<Map<String, dynamic>> requestedMedicines;

  const SearchScreen({
    super.key,
    required this.userLat,
    required this.userLng,
    required this.requestedMedicines,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  bool _isBoundLocation = false;
  bool _isLoading = true;
  String _errorMessage = "";
  List<dynamic> _allStores = [];

  // ignore: unused_field
  late GoogleMapController _mapController;
  Set<Marker> _markers = {};

  // Updated to your local IP and API path

  @override
  void initState() {
    super.initState();
    _fetchNearbyStores();
  }

  Future<void> _fetchNearbyStores() async {
    setState(() {
      _isLoading = true;
      _errorMessage = "";
    });

    try {
      final Uri url = Uri.parse(
        "${ApiConstants.baseUrl}/Stores/NearbyWithMedicines",
      );

      // Extract just the names for the Search API's medicine search logic
      List<String> namesOnly = widget.requestedMedicines
          .map((m) => m['baseName'].toString())
          .toList();

      final Map<String, dynamic> body = {
        "userLat": widget.userLat,
        "userLng": widget.userLng,
        "radiusKm": 20.0,
        "medicineBaseNames": namesOnly,
      };

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _allStores = data;
          _updateMarkers(data);
        });
      } else {
        setState(() => _errorMessage = "Failed to load stores.");
      }
    } catch (e) {
      setState(
        () => _errorMessage = "Network error. Please check server connection.",
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateMarkers(List<dynamic> stores) {
    Set<Marker> newMarkers = {};
    newMarkers.add(
      Marker(
        markerId: const MarkerId("user_location"),
        position: LatLng(widget.userLat, widget.userLng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    );

    for (var store in stores) {
      newMarkers.add(
        Marker(
          markerId: MarkerId(store['store_id'].toString()),
          position: LatLng(
            (store['latitude'] as num).toDouble(),
            (store['longitude'] as num).toDouble(),
          ),
          consumeTapEvents: true,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
      );
    }
    setState(() => _markers = newMarkers);
  }

  // 🌟 LIVE ORDERING: Links requested quantities with store-specific medicine IDs
  Future<void> _placeLiveOrder(dynamic store) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? userIdStr = prefs.getString('userId');
      int custId = int.tryParse(userIdStr ?? "0") ?? 0;

      if (custId == 0) {
        _showSnack("Please log in to place an order.", Colors.red);
        return;
      }

      List<Map<String, dynamic>> orderItems = [];

      for (var medInStore in store['medicines']) {
        // 1. Find the requested medicine by comparing names safely
        final String storeMedName = medInStore['baseName']
            .toString()
            .trim()
            .toLowerCase();

        // 2. Look for it in our requested list
        dynamic foundRequest;
        for (var req in widget.requestedMedicines) {
          if (req['baseName'].toString().trim().toLowerCase() == storeMedName) {
            foundRequest = req;
            break;
          }
        }

        // 3. If found and store has a valid ID, add to order
        if (foundRequest != null &&
            foundRequest['quantity'] > 0 &&
            medInStore['medId'] != null) {
          orderItems.add({
            "medId": medInStore['medId'],
            "quantity": foundRequest['quantity'],
          });
        }
      }

      if (orderItems.isEmpty) {
        _showSnack(
          "Medicines not found in this store's inventory.",
          Colors.orange,
        );
        return;
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF00C853)),
        ),
      );

      var payload = {
        "custId": custId,
        "storeId": store['store_id'],
        "deliveryAddress": "Lat: ${widget.userLat}, Lng: ${widget.userLng}",
        "medicines": orderItems,
      };

      var response = await http.post(
        Uri.parse("${ApiConstants.baseUrl}/Order/PlaceDirect"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      if (Navigator.canPop(context)) Navigator.pop(context);

      if (response.statusCode == 200) {
        // 🌟 Get the orderId from the response body
        final responseData = jsonDecode(response.body);
        int newOrderId = responseData['orderId'];

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => OrderPlacedMessageScreen(
              orderId: newOrderId,
            ), // 🌟 Pass it here
          ),
        );
      } else {
        _showSnack("Order failed: ${response.body}", Colors.red);
      }
    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      _showSnack("Error: $e", Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    List<dynamic> displayedStores = _allStores;
    if (_isBoundLocation) {
      displayedStores = _allStores
          .where((store) => store['isSpecialOrder'] == false)
          .toList();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          "Explore",
          style: TextStyle(
            color: Color(0xFF002333),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(widget.userLat, widget.userLng),
                zoom: 13.0,
              ),
              gestureRecognizers:
                  const <Factory<OneSequenceGestureRecognizer>>{},
              onMapCreated: (controller) => _mapController = controller,
              markers: _markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Search Results (${displayedStores.length})",
                      style: const TextStyle(
                        color: Color(0xFF00C853),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Nearby Pharmacies",
                          style: TextStyle(
                            color: Color(0xFF002333),
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        Row(
                          children: [
                            Checkbox(
                              value: _isBoundLocation,
                              activeColor: const Color(0xFF00C853),
                              onChanged: (bool? val) => setState(
                                () => _isBoundLocation = val ?? false,
                              ),
                            ),
                            const Text(
                              "Within 20Km",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF00C853),
                              ),
                            )
                          : _errorMessage.isNotEmpty
                          ? Center(
                              child: Text(
                                _errorMessage,
                                style: const TextStyle(color: Colors.red),
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: displayedStores.length,
                              itemBuilder: (context, index) {
                                final store = displayedStores[index];
                                final distance =
                                    (store['distanceKm'] as num?)?.toDouble() ??
                                    0.0;
                                return _buildPharmacyCard(store, distance);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPharmacyCard(dynamic store, double dist) {
    bool isSpecial = store['isSpecialOrder'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            height: 70,
            width: 70,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.storefront, color: Colors.grey),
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
                        store['name'] ?? "Unknown",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      "${dist.toStringAsFixed(1)}km",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00C853),
                      ),
                    ),
                  ],
                ),
                Text(
                  isSpecial
                      ? "${store['location']} (Special Order)"
                      : store['location'],
                  style: TextStyle(
                    color: isSpecial ? Colors.orange : Colors.grey[500],
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    height: 35,
                    width: 100,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () => _placeLiveOrder(store),
                      child: const Text(
                        "order",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper to show messages to the user
  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating, // Optional: makes it look modern
      ),
    );
  }
}
