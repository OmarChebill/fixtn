import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/api.dart';
import '../models/models.dart';
import '../state/app_state.dart';

void showMessage(BuildContext context, String text, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), backgroundColor: color));
}

Future<String?> errorOf(Future<void> Function() action) async {
  try {
    await action();
    return null;
  } on ApiException catch (e) {
    return e.message;
  }
}

Future<bool> guard(BuildContext context, Future<void> Function() action) async {
  final error = await errorOf(action);
  if (error != null && context.mounted) {
    showMessage(context, error, color: kUrgent);
  }
  return error == null;
}

class SearchBox extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchBox({super.key, required this.hint, required this.onChanged});

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _changed(String v) {
    setState(() {});
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      textInputAction: TextInputAction.search,
      onChanged: _changed,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _ctrl.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _ctrl.clear();
                  _changed('');
                },
              ),
      ),
    );
  }
}

class ReportTextFields extends StatelessWidget {
  final TextEditingController title;
  final TextEditingController description;
  const ReportTextFields(
      {super.key, required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: title,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Titre court',
            hintText: 'Ex. : Lampadaire éteint rue des Oliviers',
          ),
          validator: (v) => (v == null || v.trim().length < 5)
              ? '5 caractères minimum'
              : null,
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: description,
          textCapitalization: TextCapitalization.sentences,
          minLines: 4,
          maxLines: 6,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Description',
            alignLabelWithHint: true,
            hintText:
                'Depuis quand ? Quel danger ? Détails utiles aux équipes…',
          ),
          validator: (v) => (v == null || v.trim().length < 15)
              ? 'Donnez plus de détails (15 caractères minimum)'
              : null,
        ),
      ],
    );
  }
}

class AddressField extends StatelessWidget {
  final TextEditingController controller;
  const AddressField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLength: 200,
      decoration: const InputDecoration(
        labelText: 'Adresse ou point de repère',
        prefixIcon: Icon(Icons.place_outlined),
        counterText: '',
      ),
      validator: (v) =>
          (v == null || v.trim().length < 3) ? "Indiquez l'adresse" : null,
    );
  }
}

class FixTnLogo extends StatelessWidget {
  final double size;
  const FixTnLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kBrand, kBrandDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: kBrand.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child:
          Icon(Icons.handyman_rounded, color: Colors.white, size: size * 0.55),
    );
  }
}

class BigButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final FutureOr<void> Function()? onPressed;
  final bool outlined;
  final Color? color;

  const BigButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.outlined = false,
    this.color,
  });

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  bool _busy = false;

  Future<void> _press() async {
    final result = widget.onPressed!();
    if (result is! Future) return;
    setState(() => _busy = true);
    try {
      await result;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BigButton(:label, :icon, :outlined, :color) = widget;
    final onPressed = widget.onPressed == null || _busy ? null : _press;
    final Widget button;
    if (outlined) {
      button = icon == null
          ? OutlinedButton(onPressed: onPressed, child: Text(label))
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
            );
    } else {
      final style =
          color == null ? null : FilledButton.styleFrom(backgroundColor: color);
      button = icon == null
          ? FilledButton(onPressed: onPressed, style: style, child: Text(label))
          : FilledButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon),
              label: Text(label),
            );
    }
    return SizedBox(width: double.infinity, child: button);
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 0, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: kText,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final ReportStatus status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: status.color),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: TextStyle(
              color: status.color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class UrgencyBadge extends StatelessWidget {
  final Urgency urgency;
  const UrgencyBadge(this.urgency, {super.key});

  @override
  Widget build(BuildContext context) {
    if (urgency == Urgency.normal) return const SizedBox.shrink();
    final critical = urgency == Urgency.critique;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: critical ? kUrgent : urgency.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 14,
            color: critical ? Colors.white : const Color(0xFFB45309),
          ),
          const SizedBox(width: 3),
          Text(
            urgency.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: critical ? Colors.white : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  final Category category;
  final double size;
  const CategoryAvatar(this.category, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.55),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: kBrand.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: kBrand),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class UpButton extends StatelessWidget {
  final Report report;
  const UpButton({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final uid = state.user?.id;
    final active = uid != null && report.upBy.contains(uid);
    final enabled = state.canSupport(report);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: !enabled
          ? null
          : () => guard(context, () async {
                final crossed = await context.read<AppState>().toggleUp(report);
                if (crossed && context.mounted) {
                  showMessage(
                    context,
                    "Seuil atteint : ce problème est maintenant URGENT. L'agent concerné a été alerté.",
                    color: kUrgent,
                  );
                }
              }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? kBrand : kBrand.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: active ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 220),
              child: Icon(
                Icons.arrow_upward_rounded,
                size: 17,
                color: active ? Colors.white : kBrand,
              ),
            ),
            const SizedBox(width: 5),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                '${report.upCount}',
                key: ValueKey(report.upCount),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: active ? Colors.white : kBrand,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'UP',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: active ? Colors.white : kBrand,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
