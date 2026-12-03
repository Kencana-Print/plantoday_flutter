import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_compress_helper.dart';
import '../../../models/map_model.dart';
import '../../../widgets/form_flow_helper.dart';
import '../../../widgets/nomor_po_field.dart';
import '../../../widgets/ui/app_card.dart';

class MapTabUkuran extends StatefulWidget {
  final List<MapSizeItem> sizes;
  final List<MapKomponenItem> komponen;
  final VoidCallback onSyncToKetUkuran;
  final VoidCallback onStateChange;
  final Map<String, dynamic> form;
  final bool isEdit;
  final Set<String> invalidFields;
  final Uint8List? poImageBytes;
  final String? poImageName;
  final Uint8List? accImageBytes;
  final String? accImageName;
  final Function(Uint8List bytes, String filename) onPickPoFile;
  final Function(Uint8List bytes, String filename) onPickAccBukti;
  final Function(String key, dynamic value) onChange;

  const MapTabUkuran({
    super.key,
    required this.sizes,
    required this.komponen,
    required this.onSyncToKetUkuran,
    required this.onStateChange,
    required this.form,
    required this.isEdit,
    this.invalidFields = const {},
    this.poImageBytes,
    this.poImageName,
    this.accImageBytes,
    this.accImageName,
    required this.onPickPoFile,
    required this.onPickAccBukti,
    required this.onChange,
  });

  @override
  State<MapTabUkuran> createState() => _MapTabUkuranState();
}

class _MapTabUkuranState extends State<MapTabUkuran> {
  bool _isSizeExpanded = false;
  final Set<String> _pinnedSizes = {};

  bool _isKomponenExpanded = false;
  final Set<String> _pinnedKomponen = {};

  int get totalQtySize => widget.sizes.fold(0, (sum, item) => sum + item.qty);

  bool _hasSizeValue(MapSizeItem s) => s.qty > 0 || s.lb > 0 || s.pb > 0;
  bool _hasKomponenValue(MapKomponenItem k) =>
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

  Future<void> _selectDate(
    BuildContext context,
    String key,
    String currentVal,
  ) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(currentVal) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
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
    final poImageBytes = widget.poImageBytes;
    final poImageName = widget.poImageName;
    final accImageBytes = widget.accImageBytes;
    final accImageName = widget.accImageName;
    final onChange = widget.onChange;
    final onStateChange = widget.onStateChange;

    final divisi = form['Divisi']?.toString() ?? '1';
    final isDivisi3 = divisi.startsWith('3');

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
                    if (!isDivisi3 && !isEdit)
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
                          'WAJIB',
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
                          'Customer Sudah Setuju',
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
                  const Padding(
                    padding: EdgeInsets.only(top: 4, left: 4),
                    child: Text(
                      'Persetujuan customer wajib dicentang',
                      style: TextStyle(fontSize: 11, color: Color(0xFFDC2626)),
                    ),
                  ),
                if (!isDivisi3 && !isEdit && form['AccCustomer'] != 'Y') ...[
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
                            'MAP tidak bisa disimpan sebelum ada persetujuan customer.',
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
                        form['AccTanggal']?.toString().isNotEmpty == true
                            ? form['AccTanggal']
                            : '-',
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
                        '${ApiConfig.imageBaseUrl}/images/${(form['Cab']?.toString().trim().isNotEmpty == true) ? form['Cab'].toString().trim() : 'HO-'}/map/${Uri.encodeComponent(form['Nomor'])}-acc.jpg',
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
                    if (!isDivisi3 &&
                        (form['NomorPO']?.toString().isEmpty ?? true))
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
                InkWell(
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
                const SizedBox(height: 12),
                if (poImageBytes != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      poImageBytes,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else if (isEdit &&
                    form['Nomor']?.toString().isNotEmpty == true) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      '${ApiConfig.imageBaseUrl}/images/${(form['Cab']?.toString().trim().isNotEmpty == true) ? form['Cab'].toString().trim() : 'HO-'}/map/${Uri.encodeComponent(form['Nomor'])}-po.jpg',
                      height: 120,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(widget.onPickPoFile),
                    icon: const Icon(Icons.attach_file, size: 16),
                    label: Text(
                      poImageName != null
                          ? 'Ganti Lampiran PO ($poImageName)'
                          : 'Upload Foto PO',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 3: BREAKDOWN UKURAN ──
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
                    Text(
                      'Total Qty Size: $totalQtySize',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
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
                  Table(
                    border: TableBorder.all(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    columnWidths: const {
                      0: FlexColumnWidth(1.2),
                      1: FlexColumnWidth(1.5),
                      2: FlexColumnWidth(1.5),
                      3: FlexColumnWidth(1.5),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: Colors.grey.shade100),
                        children: const [
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Size',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Qty',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Lebar',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8),
                            child: Text(
                              'Panjang',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      ...visibleSizes.map((s) {
                        return TableRow(
                          key: ValueKey('size_row_${s.size}'),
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
                                key: ValueKey('size_qty_${s.size}'),
                                initialValue: s.qty > 0 ? s.qty.toString() : '',
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                style: const TextStyle(fontSize: 12),
                                onChanged: (val) {
                                  if (!_isSizeExpanded) {
                                    _pinnedSizes.add(s.size);
                                  }
                                  s.qty = int.tryParse(val) ?? 0;
                                  onStateChange();
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: TextFormField(
                                key: ValueKey('size_lb_${s.size}'),
                                initialValue: s.lb > 0 ? s.lb.toString() : '',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                style: const TextStyle(fontSize: 12),
                                onChanged: (val) {
                                  if (!_isSizeExpanded) {
                                    _pinnedSizes.add(s.size);
                                  }
                                  s.lb = double.tryParse(val) ?? 0.0;
                                  onStateChange();
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: TextFormField(
                                key: ValueKey('size_pb_${s.size}'),
                                initialValue: s.pb > 0 ? s.pb.toString() : '',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                style: const TextStyle(fontSize: 12),
                                onChanged: (val) {
                                  if (!_isSizeExpanded) {
                                    _pinnedSizes.add(s.size);
                                  }
                                  s.pb = double.tryParse(val) ?? 0.0;
                                  onStateChange();
                                },
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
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
                        'Tidak ada master komponen khusus.',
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
                        key: ValueKey('komponen_${k.kode}'),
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
                              key: ValueKey('komponen_ket_${k.kode}'),
                              initialValue: k.ket,
                              decoration: InputDecoration(
                                hintText: k.pakai
                                    ? 'Keterangan wajib diisi *'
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
