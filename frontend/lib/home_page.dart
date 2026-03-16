import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'report_page.dart';
import 'dart:convert';
import 'config.dart';

class HomePage extends StatefulWidget {
  final String token;
  HomePage({required this.token});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final MapController _mapController = MapController();
  List<Map<String, dynamic>> userReports = [];
  List<Marker> issueMarkers = [];
  LatLng? _mapCenter; // nullable because location async

  @override
  void initState() {
    super.initState();
    _initLocationAndReports();
  }

  Future<void> _initLocationAndReports() async {
    try {
      final pos = await _determinePosition();
      final userLoc = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _mapCenter = userLoc;
      });

      // Move map after first frame rendered
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(userLoc, 16.0);
      });

      await fetchUserReports();
    } catch (e) {
      final fallbackLoc = LatLng(12.9716, 77.5946);
      setState(() {
        _mapCenter = fallbackLoc;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(fallbackLoc, 16.0);
      });
      await fetchUserReports();
    }
  }

  Future<Position> _determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services disabled');

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied)
        throw Exception('Location permission denied');
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission permanently denied');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 10),
    );
  }

  Future<void> fetchUserReports() async {
    final response = await http.get(
      Uri.parse('${Configurl.apiBaseUrl}/api/reports'),
      headers: {'Authorization': 'Bearer ${widget.token}'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      setState(() {
        userReports = List<Map<String, dynamic>>.from(data);
        issueMarkers = userReports.map((report) {
          final lat = double.parse(report['latitude'].toString());
          final lng = double.parse(report['longitude'].toString());
          return Marker(
            width: 40,
            height: 40,
            point: LatLng(lat, lng),
            child: Icon(Icons.location_on, color: Colors.redAccent, size: 40),
          );
        }).toList();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load reports'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('CityZen', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('Report. Track. Resolve.', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.grey[600])),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 280,
                      width: double.infinity,
                      child: _mapCenter == null
                          ? const Center(child: CircularProgressIndicator())
                          : FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: _mapCenter ?? LatLng(12.9716, 77.5946),
                                initialZoom: 16,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.example.civic_issue_app',
                                ),
                                MarkerLayer(
                                  markers: [
                                    if (_mapCenter != null)
                                      Marker(
                                        width: 80,
                                        height: 60,
                                        point: _mapCenter!,
                                        child: SizedBox(
                                          width: 80,
                                          height: 60,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.person_pin_circle, color: Colors.blue, size: 30),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.85), borderRadius: BorderRadius.circular(6)),
                                                child: const Text('You are here', style: TextStyle(color: Colors.white, fontSize: 10), overflow: TextOverflow.ellipsis),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ...issueMarkers,
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Hero(
                        tag: 'reportFAB',
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ReportPage(token: widget.token)),
                            ).then((_) => _initLocationAndReports());
                          },
                          style: ElevatedButton.styleFrom(
                            fixedSize: const Size(120, 120),
                            shape: const CircleBorder(),
                            side: const BorderSide(color: Colors.teal, width: 2),
                            backgroundColor: Colors.white,
                            elevation: 8,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.add, color: Colors.teal, size: 36),
                              SizedBox(height: 6),
                              Text('REPORT', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('My Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: fetchUserReports,
                    icon: const Icon(Icons.refresh),
                  )
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: fetchUserReports,
                child: userReports.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Center(child: Text('No reports submitted yet.')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: userReports.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final report = userReports[index];
                          return TweenAnimationBuilder<double>(
                            duration: Duration(milliseconds: 250 + (index * 40)),
                            tween: Tween(begin: 0.95, end: 1),
                            curve: Curves.easeOutBack,
                            builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {},
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          gradient: const LinearGradient(colors: [Color(0xFF6750A4), Color(0xFF00BFA6)]),
                                        ),
                                        child: Center(child: reportIcon(report['type'])),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(report['description'] ?? 'No Description', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 4),
                                            Text(report['created_at'] ?? '', style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _statusColor((report['status'] ?? 'Pending') as String).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          (report['status'] ?? 'Pending') as String,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _statusColor((report['status'] ?? 'Pending') as String),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: null,
    );
  }

  Widget reportIcon(String? type) {
    switch (type) {
      case 'road':
        return const Icon(Icons.construction, color: Colors.black);
      case 'streetlight':
        return Icon(Icons.lightbulb_outline, color: Colors.yellow[700]);
      case 'bin':
        return const Icon(Icons.delete_outline, color: Colors.green);
      default:
        return const Icon(Icons.report_problem, color: Colors.red);
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.green;
      case 'in progress':
      case 'processing':
        return Colors.orange;
      case 'pending':
      default:
        return Colors.blueGrey;
    }
  }
}
