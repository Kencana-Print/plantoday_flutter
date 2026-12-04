import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../repositories/penawaran_repository.dart';
import 'ui/detail_widgets.dart';

/// Meminta alasan close dari master alasan batal. Null jika dibatalkan.
Future<String?> showCloseReasonDialog(
  BuildContext context, {
  required String title,
  required String nomor,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CloseReasonDialog(title: title, nomor: nomor),
  );
}

class _CloseReasonDialog extends ConsumerStatefulWidget {
  final String title;
  final String nomor;

  const _CloseReasonDialog({required this.title, required this.nomor});

  @override
  ConsumerState<_CloseReasonDialog> createState() => _CloseReasonDialogState();
}

class _CloseReasonDialogState extends ConsumerState<_CloseReasonDialog> {
  /// Null selama daftar masih dimuat.
  List<String>? _options;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final master = await ref
        .read(penawaranRepositoryProvider)
        .getMasterPenawaranBatal();
    if (!mounted) return;
    setState(() {
      // Dropdown menolak nilai kembar, jadi disaring lewat Set.
      _options = {
        for (final item in master)
          if ((item['nama'] ?? '').trim().isNotEmpty) item['nama']!.trim(),
      }.toList();
    });
  }

  void _retry() {
    setState(() => _options = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return DetailDialog(
      title: widget.title,
      message: 'Pilih alasan untuk menutup ${widget.nomor}.',
      confirmText: 'Close',
      onConfirm: selected == null
          ? null
          : () => Navigator.pop(context, selected),
      field: _buildField(),
    );
  }

  Widget _buildField() {
    final options = _options;
    if (options == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (options.isEmpty) {
      return Row(
        children: [
          const Expanded(
            child: Text(
              'Daftar alasan tidak dapat dimuat.',
              style: TextStyle(fontSize: 13, color: AppColors.danger),
            ),
          ),
          TextButton(onPressed: _retry, child: const Text('Coba Lagi')),
        ],
      );
    }
    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Alasan Close *'),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => setState(() => _selected = value),
    );
  }
}
