import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/glass_card.dart';
import '../widgets/primary_button.dart';
import 'zero_fir_screen.dart';

class JurisdictionAssistantScreen extends StatefulWidget {
  final String? email;
  final String? initialIncidentState;
  final String? initialIncidentDistrict;
  final String? initialIncidentCity;
  final String? initialIncidentAddress;
  final String? initialIncidentDateTime;
  final bool returnSelectionOnConfirm;

  const JurisdictionAssistantScreen({
    super.key,
    this.email,
    this.initialIncidentState,
    this.initialIncidentDistrict,
    this.initialIncidentCity,
    this.initialIncidentAddress,
    this.initialIncidentDateTime,
    this.returnSelectionOnConfirm = false,
  });

  @override
  State<JurisdictionAssistantScreen> createState() =>
      _JurisdictionAssistantScreenState();
}

class _JurisdictionAssistantScreenState
    extends State<JurisdictionAssistantScreen> {
  // A. Incident Location Controllers
  final _incStateCtrl = TextEditingController();
  final _incDistrictCtrl = TextEditingController();
  final _incCityCtrl = TextEditingController();
  final _incLocalityCtrl = TextEditingController();
  final _incAddressCtrl = TextEditingController();
  final _incDateTimeCtrl = TextEditingController();
  LatLng? _incidentPin;

  // B. Current User Location Controllers (strictly optional, never inferred into A)
  final _curLocationCtrl = TextEditingController();
  double? _curGpsLat;
  double? _curGpsLng;
  bool _fetchingGps = false;

  // C. Reporting Police Station Controllers
  final _repStateCtrl = TextEditingController();
  final _repDistrictCtrl = TextEditingController();
  final _repCityCtrl = TextEditingController();
  final _repStationCtrl = TextEditingController();
  final _repAddressCtrl = TextEditingController();

  final MapController _mapController = MapController();

  List<Map<String, dynamic>> _regions = [];
  List<Map<String, dynamic>> _directoryStations = [];
  Map<String, dynamic>? _checkResult;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _incStateCtrl.text = widget.initialIncidentState ?? '';
    _incDistrictCtrl.text = widget.initialIncidentDistrict ?? '';
    _incCityCtrl.text = widget.initialIncidentCity ?? '';
    _incAddressCtrl.text = widget.initialIncidentAddress ?? '';
    _incDateTimeCtrl.text = widget.initialIncidentDateTime ?? '';
    _loadReferenceDirectories();
  }

  @override
  void dispose() {
    _incStateCtrl.dispose();
    _incDistrictCtrl.dispose();
    _incCityCtrl.dispose();
    _incLocalityCtrl.dispose();
    _incAddressCtrl.dispose();
    _incDateTimeCtrl.dispose();
    _curLocationCtrl.dispose();
    _repStateCtrl.dispose();
    _repDistrictCtrl.dispose();
    _repCityCtrl.dispose();
    _repStationCtrl.dispose();
    _repAddressCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadReferenceDirectories() async {
    final statesRes = await ApiService.getJurisdictionStates();
    final stationsRes = await ApiService.getJurisdictionStations();
    if (!mounted) return;
    setState(() {
      if (statesRes['status'] == 'success' && statesRes['regions'] is List) {
        _regions = List<Map<String, dynamic>>.from(statesRes['regions']);
      }
      if (stationsRes['status'] == 'success' && stationsRes['stations'] is List) {
        _directoryStations = List<Map<String, dynamic>>.from(stationsRes['stations']);
      }
    });
  }

  Future<void> _fetchOptionalGps() async {
    setState(() => _fetchingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack("Location services are disabled on this device.", isError: true);
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _showSnack("Location permission declined. You may enter current location manually or leave blank.", isError: true);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      setState(() {
        _curGpsLat = pos.latitude;
        _curGpsLng = pos.longitude;
        _curLocationCtrl.text =
            "GPS (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})";
      });
      _showSnack("Current GPS recorded solely for reference (incident location stays unchanged).");
    } catch (e) {
      _showSnack("Unable to read GPS coordinates: $e", isError: true);
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<void> _openPinPickerDialog() async {
    LatLng tempPin = _incidentPin ?? const LatLng(19.0760, 72.8777);
    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Tap Map to Set Incident Pin",
                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Pin only the actual incident location—do not use current GPS unless the incident happened here.",
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 280,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: tempPin,
                            initialZoom: 11,
                            onTap: (_, pt) => setDialogState(() => tempPin = pt),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.truefile.app',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: tempPin,
                                  width: 40,
                                  height: 40,
                                  child: const Icon(Icons.location_on, color: Color(0xFFEF4444), size: 36),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Selected: ${tempPin.latitude.toStringAsFixed(5)}, ${tempPin.longitude.toStringAsFixed(5)}",
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() => _incidentPin = null);
                              Navigator.pop(ctx);
                            },
                            child: const Text("Clear Pin"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0B0F19),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              setState(() => _incidentPin = tempPin);
                              Navigator.pop(ctx);
                            },
                            child: const Text("Use Pin"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickReportingStationFromDirectory() async {
    if (_directoryStations.isEmpty) {
      await _loadReferenceDirectories();
    }
    if (!mounted) return;
    String searchQ = '';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = _directoryStations.where((s) {
              if (searchQ.isEmpty) return true;
              final hay =
                  "${s['police_station']} ${s['city_town']} ${s['district']} ${s['state']}".toLowerCase();
              return hay.contains(searchQ.toLowerCase());
            }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              maxChildSize: 0.9,
              builder: (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Verified Police Station Directory",
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: InputDecoration(
                        hintText: "Search city, district, or station (e.g., Nashik, Mumbai)",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        isDense: true,
                      ),
                      onChanged: (v) => setModalState(() => searchQ = v),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final st = filtered[idx];
                          return ListTile(
                            leading: const Icon(Icons.local_police_outlined, color: Color(0xFF0F172A)),
                            title: Text(st['police_station'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text("${st['city_town']}, ${st['district']}, ${st['state']}\n${st['address'] ?? ''}", style: const TextStyle(fontSize: 12)),
                            isThreeLine: true,
                            onTap: () {
                              setState(() {
                                _repStateCtrl.text = st['state'] ?? '';
                                _repDistrictCtrl.text = st['district'] ?? '';
                                _repCityCtrl.text = st['city_town'] ?? '';
                                _repStationCtrl.text = st['police_station'] ?? '';
                                _repAddressCtrl.text = st['address'] ?? '';
                              });
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _runJurisdictionCheck() async {
    if (_incStateCtrl.text.trim().isEmpty &&
        _incDistrictCtrl.text.trim().isEmpty &&
        _incCityCtrl.text.trim().isEmpty &&
        _incLocalityCtrl.text.trim().isEmpty) {
      _showSnack("Enter at least State, District, City/Town, or Locality under Section A (Incident Location).", isError: true);
      return;
    }

    setState(() => _isChecking = true);
    final res = await ApiService.checkJurisdiction(
      incidentLocation: {
        "state": _incStateCtrl.text.trim(),
        "district": _incDistrictCtrl.text.trim(),
        "city_town": _incCityCtrl.text.trim(),
        "locality": _incLocalityCtrl.text.trim(),
        "full_address": _incAddressCtrl.text.trim(),
        "incident_date_time": _incDateTimeCtrl.text.trim(),
        if (_incidentPin != null) "lat": _incidentPin!.latitude,
        if (_incidentPin != null) "lng": _incidentPin!.longitude,
      },
      currentUserLocation: {
        if (_curGpsLat != null) "lat": _curGpsLat,
        if (_curGpsLng != null) "lng": _curGpsLng,
        if (_curLocationCtrl.text.trim().isNotEmpty) "address": _curLocationCtrl.text.trim(),
      },
      reportingStation: {
        "state": _repStateCtrl.text.trim(),
        "district": _repDistrictCtrl.text.trim(),
        "intended_reporting_location": _repCityCtrl.text.trim(),
        "police_station": _repStationCtrl.text.trim(),
        "address": _repAddressCtrl.text.trim(),
      },
    );

    if (!mounted) return;
    setState(() {
      _isChecking = false;
      if (res['status'] == 'success') {
        _checkResult = res;
      }
    });

    if (res['status'] != 'success') {
      _showSnack(res['message'] ?? 'Jurisdiction check failed', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stateNames = _regions.map((r) => r['state'].toString()).toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F19),
        foregroundColor: Colors.white,
        title: const Text(
          "Smart Jurisdiction Assistant",
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Informational Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: Color(0xFF1D4ED8), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Identifies the likely competent station from your Incident Location while preserving your right to Zero FIR at another station. Mismatches NEVER block complaint drafting.",
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF1E3A8A), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // SECTION A: INCIDENT LOCATION
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader("A. Incident Location (Required for Competence Check)", Icons.place_rounded, const Color(0xFFEF4444)),
                  const SizedBox(height: 12),
                  _buildStateAutocomplete(_incStateCtrl, "Incident State", stateNames),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _incDistrictCtrl,
                          labelText: "District",
                          hintText: "e.g., Mumbai Suburban",
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTextField(
                          controller: _incCityCtrl,
                          labelText: "City / Town",
                          hintText: "e.g., Mumbai",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _incLocalityCtrl,
                    labelText: "Locality / Area",
                    hintText: "e.g., Andheri West / Dadar",
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _incAddressCtrl,
                    labelText: "Full Incident Address",
                    hintText: "Street, landmark, nearest building",
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _incDateTimeCtrl,
                    labelText: "Incident Date & Time",
                    hintText: "DD-MM-YYYY, e.g. 06-12-2026 18:30",
                    prefixIcon: Icons.schedule_rounded,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openPinPickerDialog,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: Text(
                      _incidentPin == null
                          ? "Set Optional Map Pin for Incident Site"
                          : "Pin Set: ${_incidentPin!.latitude.toStringAsFixed(4)}, ${_incidentPin!.longitude.toStringAsFixed(4)}",
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // SECTION B: CURRENT USER LOCATION
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader("B. Current User Location (Optional)", Icons.my_location_rounded, const Color(0xFF0EA5E9)),
                  const SizedBox(height: 6),
                  const Text(
                    "Optional GPS/manual location for your context only. TrueFile NEVER assumes your incident occurred at your current GPS.",
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _curLocationCtrl,
                    labelText: "Current Location (GPS or Manual City)",
                    hintText: "Leave empty or tap GPS button",
                    prefixIcon: Icons.gps_fixed_rounded,
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _fetchingGps ? null : _fetchOptionalGps,
                    icon: _fetchingGps
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.location_searching_rounded, size: 18),
                    label: Text(_fetchingGps ? "Reading GPS..." : "Use Device GPS (Permission-Based)"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // SECTION C: REPORTING POLICE STATION
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _sectionHeader("C. Intended Reporting Station", Icons.local_police_rounded, const Color(0xFFF59E0B)),
                      ),
                      TextButton(
                        onPressed: _pickReportingStationFromDirectory,
                        child: const Text("Pick Station"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildStateAutocomplete(_repStateCtrl, "Reporting State", stateNames),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _repDistrictCtrl,
                          labelText: "Reporting District",
                          hintText: "e.g., Nashik",
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTextField(
                          controller: _repCityCtrl,
                          labelText: "Intended Reporting City",
                          hintText: "e.g., Nashik",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _repStationCtrl,
                    labelText: "Police Station Name",
                    hintText: "e.g., Sarkarwada Police Station",
                  ),
                  const SizedBox(height: 10),
                  CustomTextField(
                    controller: _repAddressCtrl,
                    labelText: "Station Address (Optional)",
                    hintText: "Road / locality",
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            PrimaryButton(
              onPressed: _isChecking ? null : _runJurisdictionCheck,
              isLoading: _isChecking,
              text: "Analyze Jurisdiction & Compare Locations",
              icon: Icons.compare_arrows_rounded,
            ),

            if (_checkResult != null) ...[
              const SizedBox(height: 20),
              _buildResultsSection(_checkResult!),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStateAutocomplete(
    TextEditingController controller,
    String label,
    List<String> suggestions,
  ) {
    return Autocomplete<String>(
      optionsBuilder: (val) {
        if (val.text.isEmpty) return suggestions;
        return suggestions.where((s) => s.toLowerCase().contains(val.text.toLowerCase()));
      },
      onSelected: (selection) => controller.text = selection,
      fieldViewBuilder: (ctx, textCtrl, focusNode, onSubmit) {
        if (textCtrl.text != controller.text && controller.text.isNotEmpty && textCtrl.text.isEmpty) {
          textCtrl.text = controller.text;
        }
        return TextField(
          controller: textCtrl,
          focusNode: focusNode,
          onChanged: (v) => controller.text = v,
          decoration: InputDecoration(
            labelText: label,
            hintText: "Type state (e.g. Maharashtra, Delhi)",
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
    );
  }

  Widget _buildResultsSection(Map<String, dynamic> res) {
    final bool mismatch = res['mismatch_detected'] == true;
    final String warningText = res['informational_warning']?.toString() ?? '';
    final rec = res['recommended_competent_station'] as Map<String, dynamic>?;
    final markersMap = res['map_markers'] as Map<String, dynamic>? ?? {};

    final markers = <Marker>[];
    LatLng center = const LatLng(20.5937, 78.9629);

    void addMarkerFromMap(String key, Color color, IconData icon, String shortTag) {
      final item = markersMap[key] as Map<String, dynamic>?;
      if (item == null || item['lat'] == null || item['lng'] == null) return;
      final pt = LatLng((item['lat'] as num).toDouble(), (item['lng'] as num).toDouble());
      center = pt;
      markers.add(
        Marker(
          point: pt,
          width: 110,
          height: 54,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  shortTag,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, color: color, size: 28),
            ],
          ),
        ),
      );
    }

    addMarkerFromMap('incident_location', const Color(0xFFEF4444), Icons.location_on, "Incident");
    addMarkerFromMap('reporting_station', const Color(0xFFF59E0B), Icons.local_police, "Reporting");
    addMarkerFromMap('recommended_station', const Color(0xFF10B981), Icons.verified_user, "Competent");

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mismatch)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF59E0B), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Location Mismatch – Zero FIR Guidance Available",
                        style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF92400E)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  warningText,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF78350F), height: 1.45),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF10B981)),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Color(0xFF059669)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Incident area and intended reporting location align at city/district directory level. Confirm exact beat limits locally.",
                    style: TextStyle(fontSize: 13, color: Color(0xFF065F46)),
                  ),
                ),
              ],
            ),
          ),

        if (rec != null)
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Recommended Likely Competent Station",
                  style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 6),
                Text(
                  rec['police_station'] ?? '',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF0B0F19)),
                ),
                Text(
                  "${rec['address'] ?? ''} (${rec['city_town']}, ${rec['district']}, ${rec['state']})",
                  style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(
                      label: Text(res['confidence_label'] ?? 'Directory Reference', style: const TextStyle(fontSize: 11)),
                      backgroundColor: const Color(0xFFF1F5F9),
                    ),
                    if (rec['helpline'] != null)
                      Chip(
                        label: Text("Helpline: ${rec['helpline']}", style: const TextStyle(fontSize: 11)),
                        backgroundColor: const Color(0xFFE0F2FE),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  res['nearest_station_disclaimer'] ?? '',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 4),
                Text(
                  res['data_limitations'] ?? '',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),

        const SizedBox(height: 14),
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Jurisdiction Map (Incident vs Recommended vs Reporting)",
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 230,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: markers.length > 1 ? 6.5 : 11,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.truefile.app',
                      ),
                      if (markers.isNotEmpty) MarkerLayer(markers: markers),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),
        if (mismatch)
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ZeroFirScreen(
                    email: widget.email,
                    initialTab: 0,
                    prefillReceivingStation: _repStationCtrl.text.trim(),
                    prefillTransferDestination: rec?['police_station']?.toString(),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text("Continue with Zero FIR Guidance & Tracker"),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF92400E),
              side: const BorderSide(color: Color(0xFFF59E0B)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        const SizedBox(height: 10),
        if (widget.returnSelectionOnConfirm)
          PrimaryButton(
            onPressed: () => Navigator.pop(context, _checkResult),
            backgroundColor: const Color(0xFF0B0F19),
            foregroundColor: Colors.white,
            text: "Attach Jurisdiction Info to Complaint Draft",
            icon: Icons.check_circle_rounded,
          ),
      ],
    );
  }
}
