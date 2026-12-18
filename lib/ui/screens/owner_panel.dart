import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/export/export_bloc.dart';
import '../../core/di.dart';
import '../../core/theme.dart';
import '../../data/models/feedback_entry.dart';
import '../../data/repositories/feedback_repository.dart';
import '../widgets/common.dart';

/// Device-owner area: see collected reports and export them to CSV
/// (protected by biometric / device credential).
class OwnerPanel extends StatefulWidget {
  final DeviceOwner owner;
  const OwnerPanel({super.key, required this.owner});

  @override
  State<OwnerPanel> createState() => _OwnerPanelState();
}

class _OwnerPanelState extends State<OwnerPanel> {
  late Future<List<FeedbackEntry>> _entries = sl<FeedbackRepository>().all();

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExportBloc, ExportState>(
      listener: (context, s) {
        if (s.status == ExportStatus.success) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              icon: const Icon(Icons.task_alt_rounded, color: AppColors.success, size: 40),
              title: const Text('Export complete'),
              content: Text('${s.rows} entries saved to:\n${s.savedPath}'),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
            ),
          ).then((_) {
            if (context.mounted) context.read<ExportBloc>().add(const ExportDismissed());
          });
        } else if (s.status == ExportStatus.failure) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.message ?? 'Export failed'), backgroundColor: AppColors.danger));
          context.read<ExportBloc>().add(const ExportDismissed());
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Owner panel', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthBloc>().add(const AuthSignOutRequested());
              },
            ),
          ],
        ),
        body: FutureBuilder<List<FeedbackEntry>>(
          future: _entries,
          builder: (context, snap) {
            final list = snap.data ?? const [];
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              children: [
                CardBox(
                  child: Row(children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.accentSoft,
                      child: Text(widget.owner.name.isEmpty ? '?' : widget.owner.name[0].toUpperCase(),
                          style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900, fontSize: 20)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(widget.owner.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(widget.owner.email, style: const TextStyle(color: AppColors.muted)),
                      ]),
                    ),
                    const Chip(label: Text('Owner'), avatar: Icon(Icons.verified_user_rounded, size: 18)),
                  ]),
                ),
                const SizedBox(height: 22),
                Text('COLLECTED REPORTS (${list.length})', style: AppText.label),
                const SizedBox(height: 10),
                if (snap.connectionState != ConnectionState.done)
                  const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                else if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(30),
                    child: Text('No reports yet.', textAlign: TextAlign.center, style: AppText.subtitle),
                  ),
                for (final e in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey(e.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(22)),
                        child: const Icon(Icons.delete_rounded, color: Colors.white),
                      ),
                      onDismissed: (_) async {
                        await sl<FeedbackRepository>().delete(e.id!);
                        setState(() => _entries = sl<FeedbackRepository>().all());
                      },
                      child: CardBox(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(e.bug.title,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                            ),
                            _SeverityPill(e.bug.severity),
                          ]),
                          const SizedBox(height: 6),
                          Text(e.bug.description,
                              maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
                          const SizedBox(height: 10),
                          Wrap(spacing: 14, runSpacing: 6, children: [
                            _meta(Icons.person_rounded, e.user.name),
                            _meta(Icons.smartphone_rounded, e.bug.device),
                            _meta(Icons.attach_file_rounded, '${e.media.length}'),
                            _meta(Icons.schedule_rounded, _fmt(e.createdAt)),
                          ]),
                        ]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: BlocBuilder<ExportBloc, ExportState>(
              builder: (context, s) => PrimaryButton(
                label: switch (s.status) {
                  ExportStatus.authenticating => 'Verifying it\'s you…',
                  ExportStatus.exporting => 'Exporting…',
                  _ => 'Export all to CSV',
                },
                icon: Icons.fingerprint_rounded,
                loading: s.status == ExportStatus.authenticating || s.status == ExportStatus.exporting,
                onPressed: () => context.read<ExportBloc>().add(ExportRequested(widget.owner)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _meta(IconData i, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 15, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
      ]);

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _SeverityPill extends StatelessWidget {
  final String severity;
  const _SeverityPill(this.severity);

  @override
  Widget build(BuildContext context) {
    final c = switch (severity) {
      'Low' => const Color(0xFF17B26A),
      'High' => const Color(0xFFF76808),
      'Critical' => const Color(0xFFE5484D),
      _ => const Color(0xFFF5A524),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.14), borderRadius: BorderRadius.circular(99)),
      child: Text(severity, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}
