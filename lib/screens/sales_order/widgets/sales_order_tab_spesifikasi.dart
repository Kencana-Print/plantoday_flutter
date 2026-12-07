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

String _formatRibuan(num value) {
  return NumberFormat('#,###', 'id_ID').format(value.toInt());
}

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
    final formatted = _formatRibuan(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

const _thousandsSeparatorInputFormatter = _ThousandsSeparatorInputFormatter();

class SalesOrderTabSpesifikasi extends StatelessWidget {
  final Map<String, dynamic> form;
  final bool isEdit;
  final int formVersion;
  final Set<String> invalidFields;
  final List<Map<String, String>> divisiList;
  final List<Map<String, String>> joList;
  final List<Map<String, String>> pabrikList;
  final List<String> kepentinganList;
  final MapSpkInformasi spkInfo;
  final bool isMapLocked;
  final bool isSjMemoLocked;
  final VoidCallback onSelectPerusahaan;
  final VoidCallback onSelectSales;
  final bool
  isSalesLocked; // jika false (bukan manager) maka field diblokir/disable
  final VoidCallback onSelectMemoMap;
  final VoidCallback onSelectSjMemo;
  final VoidCallback onSelectRepeatSo;
  final VoidCallback onSelectPenawaran;
  final VoidCallback onSelectInvDc;
  final ValueChanged<String>? onValidateInvDc;
  final Function(String key, dynamic value) onChange;
  final Future<Map<String, dynamic>?> Function()? getDatelineRange;

  const SalesOrderTabSpesifikasi({
    super.key,
    required this.form,
    required this.isEdit,
    required this.formVersion,
    this.invalidFields = const {},
    required this.divisiList,
    required this.joList,
    required this.pabrikList,
    this.kepentinganList = LookupRepository.defaultKepentinganSpk,
    this.spkInfo = const MapSpkInformasi(),
    this.isMapLocked = false,
    this.isSjMemoLocked = false,
    required this.onSelectPerusahaan,
    required this.onSelectSales,
    required this.isSalesLocked,
    required this.onSelectMemoMap,
    required this.onSelectSjMemo,
    required this.onSelectRepeatSo,
    required this.onSelectPenawaran,
    required this.onSelectInvDc,
    this.onValidateInvDc,
    required this.onChange,
    this.getDatelineRange,
  });

  Future<void> _selectDate(
    BuildContext context,
    String key,
    String currentVal,
  ) async {
    final now = DateTime.now();
    DateTime initial = DateTime.tryParse(currentVal) ?? now;
    DateTime firstDate = DateTime(2020);
    DateTime lastDate = DateTime(2035);

    if (key == 'Dateline' && getDatelineRange != null) {
      final limits = await getDatelineRange!();
      if (limits != null && limits['isKebal'] != true) {
        final minHari = (limits['minHari'] as num?)?.toInt();
        final maxHari = (limits['maxHari'] as num?)?.toInt();
        final tglSpkStr = form['Tanggal']?.toString().trim() ?? '';
        final tglSpk = tglSpkStr.length >= 10
            ? DateTime.tryParse(tglSpkStr.substring(0, 10))
            : null;
        if (tglSpk != null) {
          if (minHari != null) {
            firstDate = DateTime(
              tglSpk.year,
              tglSpk.month,
              tglSpk.day + minHari,
            );
          }
          if (maxHari != null) {
            lastDate = DateTime(
              tglSpk.year,
              tglSpk.month,
              tglSpk.day + maxHari,
            );
          }
        }
      }
    }

    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;

    if (!context.mounted) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      final formatted = DateFormat('yyyy-MM-dd').format(picked);
      onChange(key, formatted);
    }
  }

  String _formatDateDisplay(String? raw) {
    final val = raw?.trim() ?? '';
    if (val.isEmpty || val.startsWith('0000')) return '';
    final parsed = DateTime.tryParse(
      val.length >= 10 ? val.substring(0, 10) : val,
    );
    if (parsed == null) return val;
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final divisi = form['Divisi']?.toString() ?? '1';
    final isDivisiSpanduk = divisi.startsWith('1');
    final isDivisi3 = divisi.startsWith('3');
    final isDivisi4 = divisi.startsWith('4');
    final isDivisi5 = divisi.startsWith('5');
    final isDivisiSatuAtauLima = isDivisiSpanduk || isDivisi5;

    final joKode = form['JoKode']?.toString().toUpperCase().trim() ?? '';
    final jenisOrderUpper =
        form['JenisOrder']?.toString().toUpperCase().trim() ?? '';
    final isJoBebasUkuran =
        joKode == 'CM' ||
        (joKode == 'LL' && !isDivisi3) ||
        jenisOrderUpper.contains('CELEMEK');
    final kategoriUkuran = joKode == 'CL'
        ? 'BAWAHAN'
        : (joKode == 'WP' ? 'WEARPACK' : 'ATASAN');
    const joNonBahanOtomatis = ['BR', 'DP', 'KS', 'PL', 'SB', 'SD', 'TG', 'PM'];
    final isBahanOtomatis = isDivisi3 && joNonBahanOtomatis.contains(joKode);
    final hasMkb =
        isEdit && (form['mkb']?.toString().trim().isNotEmpty ?? false);
    final isBahanLocked = isBahanOtomatis || hasMkb;
    final tipeVal = form['Tipe']?.toString() ?? '';

    return SingleChildScrollView(
      key: ValueKey('so_tab_spec_$formVersion'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── SEKSI 1: KLASIFIKASI ──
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
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            const [
                              '',
                              'Premium',
                              'Medium',
                              'Reguler',
                            ].contains(tipeVal)
                            ? tipeVal
                            : '',
                        decoration: applyInvalidDecoration(
                          InputDecoration(
                            labelText: isDivisi4 ? 'Tipe SO *' : 'Tipe SO',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: const OutlineInputBorder(),
                          ),
                          invalidFields.contains('Tipe'),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: '',
                            child: Text(
                              'Standar',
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
                          DropdownMenuItem(
                            value: 'Reguler',
                            child: Text(
                              'Reguler',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                        onChanged: (val) => onChange('Tipe', val ?? ''),
                      ),
                    ),
                    if (isDivisi3) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: (form['BahanPakai']?.toString() == 'N')
                              ? 'N'
                              : 'Y',
                          decoration: InputDecoration(
                            labelText: isBahanLocked
                                ? 'Pakai Bahan (Terkunci)'
                                : 'Pakai Bahan',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: const OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Y',
                              child: Text(
                                'Y (Perlu MKB)',
                                style: TextStyle(fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'N',
                              child: Text(
                                'N (Non Bahan)',
                                style: TextStyle(fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: isBahanLocked
                              ? null
                              : (val) => onChange('BahanPakai', val ?? 'Y'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(
                          context,
                          'Tanggal',
                          form['Tanggal']?.toString() ?? '',
                        ),
                        child: InputDecorator(
                          isEmpty: (form['Tanggal']?.toString() ?? '').isEmpty,
                          decoration: InputDecoration(
                            labelText: 'Tanggal *',
                            errorText: invalidFields.contains('Tanggal')
                                ? 'Wajib diisi'
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: const OutlineInputBorder(),
                            suffixIcon: const Icon(
                              Icons.calendar_today,
                              size: 18,
                            ),
                          ),
                          child: Text(
                            form['Tanggal']?.toString() ?? '',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(
                          context,
                          'Dateline',
                          form['Dateline']?.toString() ?? '',
                        ),
                        child: InputDecorator(
                          isEmpty: (form['Dateline']?.toString() ?? '').isEmpty,
                          decoration: InputDecoration(
                            labelText: 'Dateline *',
                            errorText: invalidFields.contains('Dateline')
                                ? 'Wajib diisi'
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: const OutlineInputBorder(),
                            suffixIcon: const Icon(Icons.event, size: 18),
                          ),
                          child: Text(
                            form['Dateline']?.toString() ?? '',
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

          // ── SEKSI 2: ENTITAS & RELASI ORDER ──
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
                _LangkahReferensi(
                  nomor: 1,
                  judul: 'Pesanan ulang (opsional)',
                  terisi: (form['Repeat']?.toString().isNotEmpty ?? false),
                ),
                ReferencePickerField(
                  label: 'Repeat SO',
                  value: form['Repeat']?.toString() ?? '',
                  placeholder: 'Pilih Repeat SO...',
                  onTap: onSelectRepeatSo,
                  onClear: () => onChange('Repeat', ''),
                ),
                const _PanahLangkah(),
                _LangkahReferensi(
                  nomor: 2,
                  judul: const ['BU', 'WP', 'JS', 'JK'].contains(joKode)
                      ? 'MAP atau SJ Memo (wajib salah satu)'
                      : 'MAP atau SJ Memo',
                  terisi:
                      (form['Memo']?.toString().isNotEmpty ?? false) ||
                      (form['NomorMemo']?.toString().isNotEmpty ?? false),
                ),
                ReferencePickerField(
                  label: 'No. MAP',
                  value:
                      isMapLocked &&
                          (form['Memo']?.toString().isNotEmpty == true)
                      ? '${form['Memo']} (auto)'
                      : (form['Memo']?.toString() ?? ''),
                  placeholder: 'Pilih No. MAP...',
                  isLocked: isMapLocked,
                  onTap: onSelectMemoMap,
                  onClear: () => onChange('Memo', ''),
                ),
                const SizedBox(height: 12),
                ReferencePickerField(
                  label: 'SJ Memo',
                  value:
                      isSjMemoLocked &&
                          (form['NomorMemo']?.toString().isNotEmpty == true)
                      ? '${form['NomorMemo']} (auto)'
                      : (form['NomorMemo']?.toString() ?? ''),
                  placeholder: 'Pilih SJ Memo...',
                  isLocked: isSjMemoLocked,
                  onTap: onSelectSjMemo,
                  onClear: () => onChange('NomorMemo', ''),
                ),
                if (form['Memo']?.toString().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final isMapAcc =
                          form['MapAccCustomer']?.toString() == 'Y';
                      final accTgl = _formatDateDisplay(
                        form['MapAccTanggal']?.toString(),
                      );
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isMapAcc
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isMapAcc
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFFFECACA),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isMapAcc
                                  ? Icons.check_circle_outline
                                  : Icons.warning_amber_rounded,
                              size: 15,
                              color: isMapAcc
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB91C1C),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isMapAcc
                                    ? (accTgl.isNotEmpty
                                          ? 'Customer sudah setuju ($accTgl)'
                                          : 'Customer sudah setuju')
                                    : 'MAP ini belum ada persetujuan customer',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isMapAcc
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFB91C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                const _PanahLangkah(),
                _LangkahReferensi(
                  nomor: 3,
                  judul: 'Penawaran',
                  terisi: (form['NoPenawaran']?.toString().isNotEmpty ?? false),
                ),
                ReferencePickerField(
                  label: 'No. Penawaran',
                  value: form['NoPenawaran']?.toString().isNotEmpty == true
                      ? (form['PenawaranId']?.toString().isNotEmpty == true
                            ? '${form['NoPenawaran']} (ID: ${form['PenawaranId']})'
                            : form['NoPenawaran'].toString())
                      : '',
                  placeholder: 'Pilih No. Penawaran...',
                  onTap: onSelectPenawaran,
                  onClear: () {
                    onChange('NoPenawaran', '');
                    onChange('PenawaranId', '');
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Ambil stok dari Gudang DC (Opsional)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                          if (!isDivisi3 &&
                              ((form['JmlInvDc'] as num?)?.toInt() ?? 0) > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Qty DC: ${NumberFormat('#,###', 'id_ID').format((form['JmlInvDc'] as num).toInt())}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0369A1),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: ValueKey('so_invdc_$formVersion'),
                        initialValue: form['InvDc']?.toString() ?? '',
                        decoration: InputDecoration(
                          labelText: isDivisi3
                              ? 'No. SO DTF / SO'
                              : 'No. Invoice DC',
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: const OutlineInputBorder(),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (form['InvDc']?.toString().isNotEmpty == true)
                                IconButton(
                                  icon: const Icon(Icons.close, size: 16),
                                  tooltip: 'Kosongkan',
                                  onPressed: () {
                                    onChange('InvDc', '');
                                    onChange('JmlInvDc', 0);
                                  },
                                ),
                              IconButton(
                                icon: const Icon(Icons.search, size: 18),
                                tooltip: isDivisi3
                                    ? 'Cari SO Kaosan'
                                    : 'Cari Invoice DC',
                                onPressed: onSelectInvDc,
                              ),
                            ],
                          ),
                        ),
                        onChanged: (val) => onChange('InvDc', val),
                        onFieldSubmitted: (val) {
                          if (onValidateInvDc != null &&
                              val.trim().isNotEmpty) {
                            onValidateInvDc!(val.trim());
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
                    decoration: applyInvalidDecoration(
                      InputDecoration(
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
                      invalidFields.contains('CustKode'),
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
                InkWell(
                  onTap: isSalesLocked ? null : onSelectSales,
                  child: InputDecorator(
                    decoration: applyInvalidDecoration(
                      const InputDecoration(
                        labelText: 'Sales *',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.badge, size: 18),
                      ),
                      invalidFields.contains('SalesKode'),
                    ),
                    child: Text(
                      form['SalesNama']?.toString().isNotEmpty == true
                          ? '${form['SalesKode']} - ${form['SalesNama']}'
                          : 'Pilih Sales...',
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
                TextFormField(
                  initialValue: (form['Jumlah']?.toString() ?? '1'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: applyInvalidDecoration(
                    const InputDecoration(
                      labelText: 'Jumlah *',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    invalidFields.contains('Jumlah'),
                  ),
                  onChanged: (val) =>
                      onChange('Jumlah', int.tryParse(val) ?? 1),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SpkInfoInputField(
                        labelText: (isDivisiSpanduk || isDivisi5)
                            ? 'Panjang (m) *'
                            : 'Panjang (m)',
                        value: (form['Panjang'] ?? 0).toString(),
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
                        labelText: (isDivisiSpanduk || isDivisi5)
                            ? 'Lebar (m) *'
                            : 'Lebar (m)',
                        value: (form['Lebar'] ?? 0).toString(),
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
                    if (!isDivisiSpanduk) ...[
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
                  ],
                ),
                if (isDivisi3 && !isJoBebasUkuran) ...[
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final stdVal =
                          (form['StandarUkuran']?.toString() == 'KLIEN')
                          ? 'KLIEN'
                          : 'KENCANA';
                      final varianItems = isDivisi3
                          ? const [
                              MapEntry('KAOSAN', 'Kaos Polos (Kaosan)'),
                              MapEntry('ANAK', 'Kaos Anak'),
                              MapEntry('TUNIK', 'Tunik'),
                              MapEntry('POLO', 'Polo Lacos CVC'),
                            ]
                          : (kategoriUkuran == 'BAWAHAN'
                                ? const [MapEntry('STANDAR', 'Standar Celana')]
                                : const [
                                    MapEntry(
                                      'LENGAN_PENDEK',
                                      'Standar (L.Pendek)',
                                    ),
                                    MapEntry(
                                      'LENGAN_PANJANG',
                                      'Kaos L.Panjang',
                                    ),
                                    MapEntry('RAGLAN_LP', 'Raglan L.Panjang'),
                                    MapEntry('KEMEJA_WANITA', 'Kemeja Wanita'),
                                    MapEntry('KEMEJA_PRIA', 'Kemeja Pria'),
                                  ]);
                      final currentVarian =
                          form['VarianUkuran']?.toString() ?? '';
                      final safeVarian =
                          varianItems.any((e) => e.key == currentVarian)
                          ? currentVarian
                          : varianItems.first.key;
                      return Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: stdVal,
                              decoration: const InputDecoration(
                                labelText: 'Standar Ukuran',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'KENCANA',
                                  child: Text(
                                    isDivisi3 ? 'Std. Kaosan' : 'Std. Kencana',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                                const DropdownMenuItem(
                                  value: 'KLIEN',
                                  child: Text(
                                    'Std. Klien',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                              onChanged: (val) =>
                                  onChange('StandarUkuran', val ?? 'KENCANA'),
                            ),
                          ),
                          if (stdVal == 'KENCANA') ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: safeVarian,
                                decoration: const InputDecoration(
                                  labelText: 'Varian Ukuran',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                                items: varianItems
                                    .map(
                                      (e) => DropdownMenuItem<String>(
                                        value: e.key,
                                        child: Text(
                                          e.value,
                                          style: const TextStyle(fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) => onChange(
                                  'VarianUkuran',
                                  val ?? varianItems.first.key,
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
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
                if (!isDivisiSpanduk) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: form['WarnaBadan']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: 'Warna Badan',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) => onChange('WarnaBadan', val),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: form['WarnaLengan']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: 'Warna Lengan',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) => onChange('WarnaLengan', val),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: form['WarnaLain']?.toString() ?? '',
                          decoration: const InputDecoration(
                            labelText: 'Warna Lain2',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) => onChange('WarnaLain', val),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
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
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: pabrikList.any((p) => p['kode'] == form['Cab'])
                      ? form['Cab']
                      : null,
                  decoration: applyInvalidDecoration(
                    const InputDecoration(
                      labelText: 'Workshop *',
                      helperText: 'Workshop pengerjaan (SPK)',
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
                    final label = nama.isNotEmpty ? '$kode - $nama' : kode;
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
                Builder(
                  builder: (context) {
                    final isInvoiced =
                        form['IsInvoiced'] == 1 || form['IsInvoiced'] == true;
                    final hasApprovedInvoice =
                        form['HasApprovedInvoice'] == true ||
                        form['HasApprovedInvoice'] == 1;
                    final isHargaLocked =
                        isEdit && isInvoiced && !hasApprovedInvoice;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isHargaLocked)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.lock_rounded,
                                  size: 16,
                                  color: Color(0xFFDC2626),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Harga terkunci karena SO sudah diinvoice. Ajukan perubahan data (invoice) lewat MANKSI untuk membuka kunci.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                key: ValueKey(
                                  'so_harga_${form['Nomor']}_$isHargaLocked',
                                ),
                                initialValue: _formatRibuan(
                                  (form['Harga'] as num?)?.toInt() ?? 0,
                                ),
                                enabled: !isHargaLocked,
                                readOnly: isHargaLocked,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  _thousandsSeparatorInputFormatter,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Harga Jual *',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: const OutlineInputBorder(),
                                  prefixText: 'Rp ',
                                  fillColor: isHargaLocked
                                      ? const Color(0xFFF1F5F9)
                                      : null,
                                  filled: isHargaLocked,
                                  suffixIcon: isHargaLocked
                                      ? const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 18,
                                          color: Color(0xFF94A3B8),
                                        )
                                      : null,
                                ),
                                onChanged: (val) => onChange(
                                  'Harga',
                                  double.tryParse(
                                        val.replaceAll(RegExp(r'[^0-9]'), ''),
                                      ) ??
                                      0.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                key: ValueKey(
                                  'so_hargariil_${form['Nomor']}_$isHargaLocked',
                                ),
                                initialValue: _formatRibuan(
                                  (form['HargaRiil'] as num?)?.toInt() ?? 0,
                                ),
                                enabled: !isHargaLocked,
                                readOnly: isHargaLocked,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  _thousandsSeparatorInputFormatter,
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Harga Riil',
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: const OutlineInputBorder(),
                                  prefixText: 'Rp ',
                                  fillColor: isHargaLocked
                                      ? const Color(0xFFF1F5F9)
                                      : null,
                                  filled: isHargaLocked,
                                  suffixIcon: isHargaLocked
                                      ? const Icon(
                                          Icons.lock_outline_rounded,
                                          size: 18,
                                          color: Color(0xFF94A3B8),
                                        )
                                      : null,
                                ),
                                onChanged: (val) => onChange(
                                  'HargaRiil',
                                  double.tryParse(
                                        val.replaceAll(RegExp(r'[^0-9]'), ''),
                                      ) ??
                                      0.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── SEKSI 5: KETERANGAN ──
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '5. Keterangan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.primary,
                  ),
                ),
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

class _LangkahReferensi extends StatelessWidget {
  final int nomor;
  final String judul;
  final bool terisi;

  const _LangkahReferensi({
    required this.nomor,
    required this.judul,
    required this.terisi,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: terisi
                ? const Color(0xFF15803D)
                : AppColors.primary,
            child: terisi
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '$nomor',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              judul,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanahLangkah extends StatelessWidget {
  const _PanahLangkah();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Icon(
          Icons.arrow_downward_rounded,
          size: 18,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }
}
