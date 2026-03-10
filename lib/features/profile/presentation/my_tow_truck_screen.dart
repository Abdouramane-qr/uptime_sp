import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/services/supabase_service.dart';

class MyTowTruckScreen extends StatefulWidget {
  const MyTowTruckScreen({super.key});

  @override
  State<MyTowTruckScreen> createState() => _MyTowTruckScreenState();
}

class _MyTowTruckScreenState extends State<MyTowTruckScreen> {
  final List<_Truck> _trucks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTrucks();
  }

  Future<void> _loadTrucks() async {
    setState(() => _loading = true);
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) throw Exception('No active user');

      final rows = await SupabaseService.client
          .from('vehicles')
          .select('id,label,type')
          .eq('user_id', user.id)
          .order('updated_at', ascending: false);

      final list = (rows as List<dynamic>)
          .map((r) => _Truck(
                id: r['id'] as String,
                label: (r['label'] as String?) ?? 'Vehicle',
                type: (r['type'] as String?) ?? 'Other',
              ))
          .toList();

      if (!mounted) return;
      setState(() {
        _trucks
          ..clear()
          ..addAll(list);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load vehicles: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _upsertTruck(_Truck truck, {String? existingId}) async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) throw Exception('No active user');

    final payload = {
      'user_id': user.id,
      'label': truck.label,
      'type': truck.type,
    };

    if (existingId == null) {
      await SupabaseService.client.from('vehicles').insert(payload);
    } else {
      await SupabaseService.client.from('vehicles').update(payload).eq('id', existingId);
    }
  }

  Future<void> _deleteTruck(String id) async {
    await SupabaseService.client.from('vehicles').delete().eq('id', id);
  }

  void _openTruckForm({_Truck? truck}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _TruckFormSheet(
        initial: truck,
        onSave: (t) async {
          try {
            await _upsertTruck(t, existingId: truck?.id);
            if (!mounted) return;
            Navigator.pop(context);
            await _loadTrucks();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(truck == null ? 'Vehicle added.' : 'Vehicle updated.')),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Save failed: $e')),
            );
          }
        },
      ),
    );
  }

  void _confirmDelete(_Truck truck) {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Iconsax.trash, color: AppColors.danger),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Delete this vehicle?',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 6),
                const Text(
                  'This action is irreversible.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DialogBtn(
                        text: 'Cancel',
                        outline: true,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DialogBtn(
                        text: 'Delete',
                        danger: true,
                        onTap: () async {
                          Navigator.pop(context);
                          try {
                            await _deleteTruck(truck.id);
                            await _loadTrucks();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Vehicle deleted.')),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Delete failed: $e')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(74),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .04),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _TopIcon(icon: Iconsax.arrow_left_2, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'My truck',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  _TopIcon(icon: Iconsax.add, onTap: () => _openTruckForm()),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              children: [
                _glassCard(
                  child: Row(
                    children: [
                      Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(Iconsax.truck_fast, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Registered vehicles',
                              style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Add, edit and delete your trucks synced with your account.',
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_trucks.isEmpty)
                  _empty()
                else
                  ..._trucks.map((t) => _card(
                        marginBottom: 10,
                        child: Row(
                          children: [
                            Container(
                              height: 54,
                              width: 54,
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: const Color(0xFFE5E7EB)),
                              ),
                              child: const Icon(Iconsax.truck, color: AppColors.textPrimary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      _pill(icon: Iconsax.category, text: t.type),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _IconPill(icon: Iconsax.edit_2, onTap: () => _openTruckForm(truck: t)),
                            const SizedBox(width: 8),
                            _IconPill(icon: Iconsax.trash, danger: true, onTap: () => _confirmDelete(t)),
                          ],
                        ),
                      )),
              ],
            ),
    );
  }

  Widget _empty() {
    return _card(
      child: Column(
        children: [
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Iconsax.add_circle, size: 26, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          const Text('No trucks', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text(
            'Add your vehicle to receive jobs.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openTruckForm,
              icon: const Icon(Iconsax.add, color: Colors.black),
              label: const Text('Add a truck', style: TextStyle(fontWeight: FontWeight.w900)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill({required IconData icon, required String text}) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child, double marginBottom = 0}) {
    return Container(
      margin: EdgeInsets.only(bottom: marginBottom),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .03),
            blurRadius: 16,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 22,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _TruckFormSheet extends StatefulWidget {
  final _Truck? initial;
  final ValueChanged<_Truck> onSave;
  const _TruckFormSheet({required this.onSave, this.initial});

  @override
  State<_TruckFormSheet> createState() => _TruckFormSheetState();
}

class _TruckFormSheetState extends State<_TruckFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _type;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.initial?.label ?? '');
    _type = TextEditingController(text: widget.initial?.type ?? '');
  }

  @override
  void dispose() {
    _label.dispose();
    _type.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSave(
      _Truck(
        id: widget.initial?.id ?? '',
        label: _label.text.trim(),
        type: _type.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: pad),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 5,
                width: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    widget.initial == null ? 'Add a truck' : 'Edit truck',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Iconsax.close_circle),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _label,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle label',
                        prefixIcon: Icon(Iconsax.truck),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required field' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _type,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle type',
                        prefixIcon: Icon(Iconsax.category),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required field' : null,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _save,
                        icon: const Icon(Iconsax.tick_circle, color: Colors.black),
                        label: Text(
                          widget.initial == null ? 'Add' : 'Save',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _TopIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Icon(icon, color: AppColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;
  const _IconPill({required this.icon, required this.onTap, this.danger = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: danger ? AppColors.danger.withValues(alpha: .10) : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Icon(icon, size: 18, color: danger ? AppColors.danger : AppColors.textPrimary),
      ),
    );
  }
}

class _DialogBtn extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool outline;
  final bool danger;
  const _DialogBtn({required this.text, required this.onTap, this.outline = false, this.danger = false});

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? AppColors.danger
        : outline
            ? Colors.white
            : AppColors.primary;
    final fg = outline ? AppColors.textPrimary : Colors.black;
    final border = outline ? BorderSide(color: AppColors.textPrimary.withValues(alpha: .15)) : BorderSide.none;

    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: border,
        ),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }
}

class _Truck {
  final String id;
  final String label;
  final String type;

  const _Truck({required this.id, required this.label, required this.type});
}
