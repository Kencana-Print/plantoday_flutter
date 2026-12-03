import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../models/sales_order_model.dart';
import '../../../widgets/ui/app_card.dart';

class SalesOrderTabAlokasi extends StatelessWidget {
  final Map<String, dynamic> form;
  final List<SalesOrderAlokasiItem> alokasi;
  final Set<String> invalidFields;
  final VoidCallback onStateChange;
  final VoidCallback? onSelectHistoryAlokasi;

  const SalesOrderTabAlokasi({
    super.key,
    required this.form,
    required this.alokasi,
    this.invalidFields = const {},
    required this.onStateChange,
    this.onSelectHistoryAlokasi,
  });

  int get _totalQtyAlokasi => alokasi.fold(0, (s, a) => s + a.jumlah);
  int get _qtyOrder => (form['Jumlah'] as num?)?.toInt() ?? 0;

  Future<void> _openPasteExcelDialog(BuildContext context) async {
    final pasteCtrl = TextEditingController();
    bool skipHeader = true;

    final imported = await showDialog<List<SalesOrderAlokasiItem>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          return AlertDialog(
            title: const Text(
              'Import Alokasi dari Excel',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Salin baris dari Excel / Spreadsheet lalu tempel di bawah.\n'
                    'Urutan kolom: Alamat | Nama Toko | Kota | Kontak Person | No. HP | Jumlah',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Baris pertama adalah header (lewati)',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    value: skipHeader,
                    onChanged: (v) =>
                        setDlgState(() => skipHeader = v ?? true),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: pasteCtrl,
                    maxLines: 7,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      hintText:
                          'Contoh:\nJl. Merdeka 10\tToko Jaya\tSolo\tBudi\t081234\t50',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: 'Tempel dari Clipboard',
                        icon: const Icon(Icons.content_paste, size: 18),
                        onPressed: () async {
                          final data = await Clipboard.getData('text/plain');
                          if (data?.text != null) {
                            pasteCtrl.text = data!.text!;
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  final parsed = parseAlokasiTabularText(
                    pasteCtrl.text,
                    skipHeader: skipHeader,
                  );
                  Navigator.pop(ctx, parsed);
                },
                child: const Text('Import'),
              ),
            ],
          );
        },
      ),
    );
    pasteCtrl.dispose();

    if (imported == null) return;
    if (imported.isEmpty) {
      if (context.mounted) {
        AppToast.warning(
          context,
          'Tidak ada baris valid ditemukan. Pastikan kolom Alamat terisi.',
        );
      }
      return;
    }

    final startUrut = alokasi.length;
    for (var i = 0; i < imported.length; i++) {
      imported[i].urut = startUrut + i + 1;
      alokasi.add(imported[i]);
    }
    onStateChange();
    if (context.mounted) {
      AppToast.success(
        context,
        '${imported.length} baris alokasi ditambahkan. Total: ${alokasi.length} baris.',
      );
    }
  }

  /// Parses tab-separated (Excel clipboard) or comma-separated lines into [SalesOrderAlokasiItem].
  static List<SalesOrderAlokasiItem> parseAlokasiTabularText(
    String raw, {
    bool skipHeader = true,
  }) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trimRight())
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return const [];

    final startIdx = (skipHeader && lines.length > 1) ? 1 : 0;
    final result = <SalesOrderAlokasiItem>[];
    for (var i = startIdx; i < lines.length; i++) {
      final line = lines[i];
      final cols = line.contains('\t') ? line.split('\t') : line.split(',');
      String col(int idx) => idx < cols.length ? cols[idx].trim() : '';
      final alamat = col(0);
      if (alamat.isEmpty) continue;
      final qtyStr = col(5).replaceAll(RegExp(r'[^0-9]'), '');
      result.add(
        SalesOrderAlokasiItem(
          urut: result.length + 1,
          alamat: alamat,
          toko: col(1),
          kota: col(2),
          person: col(3),
          hp: col(4),
          jumlah: int.tryParse(qtyStr) ?? 0,
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final totalAlokasi = _totalQtyAlokasi;
    final qtyOrder = _qtyOrder;
    final isMismatch =
        totalAlokasi > 0 && qtyOrder > 0 && totalAlokasi != qtyOrder;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Daftar Alokasi Pengiriman',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Opsional',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.blueGrey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.table_chart_outlined, size: 15),
                      label: const Text(
                        'Import Excel',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _openPasteExcelDialog(context),
                    ),
                    if (onSelectHistoryAlokasi != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.history, size: 15),
                        label: const Text(
                          'Dari Riwayat',
                          style: TextStyle(fontSize: 12),
                        ),
                        onPressed: onSelectHistoryAlokasi,
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add, size: 15),
                      label: const Text(
                        'Tambah Baris',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        alokasi.add(
                          SalesOrderAlokasiItem(urut: alokasi.length + 1),
                        );
                        onStateChange();
                      },
                    ),
                  ],
                ),
                if (alokasi.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: (invalidFields.contains('AlokasiQty') || isMismatch)
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            (invalidFields.contains('AlokasiQty') || isMismatch)
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Alokasi: $totalAlokasi / $qtyOrder pcs',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isMismatch
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '${alokasi.length} tujuan',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        if (isMismatch) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Total Qty Alokasi ($totalAlokasi) belum sama dengan Jumlah SO ($qtyOrder). Silahkan cek kembali.',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFB45309),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (alokasi.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Opsional: Tambahkan atau import jika pengiriman dipecah ke beberapa alamat/toko.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: alokasi.length,
                    separatorBuilder: (_, _) => const Divider(height: 22),
                    itemBuilder: (context, idx) {
                      final a = alokasi[idx];
                      return KeyedSubtree(
                        key: ObjectKey(a),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Tujuan #${idx + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                                  tooltip: 'Hapus Baris',
                                  onPressed: () {
                                    alokasi.removeAt(idx);
                                    onStateChange();
                                  },
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    initialValue: a.toko,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Toko',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                    onChanged: (v) => a.toko = v,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: a.jumlah > 0
                                        ? a.jumlah.toString()
                                        : '',
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Jumlah',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                    onChanged: (v) {
                                      a.jumlah = int.tryParse(v) ?? 0;
                                      onStateChange();
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              initialValue: a.alamat,
                              decoration: const InputDecoration(
                                labelText: 'Alamat Lengkap',
                                isDense: true,
                                border: OutlineInputBorder(),
                              ),
                              style: const TextStyle(fontSize: 12),
                              onChanged: (v) => a.alamat = v,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: a.kota,
                                    decoration: const InputDecoration(
                                      labelText: 'Kota',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                    onChanged: (v) => a.kota = v,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: a.person,
                                    decoration: const InputDecoration(
                                      labelText: 'Kontak Person',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                    onChanged: (v) => a.person = v,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: a.hp,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText: 'No. HP',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                    onChanged: (v) => a.hp = v,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
