import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/report_card.dart';

class MapScreen extends StatefulWidget {
  final bool agentMode;
  const MapScreen({super.key, this.agentMode = false});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _controller = MapController();

  void _preview(Report r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryAvatar(r.category),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r.category.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: r.category.color,
                    ),
                  ),
                ),
                UrgencyBadge(r.urgency),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              r.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(r.address, style: const TextStyle(color: kMuted)),
            const SizedBox(height: 12),
            Row(
              children: [
                StatusChip(r.status),
                const Spacer(),
                Text('${r.upCount} UP',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: kBrand)),
              ],
            ),
            const SizedBox(height: 16),
            BigButton(
              label: 'Voir le détail',
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                openReport(context, r.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reports = widget.agentMode ? state.agentReports : state.publicFeed;
    final urgent = reports.where((r) => r.urgency == Urgency.critique).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.agentMode ? 'Carte de mon secteur' : 'Carte des signalements'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: const MapOptions(
              initialCenter: kSousse,
              initialZoom: 12.5,
              minZoom: 4,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'tn.fixtn.app',
              ),
              MarkerLayer(
                markers: [
                  for (final r in reports)
                    Marker(
                      point: r.position,
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _preview(r),
                        child: _Pin(report: r),
                      ),
                    ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          Positioned(
            top: 8,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${reports.length} signalements',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (urgent > 0) ...[
                    const SizedBox(width: 10),
                    const Icon(Icons.local_fire_department_rounded,
                        size: 16, color: kUrgent),
                    const SizedBox(width: 2),
                    Text('$urgent urgents',
                        style: const TextStyle(
                            color: kUrgent, fontWeight: FontWeight.w800)),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            right: 14,
            bottom: widget.agentMode ? 20 : 90,
            child: FloatingActionButton.small(
              heroTag: widget.agentMode ? 'recenter_agent' : 'recenter_citizen',
              backgroundColor: Colors.white,
              foregroundColor: kBrand,
              onPressed: () => _controller.move(kSousse, 12.5),
              child: const Icon(Icons.my_location_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final Report report;
  const _Pin({required this.report});

  @override
  Widget build(BuildContext context) {
    final critical = report.urgency == Urgency.critique;
    final color = critical ? kUrgent : report.category.color;
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.5),
            blurRadius: critical ? 14 : 6,
            spreadRadius: critical ? 3 : 0,
          ),
        ],
      ),
      child: Icon(report.category.icon, color: Colors.white, size: 20),
    );
  }
}
