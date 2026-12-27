import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/models.dart';
import '../screens/report_detail_screen.dart';
import 'common.dart';

void openReport(BuildContext context, String reportId) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: reportId)),
  );
}

class ReportCard extends StatelessWidget {
  final Report report;
  final bool agentView;

  const ReportCard({super.key, required this.report, this.agentView = false});

  @override
  Widget build(BuildContext context) {
    final c = report.category;
    final critical = report.urgency == Urgency.critique;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: critical ? kUrgent.withOpacity(0.45) : kBorder,
            width: critical ? 1.4 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => openReport(context, report.id),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CategoryAvatar(c),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: c.color,
                            ),
                          ),
                          Text(
                            '${report.displayAuthor} · ${timeAgo(report.createdAt)}',
                            style: const TextStyle(fontSize: 12, color: kMuted),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    UrgencyBadge(report.urgency),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  report.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  report.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kMuted, height: 1.35),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 16, color: kMuted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.address,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: kMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: kBorder),
                const SizedBox(height: 10),
                Row(
                  children: [
                    StatusChip(report.status),
                    const Spacer(),
                    if (agentView)
                      Text(
                        'Score ${report.priorityScore}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: kMuted,
                          fontSize: 12.5,
                        ),
                      )
                    else
                      UpButton(report: report),
                    const SizedBox(width: 10),
                    const Icon(Icons.repeat_rounded, size: 16, color: kMuted),
                    const SizedBox(width: 3),
                    Text('${report.repostCount}',
                        style: const TextStyle(color: kMuted, fontSize: 12.5)),
                    const SizedBox(width: 10),
                    const Icon(Icons.chat_bubble_outline_rounded,
                        size: 15, color: kMuted),
                    const SizedBox(width: 3),
                    Text('${report.comments.length}',
                        style: const TextStyle(color: kMuted, fontSize: 12.5)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
