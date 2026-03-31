import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '/services/location_service.dart';
import '/services/checkin_service.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.title});
  final String title;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();

  String locationText = 'Tap "Refresh Location" to start.';
  double? currentLat;
  double? currentLng;

  double? previousLat;
  double? previousLng;
  String previousFairName = '-';
  String previousAddress = '-';

  String statusText = 'Not At Fair';
  Map<String, dynamic>? nearestFair;
  int totalPoints = 0;
  bool _isLoading = false;

  final List<Map<String, dynamic>> fairs = [
    {
      "name": "Education Fair",
      "location": "Southern University College",
      "lat": 1.533333,
      "lng": 103.681667,
      "radius": 200.0,
      "points": 10,
    },
    {
      "name": "Career Expo",
      "location": "UTM Johor Bahru",
      "lat": 1.558433,
      "lng": 103.638367,
      "radius": 200.0,
      "points": 15,
    },
    {
      "name": "Job Fair",
      "location": "Sutera Mall",
      "lat": 1.517651,
      "lng": 103.671549,
      "radius": 200.0,
      "points": 20,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadTotalPoints();
    _loadPreviousLocation();
    _getLocation();
  }

  Future<void> _loadTotalPoints() async {
    final points = await CheckInService.getTotalPoints();
    setState(() => totalPoints = points);
  }

  Future<void> _loadPreviousLocation() async {
    final lastCheckIn = await CheckInService.getLastCheckIn();

    if (lastCheckIn != null) {
      setState(() {
        previousLat = lastCheckIn["latitude"] != null
            ? (lastCheckIn["latitude"] as num).toDouble()
            : null;
        previousLng = lastCheckIn["longitude"] != null
            ? (lastCheckIn["longitude"] as num).toDouble()
            : null;
        previousFairName = lastCheckIn["fairName"] ?? "-";
        previousAddress = (lastCheckIn["address"] != null &&
                lastCheckIn["address"].toString().trim().isNotEmpty)
            ? lastCheckIn["address"]
            : "Address unavailable";
      });
    }
  }

  Map<String, dynamic> _findNearestFair(double userLat, double userLng) {
    Map<String, dynamic> nearest = fairs.first;
    double minDistance = _locationService.calculateDistance(
      userLat,
      userLng,
      nearest["lat"],
      nearest["lng"],
    );

    for (var fair in fairs) {
      double distance = _locationService.calculateDistance(
        userLat,
        userLng,
        fair["lat"],
        fair["lng"],
      );
      if (distance < minDistance) {
        minDistance = distance;
        nearest = fair;
      }
    }
    return nearest;
  }

  Future<void> _getLocation() async {
    setState(() {
      _isLoading = true;
      locationText = "Getting location...";
      statusText = "Checking...";
    });

    try {
      final position = await _locationService.getCurrentLocation();
      String address = await _locationService.getAddressFromCoordinates(position);

      if (address.trim().isEmpty || address == "Address unavailable") {
        address =
            "Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)}";
      }

      final fair = _findNearestFair(position.latitude, position.longitude);
      final isAtFair = _locationService.isWithinRadius(
        position.latitude,
        position.longitude,
        fair["lat"],
        fair["lng"],
        fair["radius"],
      );

      setState(() {
        currentLat = position.latitude;
        currentLng = position.longitude;
        locationText = address;
        nearestFair = fair;
        statusText = isAtFair ? "At Fair" : "Not At Fair";
        _isLoading = false;
      });

      _mapController.move(
        LatLng(position.latitude, position.longitude),
        15,
      );
    } catch (e) {
      setState(() {
        locationText = "Error getting location";
        statusText = "Unable to validate";
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _joinFair() async {
    if (currentLat == null || currentLng == null || nearestFair == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location not ready. Please refresh.")),
      );
      return;
    }

    final isAtFair = _locationService.isWithinRadius(
      currentLat!,
      currentLng!,
      nearestFair!["lat"],
      nearestFair!["lng"],
      nearestFair!["radius"],
    );

    if (!isAtFair) {
      setState(() => statusText = "Not At Fair");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Join Fair Unsuccessful: Outside Fair Area"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final alreadyJoined =
        await CheckInService.hasCheckedInToday(nearestFair!["name"]);
    if (alreadyJoined) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You have already joined this fair today."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await CheckInService.addCheckIn(
      nearestFair!["name"],
      nearestFair!["location"],
      nearestFair!["points"],
      address: locationText,
      latitude: currentLat,
      longitude: currentLng,
    );

    final updatedPoints = await CheckInService.getTotalPoints();

    setState(() {
      statusText = "At Fair";
      totalPoints = updatedPoints;
      previousLat = currentLat;
      previousLng = currentLng;
      previousFairName = nearestFair!["name"];
      previousAddress = locationText;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Joined ${nearestFair!["name"]}! +${nearestFair!["points"]} pts",
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fairLat = nearestFair?["lat"] ?? 1.5584;
    final fairLng = nearestFair?["lng"] ?? 103.6578;
    final fairRadius = (nearestFair?["radius"] ?? 200.0) as double;
    final isAtFair = statusText == "At Fair";

    final distanceText =
        (currentLat != null && currentLng != null && nearestFair != null)
            ? _locationService
                .calculateDistance(
                  currentLat!,
                  currentLng!,
                  fairLat,
                  fairLng,
                )
                .toStringAsFixed(2)
            : "0.00";

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'View History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HistoryScreen()),
            ).then((_) {
              _loadTotalPoints();
              _loadPreviousLocation();
            }),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopSummaryCard(
              totalPoints: totalPoints,
              statusText: statusText,
              isAtFair: isAtFair,
            ),
            const SizedBox(height: 16),

            Container(
              height: 250,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(
                        currentLat ?? fairLat,
                        currentLng ?? fairLng,
                      ),
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                        userAgentPackageName:
                            'com.example.fair_participation_app',
                      ),
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(fairLat, fairLng),
                            radius: fairRadius,
                            useRadiusInMeter: true,
                            color: const Color(0xFF2563EB).withOpacity(0.18),
                            borderColor: const Color(0xFF2563EB),
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          ...fairs.map(
                            (fair) => Marker(
                              point: LatLng(fair["lat"], fair["lng"]),
                              width: 34,
                              height: 34,
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFF16A34A),
                                size: 34,
                              ),
                            ),
                          ),
                          if (currentLat != null && currentLng != null)
                            Marker(
                              point: LatLng(currentLat!, currentLng!),
                              width: 38,
                              height: 38,
                              child: const Icon(
                                Icons.person_pin_circle_rounded,
                                color: Color(0xFFDC2626),
                                size: 38,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FilledButton.icon(
                      onPressed: _isLoading ? null : _getLocation,
                      icon: const Icon(Icons.my_location_rounded),
                      label: Text(_isLoading ? "Loading..." : "Refresh"),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _SectionCard(
              title: "Current Address",
              icon: Icons.place_rounded,
              child: Text(
                locationText,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF334155),
                ),
              ),
            ),
            const SizedBox(height: 14),

            _SectionCard(
              title: "Current & Previous Position",
              icon: Icons.pin_drop_rounded,
              child: Column(
                children: [
                  _DetailRow(
                    label: "Current",
                    value: currentLat != null && currentLng != null
                        ? "${currentLat!.toStringAsFixed(6)}, ${currentLng!.toStringAsFixed(6)}"
                        : "-",
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    label: "Previous",
                    value: previousLat != null && previousLng != null
                        ? "${previousLat!.toStringAsFixed(6)}, ${previousLng!.toStringAsFixed(6)}"
                        : "-",
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    label: "Last Fair",
                    value: previousFairName,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            _SectionCard(
              title: "Previous Address",
              icon: Icons.history_toggle_off_rounded,
              child: Text(
                previousAddress,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF334155),
                ),
              ),
            ),
            const SizedBox(height: 14),

            _SectionCard(
              title: "Nearest Fair Information",
              icon: Icons.event_note_rounded,
              child: nearestFair == null
                  ? const Text(
                      "No fair detected yet.",
                      style: TextStyle(color: Color(0xFF64748B)),
                    )
                  : Column(
                      children: [
                        _DetailRow(
                          label: "Fair Name",
                          value: nearestFair!["name"],
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          label: "Location",
                          value: nearestFair!["location"],
                        ),
                        const SizedBox(height: 10),
                        _DetailRow(
                          label: "Points",
                          value: "${nearestFair!["points"]} pts",
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),

            _SectionCard(
              title: "Distance & Validation",
              icon: Icons.radar_rounded,
              child: Column(
                children: [
                  _DetailRow(
                    label: "Distance",
                    value: "$distanceText meter",
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(
                    label: "Status",
                    value: statusText,
                    valueColor: isAtFair
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFDC2626),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _joinFair,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text("Join Fair"),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                ).then((_) {
                  _loadTotalPoints();
                  _loadPreviousLocation();
                }),
                icon: const Icon(Icons.history_rounded),
                label: const Text("View History"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopSummaryCard extends StatelessWidget {
  final int totalPoints;
  final String statusText;
  final bool isAtFair;

  const _TopSummaryCard({
    required this.totalPoints,
    required this.statusText,
    required this.isAtFair,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Total Points Earned",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$totalPoints pts",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isAtFair
                  ? const Color(0xFFDCFCE7)
                  : Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: isAtFair ? const Color(0xFF166534) : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}