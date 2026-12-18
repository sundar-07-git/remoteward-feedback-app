import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../bloc/feedback/feedback_bloc.dart';
import '../../core/theme.dart';
import '../../data/models/feedback_entry.dart';
import '../widgets/common.dart';

/// Screen 4: attach screenshots, photos or videos.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});

  Future<void> _pick(BuildContext context, _Source src) async {
    final bloc = context.read<FeedbackBloc>();
    final picker = ImagePicker();
    final items = <MediaItem>[];
    try {
      switch (src) {
        case _Source.gallery:
          final files = await picker.pickMultipleMedia(imageQuality: 85);
          for (final f in files) {
            items.add(MediaItem(path: f.path, type: _isVideo(f.path) ? MediaType.video : MediaType.image));
          }
        case _Source.camera:
          final f = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
          if (f != null) items.add(MediaItem(path: f.path, type: MediaType.image));
        case _Source.video:
          final f = await picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 2));
          if (f != null) items.add(MediaItem(path: f.path, type: MediaType.video));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open picker: $e')));
      }
    }
    if (items.isNotEmpty) bloc.add(MediaAdded(items));
  }

  static bool _isVideo(String p) {
    final l = p.toLowerCase();
    return l.endsWith('.mp4') || l.endsWith('.mov') || l.endsWith('.3gp') || l.endsWith('.mkv') || l.endsWith('.webm');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeedbackBloc, FeedbackState>(
      builder: (context, s) {
        final submitting = s.step == FeedbackStep.submitting;
        return Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              children: [
                const StepHeader(
                  index: 2,
                  eyebrow: 'Step 3 of 3',
                  title: 'Show us the problem',
                  subtitle: 'Screenshots or a short screen recording help us fix it faster. Optional, up to 6 files.',
                ),
                const SizedBox(height: 22),
                Row(children: [
                  Expanded(child: _SourceTile(icon: Icons.photo_library_rounded, label: 'Gallery', onTap: () => _pick(context, _Source.gallery))),
                  const SizedBox(width: 10),
                  Expanded(child: _SourceTile(icon: Icons.photo_camera_rounded, label: 'Photo', onTap: () => _pick(context, _Source.camera))),
                  const SizedBox(width: 10),
                  Expanded(child: _SourceTile(icon: Icons.videocam_rounded, label: 'Video', onTap: () => _pick(context, _Source.video))),
                ]),
                const SizedBox(height: 20),
                if (s.media.isEmpty)
                  CardBox(
                    child: Column(children: [
                      Icon(Icons.collections_rounded, size: 44, color: AppColors.accent.withOpacity(0.5)),
                      const SizedBox(height: 10),
                      const Text('No attachments yet', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      const Text('Add files above, or submit without media.',
                          style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: s.media.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
                    itemBuilder: (_, i) => _Thumb(
                      item: s.media[i],
                      onRemove: submitting ? null : () => context.read<FeedbackBloc>().add(MediaRemoved(i)),
                    ),
                  ),
                const SizedBox(height: 20),
                _Summary(state: s),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: PrimaryButton(
              label: submitting ? 'Saving…' : 'Submit feedback',
              icon: Icons.send_rounded,
              loading: submitting,
              onPressed: () => context.read<FeedbackBloc>().add(const FeedbackSubmitted()),
            ),
          ),
        ]);
      },
    );
  }
}

enum _Source { gallery, camera, video }

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SourceTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line)),
          child: Column(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: AppColors.accent),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final MediaItem item;
  final VoidCallback? onRemove;
  const _Thumb({required this.item, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: Stack(fit: StackFit.expand, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: item.type == MediaType.image
              ? Image.file(File(item.path), fit: BoxFit.cover)
              : Container(
                  color: AppColors.ink,
                  child: const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 40),
                ),
        ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Summary extends StatelessWidget {
  final FeedbackState state;
  const _Summary({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    Widget row(IconData i, String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18, color: AppColors.muted),
            const SizedBox(width: 10),
            SizedBox(width: 74, child: Text(k, style: const TextStyle(color: AppColors.muted))),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        );
    return CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('REVIEW', style: AppText.label),
        const SizedBox(height: 8),
        row(Icons.person_rounded, 'User', '${s.user.name} · ${s.user.email}'),
        row(Icons.bug_report_rounded, 'Issue', '[${s.bug.severity}] ${s.bug.title}'),
        row(Icons.smartphone_rounded, 'Device', s.bug.device),
        row(Icons.attach_file_rounded, 'Media', '${s.media.length} file${s.media.length == 1 ? '' : 's'}'),
      ]),
    );
  }
}
