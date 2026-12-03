import 'package:flutter/material.dart';
import '../core/utils/app_toast.dart';
import 'lookup_picker_modal.dart';

class NomorPoField extends StatefulWidget {
  final String value;
  final String custKode;
  final void Function(String key, dynamic value) onChange;

  const NomorPoField({
    super.key,
    required this.value,
    required this.custKode,
    required this.onChange,
  });

  @override
  State<NomorPoField> createState() => _NomorPoFieldState();
}

class _NomorPoFieldState extends State<NomorPoField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant NomorPoField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _normalizeDate(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty) return null;
    final parsed = DateTime.tryParse(s);
    if (parsed != null) {
      final d = parsed.isUtc ? parsed.toLocal() : parsed;
      final y = d.year.toString().padLeft(4, '0');
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      return '$y-$m-$day';
    }
    return s.length >= 10 ? s.substring(0, 10) : s;
  }

  Future<void> _openSetoranLookup() async {
    final custKode = widget.custKode.trim();
    if (custKode.isEmpty) {
      AppToast.warning(
        context,
        'Customer harus dipilih dulu sebelum mencari DP.',
      );
      return;
    }

    final selected = await showSetoranPembayaranPickerModal(
      context,
      custKode: custKode,
    );
    if (!mounted || selected == null) return;

    final nomor = selected['Nomor']?.toString().trim() ?? '';
    if (nomor.isEmpty) return;

    widget.onChange('NomorPO', nomor);
    final tglPo = _normalizeDate(selected['Tanggal']);
    if (tglPo != null && tglPo.isNotEmpty) {
      widget.onChange('TglPO', tglPo);
    }
    AppToast.success(context, 'Nomor PO diisi dari setoran: $nomor');
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.isNotEmpty;

    return TextFormField(
      controller: _controller,
      decoration: InputDecoration(
        labelText: 'Nomor PO',
        hintText: 'Ketik PO atau cari DP...',
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: const OutlineInputBorder(),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasText)
              IconButton(
                icon: const Icon(Icons.close, size: 18, color: Colors.red),
                tooltip: 'Hapus Nomor PO',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _controller.clear();
                  widget.onChange('NomorPO', '');
                },
              ),
            IconButton(
              icon: const Icon(Icons.search, size: 20),
              tooltip: 'Cari DP dari Penerimaan',
              visualDensity: VisualDensity.compact,
              onPressed: _openSetoranLookup,
            ),
          ],
        ),
      ),
      onChanged: (val) => widget.onChange('NomorPO', val),
    );
  }
}
