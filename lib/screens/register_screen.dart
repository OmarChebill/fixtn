import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pwd = TextEditingController();
  final _code = TextEditingController();

  int _step = 0;
  bool _accepted = false;
  bool _obscure = true;
  bool _loading = false;
  String? _codeError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _pwd.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Veuillez accepter la charte d'utilisation et la protection des données."),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    String? code;
    await guard(context, () async {
      code = await context.read<AppState>().register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _pwd.text,
          );
    });
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (code != null) _step = 1;
    });
    if (code != null) showMessage(context, 'SMS simulé : votre code est $code');
  }

  Future<void> _resend() async {
    setState(() => _loading = true);
    await guard(context, () async {
      final code = await context.read<AppState>().register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            password: _pwd.text,
          );
      if (mounted) showMessage(context, 'SMS simulé : votre nouveau code est $code');
    });
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _verify() async {
    setState(() {
      _codeError = null;
      _loading = true;
    });
    final error = await errorOf(() => context
        .read<AppState>()
        .verifyCode(_email.text.trim(), _code.text.trim()));
    if (!mounted) return;
    setState(() {
      _codeError = error;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (_step == 1) {
              setState(() => _step = 0);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _step == 0 ? _buildForm() : _buildCode(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Créer un compte',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Un compte vérifié nous aide à limiter les faux signalements, tout en protégeant votre identité si vous choisissez le mode anonyme.',
            style: TextStyle(color: kMuted, height: 1.4),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nom et prénom',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Saisissez votre nom complet'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (v) => (v == null || !v.contains('@') || !v.contains('.'))
                ? 'E-mail invalide'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Téléphone',
              prefixText: '+216  ',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) => (v == null || v.replaceAll(' ', '').length != 8)
                ? 'Numéro à 8 chiffres'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pwd,
            obscureText: _obscure,
            decoration: InputDecoration(
              labelText: 'Mot de passe',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 8) ? '8 caractères minimum' : null,
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _accepted,
            onChanged: (v) => setState(() => _accepted = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              "J'accepte la charte d'utilisation et que ma position et mes médias soient utilisés pour traiter mes signalements (loi 2004-63 sur la protection des données).",
              style: TextStyle(fontSize: 13, height: 1.35),
            ),
          ),
          const SizedBox(height: 10),
          _loading
              ? const Center(child: CircularProgressIndicator())
              : BigButton(
                  label: 'Recevoir le code SMS',
                  icon: Icons.sms_outlined,
                  onPressed: _sendCode,
                ),
        ],
      ),
    );
  }

  Widget _buildCode() {
    return Column(
      key: const ValueKey('code'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vérification',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          'Entrez le code à 6 chiffres envoyé au +216 ${_phone.text.trim()}.',
          style: const TextStyle(color: kMuted, height: 1.4),
        ),
        const SizedBox(height: 28),
        TextField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 30,
            letterSpacing: 12,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: '······',
            errorText: _codeError,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _loading ? null : _resend,
            child: const Text('Renvoyer le code'),
          ),
        ),
        const SizedBox(height: 10),
        _loading
            ? const Center(child: CircularProgressIndicator())
            : BigButton(
                label: 'Vérifier et continuer',
                icon: Icons.verified_outlined,
                onPressed: _verify,
              ),
      ],
    );
  }
}
