import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/map_model.dart';
import '../../../repositories/lookup_repository.dart';
import '../../../widgets/customer_picker_modal.dart';
import '../../../widgets/form_flow_helper.dart';
import '../../../widgets/reference_picker_field.dart';
import '../../../widgets/spk_info_input_field.dart';
import '../../../widgets/ui/app_card.dart';

class _ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const _ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final number = int.tryParse(digits);
    if (number == null) return oldValue;
    final formatted = NumberFormat('#,###', 'id_ID').format(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class MapTabSpesifikasi extends StatelessWidget {
  final Map<String, dynamic> form;
  final bool isEdit;
  final int formVersion;
  final Set<String> invalidFields;
  final List<Map<String, String>> divisiList;
  final List<Map<String, String>> joList;
  final List<Map<String, String>> pabrikList;
  final List<String> kepentinganList;
  final MapSpkInformasi spkInfo;
  final VoidCallback onSelectPerusahaan;
  final VoidCallback onSelectSales;
  final VoidCallback onSelectReferensiMap;
  final VoidCallback onSelectMintaHarga;
  final VoidCallback onSelectPenawaran;
  final VoidCallback onClearPenawaran;
  final Function(String key, dynamic value) onChange;

  const MapTabSpesifikasi({
    super.key,
    required this.form,
    required this.isEdit,
    this.formVersion = 0,
    this.invalidFields = const {},
    required this.divisiList,
    required this.joList,
    required this.pabrikList,
    this.kepentinganList = LookupRepository.defaultKepentinganSpk,
    required this.spkInfo,
    required this.onSelectPerusahaan,
    required this.onSelectSales,
    required this.onSelectReferensiMap,
    required this.onSelectMintaHarga,
    required this.onSelectPenawaran,
    required this.onClearPenawaran,
    required this.onChange,
  });

  Future<void> _selectDate(
    BuildContext context,
    String key,
    String currentVal, {
    DateTime? minDate,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = minDate ?? DateTime(2020);
    DateTime initial = DateTime.tryParse(currentVal) ?? today;
    if (initial.isBefore(firstDate)) {
      initial = firstDate;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      final formatted = DateFormat('yyyy-MM-dd').format(picked);
      onChange(key, formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final divisi = form['Divisi']?.toString() ?? '1';
    final isDivisi3 = divisi.startsWith('3');
    final isDivisi4 = divisi.startsWith('4');
    final isDivisiSpanduk = divisi.startsWith('1');
    final isDivisi5 = divisi.startsWith('5');
    final isDivisiSatuAtauLima = isDivisiSpanduk || isDivisi5;
    final tipeSpkVal = form['TipeSpk']?.toString() ?? '';
    final rencanaSizeVal = form['RencanaSize']?.toString() ?? '';

    return SingleChildScrollView(
      key: ValueKey('map_tab_spec_$formVersion'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── SEKSI 1: IDENTITAS & KLASIFIKASI ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Klasifikasi',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Divisi
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: divisiList.any((d) => d['kode'] == divisi)
                            ? divisi
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Divisi *',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        items: divisiList.map((d) {
                          return DropdownMenuItem<String>(
                            value: d['kode'],
                            child: Text(
                              '${d['kode']} - ${d['nama']}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) onChange('Divisi', val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Kepentingan
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final baseOptions = kepentinganList.isNotEmpty
                              ? kepentinganList
                              : LookupRepository.defaultKepentinganSpk;
                          final currentKepentingan =
                              LookupRepository.normalizeKepentingan(
                                form['StatusKerja']?.toString(),
                              );
                          final options = [
                            ...baseOptions,
                            if (!baseOptions.contains(currentKepentingan))
                              currentKepentingan,
                          ];
                          return DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: currentKepentingan,
                            decoration: const InputDecoration(
                              labelText: 'Kepentingan',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(),
                            ),
                            items: options
                                .map(
                                  (val) => DropdownMenuItem<String>(
                                    value: val,
                                    child: Text(
                                      val,
                                      style: const TextStyle(fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                onChange('StatusKerja', val ?? 'STANDART'),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Tipe Memo (Divisi 3 & 4 wajib)
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            const ['', 'Premium', 'Medium'].contains(tipeSpkVal)
                            ? tipeSpkVal
                            : '',
                        decoration: applyInvalidDecoration(
                          InputDecoration(
                            labelText: isDivisi3 || isDivisi4
                                ? 'Tipe Memo *'
                                : 'Tipe Memo',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: const OutlineInputBorder(),
                          ),
                          invalidFields.contains('TipeSpk'),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '',
                            child: Text(
                              'Pilih Tipe',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Premium',
                            child: Text(
                              'Premium',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Medium',
                            child: Text(
                              'Medium',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                        onChanged: (val) => onChange('TipeSpk', val ?? ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Rencana Size (Wajib Divisi 4)
                    if (isDivisi4)
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue:
                              const [
                                '',
                                'BRAKEDOWN SIZE',
                                'ALLSIZE',
                              ].contains(rencanaSizeVal)
                              ? rencanaSizeVal
                              : '',
                          decoration: applyInvalidDecoration(
                            const InputDecoration(
                              labelText: 'Rencana Size *',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(),
                            ),
                            invalidFields.contains('RencanaSize'),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                'Pilih Rencana Size',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'BRAKEDOWN SIZE',
                              child: Text(
                                'BRAKEDOWN SIZE',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'ALLSIZE',
                              child: Text(
                                'ALLSIZE',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              onChange('RencanaSize', val ?? ''),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Tanggal Memo (selalu terkunci ke hari ini)
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tanggal *',
                          filled: true,
                          fillColor: Color(0xFFF1F5F9),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: Colors.grey,
                          ),
                        ),
                        child: Text(
                          form['Tanggal']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Dateline (minimal hari ini)
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          final now = DateTime.now();
                          _selectDate(
                            context,
                            'DateLine',
                            form['DateLine']?.toString() ?? '',
                            minDate: DateTime(now.year, now.month, now.day),
                          );
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Dateline *',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                            suffixIcon: Icon(Icons.event, size: 18),
                          ),
                          child: Text(
                            form['DateLine']?.toString() ?? '-',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 2: PERUSAHAAN, CUSTOMER & SALES ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '2. Entitas & Relasi Order',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ReferencePickerField(
                  label: 'Ref MAP Lama (Opsional)',
                  value: form['Referensi']?.toString() ?? '',
                  placeholder: 'Pilih Ref MAP Lama...',
                  onTap: onSelectReferensiMap,
                  onClear: () => onChange('Referensi', ''),
                ),
                const SizedBox(height: 12),
                ReferencePickerField(
                  label: 'Surat Penawaran (Opsional)',
                  value: form['Penawaran']?.toString().isNotEmpty == true
                      ? (form['PenawaranId']?.toString().isNotEmpty == true
                            ? '${form['Penawaran']} (ID: ${form['PenawaranId']})'
                            : form['Penawaran'].toString())
                      : '',
                  placeholder: 'Pilih Surat Penawaran...',
                  onTap: onSelectPenawaran,
                  onClear: onClearPenawaran,
                ),
                const SizedBox(height: 12),
                // Referensi (Minta Harga / MAP Lama / Penawaran)
                ReferencePickerField(
                  label: 'No. Minta Harga (MH)',
                  value: form['MintaHarga']?.toString() ?? '',
                  placeholder: 'Pilih No. Minta Harga...',
                  onTap: onSelectMintaHarga,
                  onClear: () => onChange('MintaHarga', ''),
                ),
                // Perusahaan Picker
                InkWell(
                  onTap: onSelectPerusahaan,
                  child: InputDecorator(
                    decoration: applyInvalidDecoration(
                      const InputDecoration(
                        labelText: 'Perusahaan *',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.business, size: 18),
                      ),
                      invalidFields.contains('PerushKode'),
                    ),
                    child: Text(
                      form['NamaPerusahaan']?.toString().isNotEmpty == true
                          ? '${form['PerushKode']} - ${form['NamaPerusahaan']}'
                          : 'Pilih Perusahaan...',
                      style: TextStyle(
                        fontSize: 13,
                        color: form['PerushKode']?.toString().isNotEmpty == true
                            ? Colors.black87
                            : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Customer Picker
                InkWell(
                  onTap: () async {
                    final c = await showCustomerPickerModal(
                      context,
                      useErpLookup: true,
                    );
                    if (c != null) {
                      onChange('CustKode', c.kode);
                      onChange('CustNama', c.nama);
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Customer *',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: const OutlineInputBorder(),
                      suffixIcon:
                          (form['CustKode']?.toString().isNotEmpty == true ||
                              form['CustNama']?.toString().isNotEmpty == true)
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Hapus Customer',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    onChange('CustKode', '');
                                    onChange('CustNama', '');
                                  },
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(right: 12),
                                  child: Icon(Icons.person_search, size: 18),
                                ),
                              ],
                            )
                          : const Icon(Icons.person_search, size: 18),
                    ),
                    child: Text(
                      form['CustNama']?.toString().isNotEmpty == true
                          ? '${form['CustKode']} - ${form['CustNama']}'
                          : 'Pilih Customer...',
                      style: TextStyle(
                        fontSize: 13,
                        color: form['CustKode']?.toString().isNotEmpty == true
                            ? Colors.black87
                            : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Sales Picker
                InkWell(
                  onTap: onSelectSales,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Salesman',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.badge, size: 18),
                    ),
                    child: Text(
                      form['SalesNama']?.toString().isNotEmpty == true
                          ? '${form['SalesKode']} - ${form['SalesNama']}'
                          : 'Pilih Salesman...',
                      style: TextStyle(
                        fontSize: 13,
                        color: form['SalesKode']?.toString().isNotEmpty == true
                            ? Colors.black87
                            : Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Jenis Order
                DropdownButtonFormField<String>(
                  initialValue: joList.any((j) => j['kode'] == form['JoKode'])
                      ? form['JoKode']
                      : null,
                  decoration: applyInvalidDecoration(
                    const InputDecoration(
                      labelText: 'Jenis Order *',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    invalidFields.contains('JoKode'),
                  ),
                  items: joList.map((j) {
                    return DropdownMenuItem<String>(
                      value: j['kode'],
                      child: Text(
                        '${j['kode']} - ${j['nama']}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      onChange('JoKode', val);
                      final found = joList.firstWhere(
                        (element) => element['kode'] == val,
                        orElse: () => {},
                      );
                      if (found.isNotEmpty) {
                        onChange('JenisOrder', found['nama']);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 3: SPESIFIKASI PEKERJAAN ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '3. Spesifikasi Pekerjaan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: form['Nama']?.toString() ?? '',
                  decoration: applyInvalidDecoration(
                    const InputDecoration(
                      labelText: 'Nama Pekerjaan *',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    invalidFields.contains('Nama'),
                  ),
                  onChanged: (val) => onChange('Nama', val),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: form['Jumlah']?.toString() ?? '0',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Sampel *',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) =>
                            onChange('Jumlah', int.tryParse(val) ?? 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: form['RencanaOrder']?.toString() ?? '0',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Rencana Order',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) =>
                            onChange('RencanaOrder', int.tryParse(val) ?? 0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Dimensi
                Row(
                  children: [
                    Expanded(
                      child: SpkInfoInputField(
                        labelText: isDivisi5 ? 'Panjang (m) *' : 'Panjang (m)',
                        value: form['Panjang']?.toString() ?? '0',
                        options: isDivisiSatuAtauLima
                            ? spkInfo.panjang
                            : const [],
                        isInvalid: invalidFields.contains('Panjang'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (val) =>
                            onChange('Panjang', double.tryParse(val) ?? 0.0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SpkInfoInputField(
                        labelText: isDivisi5 ? 'Lebar (m) *' : 'Lebar (m)',
                        value: form['Lebar']?.toString() ?? '0',
                        options: isDivisiSatuAtauLima
                            ? spkInfo.lebar
                            : const [],
                        isInvalid: invalidFields.contains('Lebar'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (val) =>
                            onChange('Lebar', double.tryParse(val) ?? 0.0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: form['Ukuran']?.toString() ?? '',
                        decoration: const InputDecoration(
                          labelText: 'Ket. Ukuran',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) => onChange('Ukuran', val),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Material Bahan, Gramasi, Finishing
                Row(
                  children: [
                    Expanded(
                      child: SpkInfoInputField(
                        labelText: 'Bahan / Kain',
                        value: form['Kain']?.toString() ?? '',
                        options: isDivisiSatuAtauLima
                            ? spkInfo.bahan
                            : const [],
                        onChanged: (val) => onChange('Kain', val),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!isDivisiSpanduk)
                      Expanded(
                        child: SpkInfoInputField(
                          labelText: 'Gramasi',
                          value: form['Gramasi']?.toString() ?? '',
                          options: isDivisiSatuAtauLima
                              ? spkInfo.gramasi
                              : const [],
                          onChanged: (val) => onChange('Gramasi', val),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SpkInfoInputField(
                  labelText: 'Finishing',
                  value: form['Finishing']?.toString() ?? '',
                  options: isDivisiSatuAtauLima ? spkInfo.finishing : const [],
                  onChanged: (val) => onChange('Finishing', val),
                ),
                const SizedBox(height: 12),
                // Checklist Proses
                if (!isDivisiSpanduk)
                  Wrap(
                    spacing: 12,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: form['Sablon'] == 'Y',
                            onChanged: (val) =>
                                onChange('Sablon', val == true ? 'Y' : 'N'),
                          ),
                          const Text('Sablon', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: form['Bordir'] == 'Y',
                            onChanged: (val) =>
                                onChange('Bordir', val == true ? 'Y' : 'N'),
                          ),
                          const Text('Bordir', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: form['Sublim'] == 'Y',
                            onChanged: (val) =>
                                onChange('Sublim', val == true ? 'Y' : 'N'),
                          ),
                          const Text('Sublim', style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                // Workshop
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            pabrikList.any((p) => p['kode'] == form['Cab'])
                            ? form['Cab']
                            : null,
                        decoration: applyInvalidDecoration(
                          const InputDecoration(
                            labelText: 'Workshop MAP *',
                            helperText: 'Workshop dokumen rencana (MAP)',
                            helperMaxLines: 2,
                            helperStyle: TextStyle(fontSize: 10.5),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          invalidFields.contains('Cab'),
                        ),
                        items: pabrikList.map((p) {
                          final kode = p['kode'] ?? '';
                          final nama = p['nama'] ?? '';
                          final label = nama.isNotEmpty
                              ? '$kode - $nama'
                              : kode;
                          return DropdownMenuItem<String>(
                            value: kode,
                            child: Text(
                              label,
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          onChange('Cab', val ?? '');
                          final found = pabrikList.firstWhere(
                            (p) => p['kode'] == val,
                            orElse: () => {},
                          );
                          onChange(
                            'Workshop',
                            found['nama']?.isNotEmpty == true
                                ? found['nama']!
                                : (val ?? ''),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            pabrikList.any((p) => p['kode'] == form['Cab2'])
                            ? form['Cab2']
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Workshop SPK',
                          helperText: 'Workshop pengerjaan (SPK)',
                          helperMaxLines: 2,
                          helperStyle: TextStyle(fontSize: 10.5),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        items: pabrikList.map((p) {
                          final kode = p['kode'] ?? '';
                          final nama = p['nama'] ?? '';
                          final label = nama.isNotEmpty
                              ? '$kode - $nama'
                              : kode;
                          return DropdownMenuItem<String>(
                            value: kode,
                            child: Text(
                              label,
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          onChange('Cab2', val ?? '');
                          final found = pabrikList.firstWhere(
                            (p) => p['kode'] == val,
                            orElse: () => {},
                          );
                          onChange(
                            'Workshop2',
                            found['nama']?.isNotEmpty == true
                                ? found['nama']!
                                : (val ?? ''),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 4: NILAI FINANSIAL & HARGA ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '4. Nilai Finansial & Harga',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: NumberFormat(
                          '#,###',
                          'id_ID',
                        ).format((form['HargaJual'] as num?)?.toInt() ?? 0),
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          _ThousandsSeparatorInputFormatter(),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Harga Jual (Rp)',
                          prefixText: 'Rp ',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
                          onChange('HargaJual', double.tryParse(digits) ?? 0.0);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        initialValue: NumberFormat(
                          '#,###',
                          'id_ID',
                        ).format((form['HargaRiil'] as num?)?.toInt() ?? 0),
                        keyboardType: TextInputType.number,
                        inputFormatters: const [
                          _ThousandsSeparatorInputFormatter(),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Harga Riil (Rp)',
                          prefixText: 'Rp ',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
                          onChange('HargaRiil', double.tryParse(digits) ?? 0.0);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 5: REVISI & KETERANGAN ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '5. Revisi',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: form['IsRevisi'] == 'Y',
                      onChanged: (val) =>
                          onChange('IsRevisi', val == true ? 'Y' : 'N'),
                    ),
                    const Text('Revisi', style: TextStyle(fontSize: 13)),
                  ],
                ),
                if (form['IsRevisi'] == 'Y') ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: form['RevisiNo']?.toString() ?? '1',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Revisi Ke *',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) =>
                              onChange('RevisiNo', int.tryParse(val) ?? 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: (form['TipeRevisi'] as int?) ?? 1,
                          decoration: const InputDecoration(
                            labelText: 'Tipe Revisi',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 0,
                              child: Text(
                                'External (Customer)',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 1,
                              child: Text(
                                'Internal (Produksi)',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                          onChanged: (val) => onChange('TipeRevisi', val ?? 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: form['RevisiNote']?.toString() ?? '',
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Revisi',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) => onChange('RevisiNote', val),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: form['Keterangan']?.toString() ?? '',
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) => onChange('Keterangan', val),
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
