import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ReportEditScreen extends StatefulWidget {
  final Report report;
  const ReportEditScreen({super.key, required this.report});

  @override
  State<ReportEditScreen> createState() => _ReportEditScreenState();
}

class _ReportEditScreenState extends State<ReportEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.report.title);
  late final _desc = TextEditingController(text: widget.report.description);
  late final _address = TextEditingController(text: widget.report.address);

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await guard(
      context,
      () => context.read<AppState>().updateReport(
            widget.report,
            title: _title.text.trim(),
            description: _desc.text.trim(),
            address: _address.text.trim(),
          ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le signalement')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            ReportTextFields(title: _title, description: _desc),
            const SizedBox(height: 6),
            AddressField(controller: _address),
            const SizedBox(height: 12),
            const Text(
              'La catégorie et la position ne sont pas modifiables : elles déterminent le service destinataire.',
              style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 24),
            BigButton(
              label: 'Enregistrer',
              icon: Icons.check_rounded,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
