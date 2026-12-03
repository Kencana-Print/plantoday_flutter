import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_compress_helper.dart';
import '../../../models/sales_order_model.dart';
import '../../../widgets/form_flow_helper.dart';
import '../../../widgets/nomor_po_field.dart';
import '../../../widgets/ui/app_card.dart';

class SalesOrderTabUkuran extends StatefulWidget {
  final List<SalesOrderSizeItem> sizes;
  final List<SalesOrderKomponenItem> komponen;
  final Map<String, dynamic> form;
  final bool isEdit;
  final int formVersion;
  final Set<String> invalidFields;
  final VoidCallback onSyncToKetUkuran;
  final VoidCallback onLoadStandarUkuran;
  final VoidCallback onStateChange;
  final Uint8List? accImageBytes;
  final String? accImageName;
  final Function(Uint8List bytes, String filename) onPickAccBukti;
  final Function(String key, dynamic value) onChange;

  const SalesOrderTabUkuran({
    super.key,
    required this.sizes,
    required this.komponen,
    required this.form,
    required this.isEdit,
    required this.formVersion,
    this.invalidFields = const {},
    required this.onSyncToKetUkuran,
    required this.onLoadStandarUkuran,
    required this.onStateChange,
    this.accImageBytes,
    this.accImageName,
    required this.onPickAccBukti,
    required this.onChange,
  });

  @override
  State<SalesOrderTabUkuran> createState() => _SalesOrderTabUkuranState();
}

class _SalesOrderTabUkuranState extends State<SalesOrderTabUkuran> {
  bool _isSizeExpanded = false;
  final Set<String> _pinnedSizes = {};

  bool _isKomponenExpanded = false;
  final Set<String> _pinnedKomponen = {};

  int get totalQtySize => widget.sizes.fold(0, (sum, item) => sum + item.qty);

  Widget _buildHeaderCell(String label, {TextAlign textAlign = TextAlign.center}) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5),
        textAlign: textAlign,
      ),
    );
  }

  Widget _buildDimCell({
    required String keyId,
    required double value,
    required bool enabled,
    required String sizeName,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: TextFormField(
        key: ValueKey('so_size_${keyId}_${sizeName}_${widget.formVersion}'),
        initialValue: value > 0 ? value.toString() : '',
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          isDense: true,
          filled: !enabled,
          fillColor: !enabled ? const Color(0xFFF1F5F9) : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          border: const OutlineInputBorder(),
        ),
        style: const TextStyle(fontSize: 12, height: 1.2),
        textAlign: TextAlign.right,
        onChanged: (val) {
          if (!_isSizeExpanded) {
            _pinnedSizes.add(sizeName);
          }
          onChanged(double.tryParse(val) ?? 0.0);
          widget.onStateChange();
        },
      ),
    );
  }

  bool _hasSizeValue(SalesOrderSizeItem s) =>
      s.qty > 0 ||
      s.ld > 0 ||
      s.pb > 0 ||
      s.plPendek > 0 ||
      s.plPanjang > 0 ||
      s.pBahu > 0 ||
      s.lLengan > 0 ||
      s.lManset > 0 ||
      s.lPinggang > 0 ||
      s.pCelana > 0 ||
      s.lPanggul > 0 ||
      s.lPaha > 0 ||
      s.pesak > 0 ||
      s.lLutut > 0 ||
      s.lBawah > 0;
  bool _hasKomponenValue(SalesOrderKomponenItem k) =>
      k.pakai || k.ket.trim().isNotEmpty;

  void _toggleSizeExpanded() {
    setState(() {
      _isSizeExpanded = !_isSizeExpanded;
      if (!_isSizeExpanded) {
        _pinnedSizes.clear();
      }
    });
  }

  void _toggleKomponenExpanded() {
    setState(() {
      _isKomponenExpanded = !_isKomponenExpanded;
      if (!_isKomponenExpanded) {
        _pinnedKomponen.clear();
      }
    });
  }

  Future<void> _pickImage(Function(Uint8List, String) callback) async {
    final picker = ImagePicker();
    final res = await ImageCompressHelper.pickAndCompress(
      picker,
      source: ImageSource.gallery,
    );
    if (res != null) {
      callback(res.bytes, res.name);
    }
  }

  String _formatDateDisplay(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final local = parsed.isUtc ? parsed.toLocal() : parsed;
    final d = local.day.toString().padLeft(2, '0');
    return '$d ${months[local.month - 1]} ${local.year}';
  }

  Future<void> _selectDate(
    BuildContext context,
    String key,
    String currentVal, {
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final now = DateTime.now();
    DateTime initial = DateTime.tryParse(currentVal) ?? now;
    DateTime minDate = firstDate ?? DateTime(2020);
    DateTime maxDate = lastDate ?? DateTime(2035);

    if (key == 'DatelinePO') {
      final tglPoStr = widget.form['TglPO']?.toString().trim() ?? '';
      final tglPo = tglPoStr.length >= 10
          ? DateTime.tryParse(tglPoStr.substring(0, 10))
          : null;
      if (tglPo != null && tglPo.isAfter(minDate)) {
        minDate = DateTime(tglPo.year, tglPo.month, tglPo.day);
      }
    }

    if (initial.isBefore(minDate)) initial = minDate;
    if (initial.isAfter(maxDate)) initial = maxDate;

    if (!mounted) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked != null) {
      widget.onChange(key, DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    final isEdit = widget.isEdit;
    final invalidFields = widget.invalidFields;
    final sizes = widget.sizes;
    final komponen = widget.komponen;
    final accImageBytes = widget.accImageBytes;
    final accImageName = widget.accImageName;
    final onChange = widget.onChange;
    final onStateChange = widget.onStateChange;

    final divisi = form['Divisi']?.toString() ?? '1';
    final isDivisi3 = divisi.startsWith('3');
    final isDivisi4 = divisi.startsWith('4');
    final isDivisiGarmenAtauKaosan = isDivisi3 || isDivisi4;
    final joKode = form['JoKode']?.toString().toUpperCase().trim() ?? '';
    final jenisOrderUpper =
        form['JenisOrder']?.toString().toUpperCase().trim() ?? '';
    final isJoBebasUkuran = joKode == 'CM' ||
        (joKode == 'LL' && !isDivisi3) ||
        jenisOrderUpper.contains('CELEMEK');
    final kategoriUkuran = joKode == 'CL'
        ? 'BAWAHAN'
        : (joKode == 'WP' ? 'WEARPACK' : 'ATASAN');
    final showKolomAtasan = isDivisiGarmenAtauKaosan &&
        (kategoriUkuran == 'ATASAN' || kategoriUkuran == 'WEARPACK');
    final showKolomBawahan = isDivisiGarmenAtauKaosan &&
        (kategoriUkuran == 'BAWAHAN' || kategoriUkuran == 'WEARPACK');
    final isStandarKlien = form['StandarUkuran']?.toString() == 'KLIEN';
    const nonSizeJo = ['BR', 'SB', 'SD', 'PL', 'DP', 'TG', 'PM', 'LL', 'CM'];
    final needsDetailSizeCheck = isDivisi4 &&
        !nonSizeJo.contains(joKode) &&
        !jenisOrderUpper.contains('CELEMEK');
    final qtyOrder = (form['Jumlah'] as num?)?.toInt() ?? 0;
    final hasMemo = form['Memo']?.toString().isNotEmpty == true;

    final filledSizesCount = sizes.where(_hasSizeValue).length;
    final visibleSizes = _isSizeExpanded
        ? sizes
        : sizes
              .where((s) => _hasSizeValue(s) || _pinnedSizes.contains(s.size))
              .toList();

    final filledKomponenCount = komponen.where(_hasKomponenValue).length;
    final visibleKomponen = _isKomponenExpanded
        ? komponen
        : komponen
              .where(
                (k) => _hasKomponenValue(k) || _pinnedKomponen.contains(k.kode),
              )
              .toList();

    return SingleChildScrollView(
      key: ValueKey('so_tab_ukuran_${widget.formVersion}'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── SEKSI 1: PERSETUJUAN CUSTOMER (ACC) ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '1. Persetujuan Customer (ACC)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    if (!hasMemo)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Wajib jika tanpa MAP',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: invalidFields.contains('AccCustomer')
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFDC2626),
                            width: 1.4,
                          ),
                          color: const Color(0xFFFEF2F2),
                        )
                      : null,
                  padding: invalidFields.contains('AccCustomer')
                      ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
                      : EdgeInsets.zero,
                  child: Row(
                    children: [
                      Checkbox(
                        value: form['AccCustomer'] == 'Y',
                        onChanged: (val) {
                          final isY = val == true;
                          onChange('AccCustomer', isY ? 'Y' : 'N');
                          if (isY &&
                              (form['AccTanggal']?.toString().isEmpty ??
                                  true)) {
                            onChange(
                              'AccTanggal',
                              DateFormat('yyyy-MM-dd').format(DateTime.now()),
                            );
                          }
                        },
                      ),
                      const Expanded(
                        child: Text(
                          'Customer Sudah Setuju (ACC)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (invalidFields.contains('AccCustomer'))
                  Padding(
                    padding: EdgeInsets.only(top: 4, left: 4),
                    child: Text(
                      'Persetujuan customer wajib diaktifkan jika tanpa MAP',
                      style: TextStyle(fontSize: 11, color: Color(0xFFDC2626)),
                    ),
                  ),
                if (!hasMemo && form['AccCustomer'] != 'Y') ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: Color(0xFFB45309),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SO tanpa MAP tidak bisa disimpan sebelum ada persetujuan customer.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (form['AccCustomer'] == 'Y') ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _selectDate(
                      context,
                      'AccTanggal',
                      form['AccTanggal']?.toString() ?? '',
                    ),
                    child: InputDecorator(
                      decoration: applyInvalidDecoration(
                        const InputDecoration(
                          labelText: 'Tanggal ACC Customer *',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today, size: 16),
                        ),
                        invalidFields.contains('AccTanggal'),
                      ),
                      child: Text(
                        _formatDateDisplay(form['AccTanggal']?.toString()),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (accImageBytes != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        accImageBytes,
                        height: 140,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ] else if (isEdit &&
                      form['Nomor']?.toString().isNotEmpty == true) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        '${ApiConfig.imageBaseUrl}/images/${(form['Cab']?.toString().trim().isNotEmpty == true) ? form['Cab'].toString().trim() : 'HO-'}/${Uri.encodeComponent(form['Nomor'])}-acc.jpg',
                        height: 140,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(widget.onPickAccBukti),
                      style: invalidFields.contains('AccImage')
                          ? OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFFDC2626),
                                width: 1.4,
                              ),
                              foregroundColor: const Color(0xFFDC2626),
                            )
                          : null,
                      icon: const Icon(Icons.screenshot, size: 16),
                      label: Text(
                        accImageName != null
                            ? 'Ganti Bukti ACC ($accImageName)'
                            : 'Upload Screenshot Bukti ACC *',
                      ),
                    ),
                  ),
                  if (invalidFields.contains('AccImage'))
                    const Padding(
                      padding: EdgeInsets.only(top: 4, left: 4),
                      child: Text(
                        'Bukti screenshot ACC wajib diupload',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 2: DOKUMEN PO CUSTOMER ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '2. Dokumen PO Customer',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    if (form['NomorPO']?.toString().isEmpty ?? true)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Opsional',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                NomorPoField(
                  value: form['NomorPO']?.toString() ?? '',
                  custKode: form['CustKode']?.toString() ?? '',
                  onChange: onChange,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(
                          context,
                          'TglPO',
                          form['TglPO']?.toString() ?? '',
                        ),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Tanggal PO',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.calendar_today, size: 16),
                          ),
                          child: Text(
                            form['TglPO']?.toString().isNotEmpty == true
                                ? form['TglPO']
                                : '-',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(
                          context,
                          'DatelinePO',
                          form['DatelinePO']?.toString() ?? '',
                        ),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Dateline PO',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.event, size: 16),
                          ),
                          child: Text(
                            form['DatelinePO']?.toString().isNotEmpty == true
                                ? form['DatelinePO']
                                : '-',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4, left: 8),
                  child: Text(
                    'Catatan: Isi Dateline PO setelah Tanggal PO (Dateline PO >= Tgl PO).',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF757575),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 3: BREAKDOWN SIZE ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: _toggleSizeExpanded,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '3. Breakdown Size',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (filledSizesCount > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '$filledSizesCount terisi',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isSizeExpanded ? 'Tutup' : 'Buka',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                _isSizeExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Qty Size: $totalQtySize',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: (needsDetailSizeCheck &&
                                      totalQtySize != qtyOrder)
                                  ? Colors.red
                                  : Colors.green.shade700,
                            ),
                          ),
                          Text(
                            'Qty Order SO: $qtyOrder',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (isDivisiGarmenAtauKaosan)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.straighten, size: 14),
                            label: const Text(
                              'Standar',
                              style: TextStyle(fontSize: 11),
                            ),
                            onPressed: widget.onLoadStandarUkuran,
                          ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.sync, size: 14),
                          label: const Text(
                            'Update Ket. Ukuran',
                            style: TextStyle(fontSize: 11),
                          ),
                          onPressed: widget.onSyncToKetUkuran,
                        ),
                      ],
                    ),
                  ],
                ),
                if (needsDetailSizeCheck && totalQtySize != qtyOrder) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: invalidFields.contains('SizeQty')
                          ? const Color(0xFFFEF2F2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: invalidFields.contains('SizeQty')
                          ? Border.all(color: const Color(0xFFDC2626))
                          : null,
                    ),
                    child: Text(
                      'Divisi Garmen: Total Qty Size ($totalQtySize) harus sama dengan Jumlah Order SO ($qtyOrder).',
                      style: TextStyle(
                        fontSize: 11,
                        color: invalidFields.contains('SizeQty')
                            ? const Color(0xFFDC2626)
                            : Colors.red.shade700,
                        fontWeight: invalidFields.contains('SizeQty')
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (sizes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Tidak ada master ukuran.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else if (visibleSizes.isEmpty)
                  InkWell(
                    onTap: _toggleSizeExpanded,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.expand_more,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Belum ada size terisi (${sizes.length} ukuran tersedia) · Ketuk untuk buka',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Table(
                      border: TableBorder.all(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      defaultColumnWidth: const FixedColumnWidth(72),
                      columnWidths: const {
                        0: FixedColumnWidth(100),
                        1: FixedColumnWidth(80),
                      },
                      children: [
                        TableRow(
                          decoration: BoxDecoration(color: Colors.grey.shade100),
                          children: [
                            _buildHeaderCell(
                              'Size',
                              textAlign: TextAlign.left,
                            ),
                            _buildHeaderCell(
                              'Qty',
                              textAlign: TextAlign.right,
                            ),
                            if (showKolomAtasan) ...[
                              _buildHeaderCell(
                                'LD',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'PB',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'PL Pdk',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'PL Pjg',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'P. Bahu',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Lgn',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Mnst',
                                textAlign: TextAlign.right,
                              ),
                            ],
                            if (showKolomBawahan) ...[
                              _buildHeaderCell(
                                'L. Pgg',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'P. Cln',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Pgl',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Paha',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'Pesak',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Ltt',
                                textAlign: TextAlign.right,
                              ),
                              _buildHeaderCell(
                                'L. Bwh',
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ],
                        ),
                        ...visibleSizes.map((s) {
                          final rowEditable =
                              isJoBebasUkuran ||
                              !isDivisiGarmenAtauKaosan ||
                              isStandarKlien ||
                              !s.adaStandar;
                          final dimEnabled = s.qty > 0 && rowEditable;
                          return TableRow(
                            key: ValueKey('so_size_row_${s.size}'),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Text(
                                  s.size,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: TextFormField(
                                  key: ValueKey(
                                    'so_size_qty_${s.size}_${widget.formVersion}',
                                  ),
                                  initialValue:
                                      s.qty > 0 ? s.qty.toString() : '',
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    border: OutlineInputBorder(),
                                  ),
                                  style: const TextStyle(fontSize: 12, height: 1.2),
                                  textAlign: TextAlign.right,
                                  onChanged: (val) {
                                    if (!_isSizeExpanded) {
                                      _pinnedSizes.add(s.size);
                                    }
                                    s.qty = int.tryParse(val) ?? 0;
                                    onStateChange();
                                  },
                                ),
                              ),
                              if (showKolomAtasan) ...[
                                _buildDimCell(
                                  keyId: 'ld',
                                  value: s.ld,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.ld = v,
                                ),
                                _buildDimCell(
                                  keyId: 'pb',
                                  value: s.pb,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.pb = v,
                                ),
                                _buildDimCell(
                                  keyId: 'plPendek',
                                  value: s.plPendek,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.plPendek = v,
                                ),
                                _buildDimCell(
                                  keyId: 'plPanjang',
                                  value: s.plPanjang,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.plPanjang = v,
                                ),
                                _buildDimCell(
                                  keyId: 'pBahu',
                                  value: s.pBahu,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.pBahu = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lLengan',
                                  value: s.lLengan,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lLengan = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lManset',
                                  value: s.lManset,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lManset = v,
                                ),
                              ],
                              if (showKolomBawahan) ...[
                                _buildDimCell(
                                  keyId: 'lPinggang',
                                  value: s.lPinggang,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lPinggang = v,
                                ),
                                _buildDimCell(
                                  keyId: 'pCelana',
                                  value: s.pCelana,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.pCelana = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lPanggul',
                                  value: s.lPanggul,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lPanggul = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lPaha',
                                  value: s.lPaha,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lPaha = v,
                                ),
                                _buildDimCell(
                                  keyId: 'pesak',
                                  value: s.pesak,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.pesak = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lLutut',
                                  value: s.lLutut,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lLutut = v,
                                ),
                                _buildDimCell(
                                  keyId: 'lBawah',
                                  value: s.lBawah,
                                  enabled: dimEnabled,
                                  sizeName: s.size,
                                  onChanged: (v) => s.lBawah = v,
                                ),
                              ],
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                  if (sizes.length > visibleSizes.length ||
                      _isSizeExpanded) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _toggleSizeExpanded,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isSizeExpanded
                                  ? Icons.unfold_less
                                  : Icons.unfold_more,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isSizeExpanded ? 'Tutup' : 'Tampilkan semua',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 4: KOMPONEN KHUSUS ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: _toggleKomponenExpanded,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '4. Komponen Khusus',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (filledKomponenCount > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Text(
                              '$filledKomponenCount dipilih',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isKomponenExpanded ? 'Tutup' : 'Buka',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                _isKomponenExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (komponen.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Tidak ada komponen khusus.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else if (visibleKomponen.isEmpty)
                  InkWell(
                    onTap: _toggleKomponenExpanded,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.expand_more,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Belum ada komponen dipilih (${komponen.length} tersedia) · Ketuk untuk buka',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visibleKomponen.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final k = visibleKomponen[idx];
                      return Row(
                        key: ValueKey('so_komponen_${k.kode}'),
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Checkbox(
                            value: k.pakai,
                            onChanged: (val) {
                              if (!_isKomponenExpanded) {
                                _pinnedKomponen.add(k.kode);
                              }
                              k.pakai = val == true;
                              onStateChange();
                            },
                          ),
                          SizedBox(
                            width: 100,
                            child: Text(
                              k.nama,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('so_komponen_ket_${k.kode}'),
                              initialValue: k.ket,
                              decoration: InputDecoration(
                                hintText: k.pakai
                                    ? 'Keterangan komponen...'
                                    : 'Keterangan...',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                              style: const TextStyle(fontSize: 12),
                              enabled: k.pakai,
                              onChanged: (val) {
                                if (!_isKomponenExpanded) {
                                  _pinnedKomponen.add(k.kode);
                                }
                                k.ket = val;
                                onStateChange();
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (komponen.length > visibleKomponen.length ||
                      _isKomponenExpanded) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _toggleKomponenExpanded,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isKomponenExpanded
                                  ? Icons.unfold_less
                                  : Icons.unfold_more,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isKomponenExpanded ? 'Tutup' : 'Tampilkan semua',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
