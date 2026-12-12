import 'package:flutter/material.dart';
import '../models/health_models.dart';
import '../services/health_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_transitions.dart';
import '../utils/date_utils.dart';
import '../widgets/common_widgets.dart';

enum _ScheduleStatusFilter {
  all('Semua'),
  pending('Pending'),
  completed('Completed');

  final String label;
  const _ScheduleStatusFilter(this.label);
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDate = AppDateUtils.today();
  _ScheduleStatusFilter _filter = _ScheduleStatusFilter.all;

  Future<void> _openActivityForm(
    BuildContext context,
    HealthState state, {
    ScheduleItem? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final timeCtrl = TextEditingController(
      text: existing?.timeLabel.isNotEmpty == true
          ? existing!.timeLabel
          : '16.00',
    );
    bool reminderEnabled = existing?.reminderEnabled ?? true;

    Future<void> pickTime(
      BuildContext ctx,
      void Function(VoidCallback) setModalState,
    ) async {
      final picked = await showTimePicker(
        context: ctx,
        initialTime: const TimeOfDay(hour: 16, minute: 0),
      );
      if (picked != null) {
        final formatted =
            '${picked.hour.toString().padLeft(2, '0')}.${picked.minute.toString().padLeft(2, '0')}';
        setModalState(() => timeCtrl.text = formatted);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Tambah Aktivitas' : 'Edit Aktivitas',
                      style: AppTextStyles.h2,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama aktivitas',
                        hintText: 'Contoh: Meditasi 10 menit',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan (opsional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: timeCtrl,
                      decoration: InputDecoration(
                        labelText: 'Waktu',
                        hintText: 'Contoh: 16.00',
                        suffixIcon: IconButton(
                          tooltip: 'Pilih jam',
                          onPressed: () => pickTime(ctx, setModalState),
                          icon: const Icon(
                            Icons.access_time_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      hasShadow: false,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: reminderEnabled,
                        activeThumbColor: AppColors.primary,
                        title: const Text(
                          'Pengingat Aktivitas',
                          style: AppTextStyles.title,
                        ),
                        subtitle: const Text(
                          'Tandai jadwal dengan pengingat waktu',
                          style: AppTextStyles.caption,
                        ),
                        onChanged: (v) =>
                            setModalState(() => reminderEnabled = v),
                      ),
                    ),
                    const SizedBox(height: 18),
                    AppButton(
                      label: existing == null
                          ? 'Simpan Aktivitas'
                          : 'Perbarui Aktivitas',
                      onPressed: () {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) {
                          showMessage(context, 'Masukkan nama aktivitas.');
                          return;
                        }
                        if (existing == null) {
                          state.addScheduleItem(
                            _selectedDate,
                            ScheduleItem(
                              id: 'sched_${DateTime.now().millisecondsSinceEpoch}',
                              title: title,
                              subtitle: subCtrl.text.trim().isEmpty
                                  ? 'Aktivitas terjadwal'
                                  : subCtrl.text.trim(),
                              timeLabel: timeCtrl.text.trim(),
                              isCustom: true,
                              reminderEnabled: reminderEnabled,
                            ),
                          );
                          showMessage(
                            context,
                            '✓ Aktivitas berhasil ditambahkan',
                          );
                        } else {
                          state.updateScheduleItem(
                            _selectedDate,
                            existing.copyWith(
                              title: title,
                              subtitle: subCtrl.text.trim(),
                              timeLabel: timeCtrl.text.trim(),
                              reminderEnabled: reminderEnabled,
                            ),
                          );
                          showMessage(
                            context,
                            '✓ Aktivitas berhasil diperbarui',
                          );
                        }
                        Navigator.pop(ctx);
                      },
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

  void _openScheduleDetail(
    BuildContext context,
    HealthState state,
    ScheduleItem item,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: item.isCompleted
                            ? AppColors.primarySoft
                            : AppColors.accentGoldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.isCompleted ? 'Completed' : 'Pending',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: item.isCompleted
                              ? AppColors.primaryDark
                              : AppColors.accentGoldDark,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (item.timeLabel.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.reminderEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.schedule_rounded,
                            size: 15,
                            color: item.reminderEnabled
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(item.timeLabel, style: AppTextStyles.caption),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(item.title, style: AppTextStyles.h2),
                if (item.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.subtitle, style: AppTextStyles.bodyMuted),
                ],
                const SizedBox(height: 18),
                AppButton(
                  label: item.isCompleted
                      ? 'Tandai Pending'
                      : 'Tandai Completed',
                  icon: item.isCompleted
                      ? Icons.undo_rounded
                      : Icons.check_circle_outline_rounded,
                  onPressed: () {
                    state.toggleScheduleItem(_selectedDate, item.id);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: item.reminderEnabled
                            ? 'Matikan Alarm'
                            : 'Aktifkan Alarm',
                        icon: item.reminderEnabled
                            ? Icons.notifications_off_outlined
                            : Icons.notifications_active_outlined,
                        variant: AppButtonVariant.soft,
                        onPressed: () {
                          state.toggleScheduleReminder(_selectedDate, item.id);
                          Navigator.pop(ctx);
                          showMessage(
                            context,
                            !item.reminderEnabled
                                ? 'Pengingat aktivitas diaktifkan (${item.timeLabel}).'
                                : 'Pengingat aktivitas dinonaktifkan.',
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppButton(
                        label: 'Edit',
                        icon: Icons.edit_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openActivityForm(context, state, existing: item);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Hapus aktivitas',
                      onPressed: () async {
                        final confirmed = await confirmDialog(
                          context,
                          title: 'Hapus aktivitas ini?',
                          message:
                              'Aktivitas akan dihapus dari jadwal tanggal ini.',
                          confirmLabel: 'Hapus',
                          destructive: true,
                        );
                        if (!confirmed || !context.mounted) return;
                        state.deleteScheduleItem(_selectedDate, item.id);
                        Navigator.pop(ctx);
                        showUndoMessage(
                          context,
                          '✓ Aktivitas berhasil dihapus',
                          () => state.addScheduleItem(_selectedDate, item),
                        );
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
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
  }

  @override
  Widget build(BuildContext context) {
    final state = HealthScope.of(context);
    final log = state.logForDate(_selectedDate);
    final allItems = log.schedules;
    final doneCount = allItems.where((s) => s.isCompleted).length;
    final ratio = allItems.isEmpty ? 0.0 : doneCount / allItems.length;
    final activeReminders =
        allItems.where((s) => s.reminderEnabled && !s.isCompleted).length;
    final isDesktop = Responsive.isDesktop(context);

    final visibleItems = allItems.where((s) {
      switch (_filter) {
        case _ScheduleStatusFilter.all:
          return true;
        case _ScheduleStatusFilter.pending:
          return !s.isCompleted;
        case _ScheduleStatusFilter.completed:
          return s.isCompleted;
      }
    }).toList();

    final summaryGlassCard = GlassCard(
      radius: AppTheme.radiusXl,
      blur: 16,
      tint: AppColors.glassWhiteStrong,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          WellnessRing(
            progress: ratio,
            size: 78,
            strokeWidth: 7.5,
            color: AppColors.primary,
            trackColor: AppColors.primarySoft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio * 100),
              duration: AppMotion.duration(context, 420),
              builder: (context, val, _) => Text(
                '${val.round()}%',
                style: AppTextStyles.h2.copyWith(
                  color: AppColors.primaryDark,
                  fontSize: 17,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateUtils.formatDayAndMonth(_selectedDate),
                  style: AppTextStyles.h2,
                ),
                const SizedBox(height: 4),
                Text(
                  '$doneCount dari ${allItems.length} aktivitas selesai',
                  style: AppTextStyles.bodyMuted,
                ),
                if (activeReminders > 0 && state.notifications) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          size: 13,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '$activeReminders pengingat aktif',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    final filterBar = SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _ScheduleStatusFilter.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final f = _ScheduleStatusFilter.values[index];
          final selected = _filter == f;
          return ChoiceChip(
            label: Text(f.label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => setState(() => _filter = f),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border,
            ),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          );
        },
      ),
    );

    final timelineSection = AnimatedSwitcher(
      duration: AppMotion.duration(context, 240),
      child: visibleItems.isEmpty
          ? EmptyStateView(
              key: ValueKey('empty_sched_${_filter.name}'),
              icon: Icons.event_available_rounded,
              title: _filter == _ScheduleStatusFilter.all
                  ? 'Belum ada aktivitas hari ini'
                  : 'Tidak ada aktivitas ${_filter.label}',
              subtitle: _filter == _ScheduleStatusFilter.all
                  ? 'Tambahkan rutinitas sehat melalui tombol + di bawah.'
                  : 'Ubah filter status atau tambah aktivitas baru.',
              actionLabel: 'Tambah Aktivitas',
              onAction: () => _openActivityForm(context, state),
            )
          : Column(
              key: ValueKey(
                'sched_${_filter.name}_${AppDateUtils.toKey(_selectedDate)}',
              ),
              children: visibleItems.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                final isLast = idx == visibleItems.length - 1;
                return _TimelineActivityRow(
                  item: item,
                  isLast: isLast,
                  onToggle: () =>
                      state.toggleScheduleItem(_selectedDate, item.id),
                  onTap: () => _openScheduleDetail(context, state, item),
                );
              }).toList(),
            ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: isDesktop ? 12 : 84),
        child: FloatingActionButton.extended(
          heroTag: 'schedule_fab',
          onPressed: () => _openActivityForm(context, state),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Aktivitas',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Responsive.maxContentWidth(context),
            ),
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: Responsive.pagePadding(context),
              children: [
                const MotionReveal(
                  delayMs: 0,
                  offsetY: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('RUTINITAS HARIAN', style: AppTextStyles.overline),
                      SizedBox(height: 4),
                      Text('Jadwal Harian', style: AppTextStyles.display),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (isDesktop)
                  MotionReveal(
                    delayMs: 70,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DateStrip(
                                selectedDate: _selectedDate,
                                onDateSelected: (d) =>
                                    setState(() => _selectedDate = d),
                              ),
                              const SizedBox(height: 16),
                              summaryGlassCard,
                              const SizedBox(height: 16),
                              filterBar,
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 7,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionHeader(title: 'Timeline Aktivitas'),
                              timelineSection,
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  MotionReveal(
                    delayMs: 60,
                    child: DateStrip(
                      selectedDate: _selectedDate,
                      onDateSelected: (d) => setState(() => _selectedDate = d),
                    ),
                  ),
                  const SizedBox(height: 14),
                  MotionReveal(delayMs: 110, child: summaryGlassCard),
                  const SizedBox(height: 18),
                  MotionReveal(delayMs: 150, child: filterBar),
                  const SizedBox(height: 18),
                  MotionReveal(
                    delayMs: 190,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Timeline Aktivitas'),
                        timelineSection,
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineActivityRow extends StatelessWidget {
  final ScheduleItem item;
  final bool isLast;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  const _TimelineActivityRow({
    required this.item,
    required this.isLast,
    required this.onToggle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shortTime = item.timeLabel.isEmpty
        ? '--.--'
        : item.timeLabel.split(' ').first;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Timeline Track
          SizedBox(
            width: 58,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Text(
                  shortTime,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: item.isCompleted
                        ? AppColors.primary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: AppMotion.duration(context, 240),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: item.isCompleted
                        ? AppColors.primary
                        : AppColors.surface,
                    border: Border.all(
                      color: item.isCompleted
                          ? AppColors.primary
                          : AppColors.accentGold,
                      width: 2.5,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.primarySoft,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Right Minimalist / Soft Mint Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GlassCard(
                radius: AppTheme.radiusLg,
                blur: 14,
                tint: item.isCompleted
                    ? AppColors.primarySoft.withValues(alpha: 0.72)
                    : AppColors.glassWhiteStrong,
                borderColor: item.isCompleted
                    ? AppColors.primary.withValues(alpha: 0.25)
                    : AppColors.glassBorder,
                padding: const EdgeInsets.all(15),
                onTap: onTap,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: onToggle,
                      child: AnimatedContainer(
                        duration: AppMotion.duration(context, 220),
                        curve: Curves.easeOutBack,
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: item.isCompleted
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: item.isCompleted
                                ? AppColors.primary
                                : AppColors.border,
                            width: 1.6,
                          ),
                        ),
                        child: AnimatedScale(
                          scale: item.isCompleted ? 1.0 : 0.0,
                          duration: AppMotion.duration(context, 200),
                          curve: Curves.easeOutBack,
                          child: const Icon(
                            Icons.check_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: AppTextStyles.title.copyWith(
                              decoration: item.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: item.isCompleted
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (item.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: item.isCompleted
                                      ? AppColors.primary.withValues(alpha: 0.12)
                                      : AppColors.accentGoldSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.isCompleted ? 'Completed' : 'Pending',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.isCompleted
                                        ? AppColors.primaryDark
                                        : AppColors.accentGoldDark,
                                  ),
                                ),
                              ),
                              if (item.reminderEnabled) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.notifications_active_outlined,
                                  size: 13,
                                  color: AppColors.primary.withValues(alpha: 0.8),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    item.timeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label.copyWith(
                                      fontSize: 10.5,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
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
