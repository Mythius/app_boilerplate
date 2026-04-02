import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';

enum _MapLayer { street, satellite }

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _pin;
  bool _confirmed = false;
  _MapLayer _layer = _MapLayer.street;
  final _mapController = MapController();
  final _searchController = SearchController();

  // Nominatim geocoding – no API key required
  Future<List<_Place>> _search(String query) async {
    if (query.trim().isEmpty) return [];
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'json',
      'limit': '5',
    });
    final response = await http.get(uri, headers: {'User-Agent': 'com.example.appBoilerplate'});
    if (response.statusCode != 200) return [];
    final List<dynamic> data = jsonDecode(response.body);
    return data
        .map((e) => _Place(
              name: e['display_name'] as String,
              lat: double.parse(e['lat'] as String),
              lng: double.parse(e['lon'] as String),
            ))
        .toList();
  }

  void _moveTo(LatLng point) {
    setState(() { _pin = point; _confirmed = false; });
    _mapController.move(point, 14);
    _searchController.closeView('');
  }

  void _onTap(TapPosition _, LatLng point) => setState(() { _pin = point; _confirmed = false; });

  bool _locating = false;

  Future<void> _confirmPin() async {
    setState(() => _confirmed = true);
    final ok = await ApiService.postJson({
      'pin': {'lat': _pin!.latitude, 'lng': _pin!.longitude},
    });
    if (mounted) ApiService.showResult(context, ok, 'pin location');
  }

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() { _pin = point; _confirmed = false; });
      _mapController.move(point, 15);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  String get _tileUrl => _layer == _MapLayer.street
      ? 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'
      : 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pin Drop Map')),
      floatingActionButton: FloatingActionButton(
        onPressed: _locating ? null : _goToMyLocation,
        tooltip: 'My location',
        child: _locating
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.my_location),
      ),
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(37.7749, -122.4194),
              initialZoom: 12,
              onTap: _onTap,
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl,
                userAgentPackageName: 'com.example.appBoilerplate',
              ),
              if (_pin != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pin!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                    ),
                  ],
                ),
            ],
          ),

          // ── Search bar ───────────────────────────────────────────────────
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: SearchAnchor(
              searchController: _searchController,
              builder: (context, controller) => SearchBar(
                controller: controller,
                hintText: 'Search location…',
                leading: const Icon(Icons.search),
                trailing: [
                  if (controller.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        controller.clear();
                        setState(() {});
                      },
                    ),
                ],
                onTap: controller.openView,
                onChanged: (_) => controller.openView(),
              ),
              suggestionsBuilder: (context, controller) async {
                final places = await _search(controller.text);
                if (places.isEmpty) {
                  return [
                    const ListTile(
                      leading: Icon(Icons.search_off),
                      title: Text('No results found'),
                    )
                  ];
                }
                return places.map((p) => ListTile(
                      leading: const Icon(Icons.place),
                      title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => _moveTo(LatLng(p.lat, p.lng)),
                    ));
              },
            ),
          ),

          // ── Layer toggle ─────────────────────────────────────────────────
          Positioned(
            top: 72,
            right: 12,
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _LayerButton(
                      icon: Icons.map,
                      label: 'Street',
                      selected: _layer == _MapLayer.street,
                      onTap: () => setState(() => _layer = _MapLayer.street),
                    ),
                    const Divider(height: 1),
                    _LayerButton(
                      icon: Icons.satellite_alt,
                      label: 'Satellite',
                      selected: _layer == _MapLayer.satellite,
                      onTap: () => setState(() => _layer = _MapLayer.satellite),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Pin info card ────────────────────────────────────────────────
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _pin == null
                    ? const Text('Tap on the map or search to drop a pin')
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.location_pin,
                                  color: _confirmed ? Colors.green : Colors.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _confirmed ? 'Location confirmed' : 'Pin dropped',
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    Text(
                                      'Lat ${_pin!.latitude.toStringAsFixed(5)},  '
                                      'Lng ${_pin!.longitude.toStringAsFixed(5)}',
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() { _pin = null; _confirmed = false; }),
                              ),
                            ],
                          ),
                          if (!_confirmed) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _confirmPin,
                                icon: const Icon(Icons.check),
                                label: const Text('Done'),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LayerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LayerButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Theme.of(context).colorScheme.primary : Colors.grey;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }
}

class _Place {
  final String name;
  final double lat;
  final double lng;

  const _Place({required this.name, required this.lat, required this.lng});
}
