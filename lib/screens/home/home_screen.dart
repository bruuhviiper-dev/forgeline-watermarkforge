import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/watermark_job.dart';
import '../../data/repositories/watermark_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = WatermarkRepository();
  List<WatermarkJob> _jobs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final jobs = await _repo.getAll();
    if (mounted) setState(() { _jobs = jobs; _loading = false; });
  }

  Future<void> _delete(WatermarkJob job) async {
    await _repo.delete(job.id);
    _load();
  }

  void _openEditor() {
    final appState = context.read<AppState>();
    if (!appState.canWatermark) {
      context.push('/paywall');
      return;
    }
    context.push('/editor').then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: Text('WatermarkForge', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          if (!appState.isPro)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${appState.watermarksLeft} left today',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.accent),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _jobs.isEmpty
              ? _EmptyState(onAdd: _openEditor)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _jobs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _JobCard(
                      job: _jobs[i],
                      onDelete: () => _delete(_jobs[i]),
                    ),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(LucideIcons.plus),
        label: Text('Add Watermark', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.stamp, size: 40, color: AppColors.accent),
            ),
            const SizedBox(height: 24),
            Text('No watermarks yet',
                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Tap the button below to add a watermark to any image or PDF.',
              style: GoogleFonts.inter(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Add Watermark'),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  final WatermarkJob job;
  final VoidCallback onDelete;
  const _JobCard({required this.job, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            job.fileType == WatermarkFileType.pdf ? LucideIcons.fileText : LucideIcons.image,
            color: AppColors.accent,
            size: 22,
          ),
        ),
        title: Text(job.fileName,
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '"${job.config.text}" · ${_formatDate(job.createdAt)}',
          style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: IconButton(
          icon: const Icon(LucideIcons.trash2, size: 18),
          color: AppColors.textSecondary,
          onPressed: onDelete,
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      return 'Today ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}
