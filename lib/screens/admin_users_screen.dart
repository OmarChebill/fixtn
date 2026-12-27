import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/catalog.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _query = '';
  Role? _role;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final q = searchKey(_query.trim());
    final list = state.users
        .where((u) =>
            (_role == null || u.role == _role) &&
            searchKey('${u.name} ${u.email} ${u.phone}').contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Utilisateurs (${state.users.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SearchBox(
              hint: 'Nom, e-mail ou téléphone',
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final r in <Role?>[null, ...Role.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r?.label ?? 'Tous'),
                      selected: _role == r,
                      onSelected: (_) => setState(() => _role = r),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'Aucun utilisateur',
                    message: 'Aucun compte ne correspond à cette recherche.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: list.length,
                    itemBuilder: (_, i) =>
                        _UserTile(list[i], isMe: list[i].id == state.user!.id),
                  ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final AppUser user;
  final bool isMe;
  const _UserTile(this.user, {required this.isMe});

  @override
  Widget build(BuildContext context) {
    final service = organisms[user.organismKey]?.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kBorder),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: kBrand.withOpacity(0.1),
            child: Icon(user.role.icon, color: user.active ? kBrand : kMuted),
          ),
          title: Text(isMe ? '${user.name} (vous)' : user.name,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: user.active ? kText : kMuted)),
          subtitle: Text(
            [
              user.role.label,
              if (service != null) service,
              if (!user.active) 'Désactivé',
            ].join(' · '),
            style: TextStyle(color: user.active ? kMuted : kUrgent),
          ),
          trailing: isMe
              ? null
              : const Icon(Icons.edit_outlined, color: kMuted, size: 20),
          onTap: isMe
              ? null
              : () => showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.white,
                    isScrollControlled: true,
                    builder: (_) => _EditSheet(user),
                  ),
        ),
      ),
    );
  }
}

class _EditSheet extends StatefulWidget {
  final AppUser user;
  const _EditSheet(this.user);

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late Role _role = widget.user.role;
  late String? _organism = widget.user.organismKey;
  late bool _active = widget.user.active;
  String? _error;

  Future<void> _save() async {
    if (_role == Role.agent && _organism == null) {
      setState(() => _error = "Choisissez le service de l'agent.");
      return;
    }
    final error = await errorOf(() => context.read<AppState>().updateUser(
        widget.user,
        role: _role,
        organismKey: _role == Role.agent ? _organism : null,
        active: _active));
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.user.name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('${widget.user.email} · ${widget.user.phone}',
                style: const TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 18),
            DropdownButtonFormField<Role>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Rôle'),
              items: [
                for (final r in Role.values)
                  DropdownMenuItem(value: r, child: Text(r.label)),
              ],
              onChanged: (r) => setState(() => _role = r!),
            ),
            if (_role == Role.agent) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _organism,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Service'),
                items: [
                  for (final o in organisms.values)
                    DropdownMenuItem(value: o.key, child: Text(o.name)),
                ],
                onChanged: (k) => setState(() => _organism = k),
              ),
            ],
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Compte actif',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Un compte désactivé ne peut plus se connecter.'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_error!, style: const TextStyle(color: kUrgent)),
              ),
            const SizedBox(height: 12),
            BigButton(label: 'Enregistrer', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
