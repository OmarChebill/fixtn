import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/catalog.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'emergency_screen.dart';
import 'report_success_screen.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _address = TextEditingController();
  final _picker = ImagePicker();
  final MapController _mapController = MapController();

  Category? _category;
  LatLng? _position;
  bool _gpsLoading = false;
  bool _anonymous = false;
  bool _submitting = false;
  bool _showCategoryError = false;
  bool _showPositionError = false;
  final List<Uint8List> _photos = [];

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    setState(() => _gpsLoading = true);
    LatLng? pos;
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.denied &&
          permission != LocationPermission.deniedForever) {
        final p = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(timeLimit: Duration(seconds: 15)),
        );
        pos = LatLng(p.latitude, p.longitude);
      }
    } catch (_) {
    }
    if (!mounted) return;
    setState(() {
      _gpsLoading = false;
      if (pos != null) _setPosition(pos);
    });
    if (pos == null) {
      showMessage(context,
          'Position indisponible. Touchez la carte pour placer le repère.');
    } else {
      _mapController.move(pos, 16);
    }
  }

  void _setPosition(LatLng p) {
    _position = p;
    _showPositionError = false;
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _photos.add(bytes));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Impossible d'accéder à la caméra ou à la galerie sur cet appareil."),
        ),
      );
    }
  }

  void _addPhoto() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pick(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final okForm = _formKey.currentState!.validate();
    setState(() {
      _showCategoryError = _category == null;
      _showPositionError = _position == null;
    });
    if (!okForm || _category == null || _position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complétez les champs obligatoires.')),
      );
      return;
    }

    setState(() => _submitting = true);
    Report? report;
    String? photoError;
    await guard(context, () async {
      report = await context.read<AppState>().createReport(
            category: _category!,
            title: _title.text.trim(),
            description: _desc.text.trim(),
            position: _position!,
            address: _address.text.trim(),
            anonymous: _anonymous,
            photos: List<Uint8List>.from(_photos),
            onPhotoError: (m) => photoError = m,
          );
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    final created = report;
    if (created == null) return;
    if (photoError != null) {
      showMessage(
          context, 'Signalement envoyé, mais une photo a échoué : $photoError');
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ReportSuccessScreen(reportId: created.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cat = _category;
    final anonAllowed = cat?.anonymityAllowed == true;
    final anonEnabled = anonAllowed && state.canReportAnonymously;

    String anonSubtitle;
    if (cat == null) {
      anonSubtitle = "Choisissez d'abord une catégorie.";
    } else if (!anonAllowed) {
      anonSubtitle =
          "Disponible uniquement pour : Sécurité et Abus d'autorité.";
    } else if (!state.canReportAnonymously) {
      anonSubtitle =
          'Limite quotidienne atteinte (${AppState.anonymousDailyLimit}/${AppState.anonymousDailyLimit}).';
    } else {
      anonSubtitle =
          "Votre identité sera cachée aux citoyens et aux agents. Aujourd'hui : ${state.anonymousToday}/${AppState.anonymousDailyLimit}.";
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau signalement')),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              children: [
                const SectionTitle('1. Quel est le problème ?'),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    for (final c in categories) _categoryTile(c),
                  ],
                ),
                if (_showCategoryError && cat == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Choisissez une catégorie',
                      style: TextStyle(color: kUrgent, fontSize: 12.5),
                    ),
                  ),
                if (cat != null) ...[
                  const SizedBox(height: 12),
                  _infoCard(cat),
                ],

                const SectionTitle('2. Décrivez la situation'),
                ReportTextFields(title: _title, description: _desc),

                const SectionTitle('3. Photos (optionnel)'),
                SizedBox(
                  height: 84,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (var i = 0; i < _photos.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.memory(
                                  _photos[i],
                                  width: 84,
                                  height: 84,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 2,
                                right: 2,
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _photos.removeAt(i)),
                                  child: const CircleAvatar(
                                    radius: 11,
                                    backgroundColor: Colors.black54,
                                    child: Icon(Icons.close,
                                        size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_photos.length < 3)
                        InkWell(
                          onTap: _addPhoto,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: kBorder),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, color: kBrand),
                                SizedBox(height: 4),
                                Text('Ajouter',
                                    style:
                                        TextStyle(fontSize: 12, color: kBrand)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Maximum 3 photos. Les données cachées (GPS, appareil) sont supprimées par le serveur.',
                  style: TextStyle(color: kMuted, fontSize: 12.5),
                ),

                const SectionTitle('4. Où se trouve le problème ?'),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 220,
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _position ?? kSousse,
                        initialZoom: 14,
                        onTap: (tapPosition, point) =>
                            setState(() => _setPosition(point)),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'tn.fixtn.app',
                        ),
                        if (_position != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _position!,
                                width: 44,
                                height: 44,
                                alignment: Alignment.topCenter,
                                child: const Icon(Icons.location_on,
                                    color: kUrgent, size: 44),
                              ),
                            ],
                          ),
                        RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution(
                                '© OpenStreetMap contributors'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _gpsLoading ? null : _useGps,
                        icon: _gpsLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location_rounded),
                        label: Text(_gpsLoading
                            ? 'Localisation…'
                            : 'Utiliser ma position'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _position == null
                      ? 'Obligatoire : touchez la carte pour placer le repère, ou utilisez votre position.'
                      : 'Repère placé : ${_position!.latitude.toStringAsFixed(4)}, ${_position!.longitude.toStringAsFixed(4)}',
                  style: TextStyle(
                      color: _showPositionError ? kUrgent : kMuted,
                      fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                AddressField(controller: _address),

                const SectionTitle('5. Confidentialité'),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kBorder),
                  ),
                  child: SwitchListTile(
                    value: _anonymous && anonEnabled,
                    onChanged: anonEnabled
                        ? (v) => setState(() => _anonymous = v)
                        : null,
                    secondary: const Icon(Icons.visibility_off_outlined,
                        color: kBrand),
                    title: const Text('Signaler anonymement',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(anonSubtitle,
                        style: const TextStyle(fontSize: 12.5, height: 1.35)),
                  ),
                ),
                const SizedBox(height: 24),
                BigButton(
                  label: 'Envoyer le signalement',
                  icon: Icons.send_rounded,
                  onPressed: _submitting ? null : _submit,
                ),
              ],
            ),
          ),
          if (_submitting)
            Container(
              color: Colors.black.withOpacity(0.35),
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Envoi en cours…',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _categoryTile(Category c) {
    final selected = _category?.id == c.id;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() {
        _category = c;
        _showCategoryError = false;
        if (!c.anonymityAllowed) _anonymous = false;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? c.color.withOpacity(0.12) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? c.color : kBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(c.icon, color: c.color, size: 28),
            const SizedBox(height: 6),
            Text(
              c.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(Category c) {
    final org = organismOf(c);
    final children = <Widget>[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.alt_route_rounded, size: 18, color: kBrand),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Sera envoyé à : '),
                  TextSpan(
                    text: org.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              style: const TextStyle(height: 1.35),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Padding(
        padding: const EdgeInsets.only(left: 26),
        child:
            Text(c.hint, style: const TextStyle(color: kMuted, fontSize: 12.5)),
      ),
    ];

    if (c.urgentByDefault) {
      children.addAll([
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: kUrgent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: kUrgent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Cas traité en priorité. Si quelqu\'un est en danger immédiat, appelez d\'abord les secours.',
                  style: TextStyle(fontSize: 12.5, height: 1.35),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EmergencyScreen()),
                ),
                child: const Text('Appeler'),
              ),
            ],
          ),
        ),
      ]);
    }

    if (c.sensitive) {
      children.addAll([
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF7C3AED).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_moon_outlined,
                  color: Color(0xFF7C3AED), size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Cas sensible : un modérateur vérifie votre signalement avant sa transmission. Il n'apparaîtra jamais dans le fil public.",
                  style: TextStyle(fontSize: 12.5, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ]);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}
