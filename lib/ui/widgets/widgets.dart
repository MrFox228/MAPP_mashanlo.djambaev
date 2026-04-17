// lib/ui/widgets/widgets.dart
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// ── Карточка-статистика ───────────────────────────────────────────────────────
class StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const StatCard({super.key, required this.icon, required this.value,
      required this.label, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
        color: AppColors.card, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      Icon(icon, size: 20, color: color),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color))),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w500))),
    ]),
  );
}

// ── Метка секции ──────────────────────────────────────────────────────────────
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
          color: AppColors.primaryDark)),
      if (trailing != null) trailing!,
    ]),
  );
}

// ── Поле с подписью ───────────────────────────────────────────────────────────
class LabelField extends StatelessWidget {
  final String label, hint;
  final TextEditingController ctrl;
  final TextInputType? keyboardType;
  final int? maxLines;
  const LabelField(this.label, this.hint, this.ctrl,
      {super.key, this.keyboardType, this.maxLines = 1});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
          color: Colors.black54)),
      const SizedBox(height: 5),
      TextField(controller: ctrl, keyboardType: keyboardType, maxLines: maxLines,
          decoration: InputDecoration(hintText: hint)),
    ]);
}

// ── Чип для статуса посещаемости ──────────────────────────────────────────────
class AttChip extends StatelessWidget {
  final String status;
  const AttChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = attColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: attBg(status), borderRadius: BorderRadius.circular(8)),
      child: Text(attLabel(status),
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
    );
  }
}

// ── Чип оценки ────────────────────────────────────────────────────────────────
class GradeChip extends StatelessWidget {
  final int grade;
  final String? label;
  const GradeChip(this.grade, {super.key, this.label});
  @override
  Widget build(BuildContext context) {
    final c = gradeColor(grade);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withOpacity(0.3))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$grade', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c)),
        if (label != null)
          Text(label!, style: TextStyle(fontSize: 9, color: c)),
      ]),
    );
  }
}

// ── Прогресс посещаемости ─────────────────────────────────────────────────────
class AttProgress extends StatelessWidget {
  final double pct;
  const AttProgress(this.pct, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = pct >= 85 ? AppColors.success : pct >= 75 ? AppColors.warning : AppColors.danger;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('${pct.toStringAsFixed(1)}%', style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w800, color: c)),
        Text(pct < 75 ? '⚠ Риск' : '✓', style: TextStyle(fontSize: 11, color: c)),
      ]),
      const SizedBox(height: 4),
      ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(
          value: pct / 100, minHeight: 5,
          backgroundColor: Colors.grey.shade200,
          valueColor: AlwaysStoppedAnimation(c))),
    ]);
  }
}

// ── Пустое состояние ──────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({super.key, required this.icon, required this.message,
      this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 64, color: Colors.black12),
      const SizedBox(height: 16),
      Text(message, style: const TextStyle(fontSize: 16, color: Colors.black38),
          textAlign: TextAlign.center),
      if (actionLabel != null) ...[
        const SizedBox(height: 20),
        ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ]),
  ));
}

// ── Индикатор загрузки ────────────────────────────────────────────────────────
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key});
  @override
  Widget build(BuildContext context) => const Center(
      child: CircularProgressIndicator(color: AppColors.primary));
}
