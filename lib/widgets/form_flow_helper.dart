import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class FormCheckItem {
  final String fieldKey;
  final String label;
  final int tabIndex;

  const FormCheckItem({
    required this.fieldKey,
    required this.label,
    required this.tabIndex,
  });
}

List<FormCheckItem> getMapMissingFields(
  Map<String, dynamic> form, {
  required bool isEditMode,
  required bool wasApprovedOnLoad,
  required bool hasAccImage,
}) {
  final missing = <FormCheckItem>[];
  final divisi = form['Divisi']?.toString() ?? '1';
  final isDivisi3 = divisi.startsWith('3');
  final isDivisi4 = divisi.startsWith('4');
  final isDivisi5 = divisi.startsWith('5');

  if ((form['PerushKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'PerushKode', label: 'Perusahaan', tabIndex: 0));
  }
  if ((form['JoKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'JoKode', label: 'Jenis Order', tabIndex: 0));
  }
  if ((form['Nama']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'Nama', label: 'Nama Pekerjaan', tabIndex: 0));
  }
  if ((form['Cab']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'Cab', label: 'Workshop MAP', tabIndex: 0));
  }
  if (isDivisi4 && (form['RencanaSize']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'RencanaSize', label: 'Rencana Size', tabIndex: 0));
  }
  if ((isDivisi3 || isDivisi4) && (form['TipeSpk']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'TipeSpk', label: 'Tipe Memo', tabIndex: 0));
  }
  if (isDivisi5) {
    final p = (form['Panjang'] as num?)?.toDouble() ?? 0.0;
    final l = (form['Lebar'] as num?)?.toDouble() ?? 0.0;
    if (p <= 0) {
      missing.add(const FormCheckItem(fieldKey: 'Panjang', label: 'Panjang (m)', tabIndex: 0));
    }
    if (l <= 0) {
      missing.add(const FormCheckItem(fieldKey: 'Lebar', label: 'Lebar (m)', tabIndex: 0));
    }
  }

  if (!isDivisi3) {
    final isAcc = form['AccCustomer'] == 'Y';
    final accDateEmpty = form['AccTanggal']?.toString().trim().isEmpty ?? true;

    if (!isEditMode) {
      if (!isAcc) {
        missing.add(const FormCheckItem(fieldKey: 'AccCustomer', label: 'ACC Customer', tabIndex: 1));
      } else {
        if (accDateEmpty) {
          missing.add(const FormCheckItem(fieldKey: 'AccTanggal', label: 'Tanggal ACC', tabIndex: 1));
        }
        if (!hasAccImage) {
          missing.add(const FormCheckItem(fieldKey: 'AccImage', label: 'Bukti Screenshot ACC', tabIndex: 1));
        }
      }
    } else if (!wasApprovedOnLoad && isAcc) {
      if (accDateEmpty) {
        missing.add(const FormCheckItem(fieldKey: 'AccTanggal', label: 'Tanggal ACC', tabIndex: 1));
      }
      if (!hasAccImage) {
        missing.add(const FormCheckItem(fieldKey: 'AccImage', label: 'Bukti Screenshot ACC', tabIndex: 1));
      }
    }
  }

  return missing;
}

List<FormCheckItem> getSalesOrderMissingFields(
  Map<String, dynamic> form, {
  required bool isEditMode,
  required bool wasApprovedOnLoad,
  required bool hasAccImage,
  required int totalQtySize,
  required bool hasAlokasi,
  required int totalQtyAlokasi,
}) {
  final missing = <FormCheckItem>[];
  final divisiRaw = form['Divisi']?.toString() ?? '1';
  final divisiStr = divisiRaw.isNotEmpty ? divisiRaw.substring(0, 1) : '1';
  final isDivisi3 = divisiStr == '3';
  final isDivisi4 = divisiStr == '4';
  final qtyOrder = (form['Jumlah'] as num?)?.toInt() ?? 0;

  for (final key in ['Tanggal', 'Dateline']) {
    if (form[key]?.toString().trim().isEmpty ?? true) {
      missing.add(FormCheckItem(fieldKey: key, label: key, tabIndex: 0));
    }
  }
  if ((form['PerushKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'PerushKode', label: 'Perusahaan', tabIndex: 0));
  }
  if ((form['CustKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'CustKode', label: 'Customer', tabIndex: 0));
  }
  if ((form['SalesKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'SalesKode', label: 'Salesman', tabIndex: 0));
  }
  if ((form['JoKode']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'JoKode', label: 'Jenis Order', tabIndex: 0));
  }
  if ((form['Nama']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'Nama', label: 'Nama Pekerjaan', tabIndex: 0));
  }
  if ((form['Cab']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'Cab', label: 'Workshop', tabIndex: 0));
  }
  if (isDivisi4 && (form['Tipe']?.toString().trim().isEmpty ?? true)) {
    missing.add(const FormCheckItem(fieldKey: 'Tipe', label: 'Tipe SO', tabIndex: 0));
  }
  final joKode = form['JoKode']?.toString().toUpperCase() ?? '';
  const joWajibMap = ['BU', 'WP', 'JS', 'JK'];
  final hasMemo = form['Memo']?.toString().trim().isNotEmpty ?? false;
  final hasNomorMemo =
      form['NomorMemo']?.toString().trim().isNotEmpty ?? false;
  if (joWajibMap.contains(joKode) && !hasMemo && !hasNomorMemo) {
    missing.add(
      FormCheckItem(
        fieldKey: 'Memo',
        label: 'No. MAP / SJ Memo ($joKode)',
        tabIndex: 0,
      ),
    );
  }
  if (qtyOrder <= 0) {
    missing.add(const FormCheckItem(fieldKey: 'Jumlah', label: 'Jumlah Pesan', tabIndex: 0));
  }

  if (divisiStr == '1' || divisiStr == '5') {
    final p = (form['Panjang'] as num?)?.toDouble() ?? 0.0;
    final l = (form['Lebar'] as num?)?.toDouble() ?? 0.0;
    if (p <= 0) {
      missing.add(const FormCheckItem(fieldKey: 'Panjang', label: 'Panjang (m)', tabIndex: 0));
    }
    if (l <= 0) {
      missing.add(const FormCheckItem(fieldKey: 'Lebar', label: 'Lebar (m)', tabIndex: 0));
    }
  }

  const nonSizeJo = ['BR', 'SB', 'SD', 'PL', 'DP', 'TG', 'PM', 'LL', 'CM'];
  final jenisOrderUpper = form['JenisOrder']?.toString().toUpperCase() ?? '';
  if (isDivisi4 &&
      !nonSizeJo.contains(joKode) &&
      !jenisOrderUpper.contains('CELEMEK')) {
    if (totalQtySize == 0) {
      missing.add(const FormCheckItem(fieldKey: 'SizeQty', label: 'Qty Detail Size', tabIndex: 1));
    } else if (totalQtySize != qtyOrder) {
      missing.add(FormCheckItem(
        fieldKey: 'SizeQty',
        label: 'Total Size ($totalQtySize) != Qty SO ($qtyOrder)',
        tabIndex: 1,
      ));
    }
  }

  if (hasAlokasi && totalQtyAlokasi > 0 && totalQtyAlokasi != qtyOrder) {
    missing.add(FormCheckItem(
      fieldKey: 'AlokasiQty',
      label: 'Total Alokasi ($totalQtyAlokasi) != Qty SO ($qtyOrder)',
      tabIndex: 1,
    ));
  }

  if (!hasMemo && !isDivisi3) {
    final isAcc = form['AccCustomer'] == 'Y';
    if (!isAcc) {
      missing.add(const FormCheckItem(fieldKey: 'AccCustomer', label: 'ACC Customer', tabIndex: 1));
    } else {
      if (form['AccTanggal']?.toString().trim().isEmpty ?? true) {
        missing.add(const FormCheckItem(fieldKey: 'AccTanggal', label: 'Tanggal ACC', tabIndex: 1));
      }
      if ((!isEditMode || !wasApprovedOnLoad) && !hasAccImage) {
        missing.add(const FormCheckItem(fieldKey: 'AccImage', label: 'Bukti ACC Customer', tabIndex: 1));
      }
    }
  }

  return missing;
}

InputDecoration applyInvalidDecoration(
  InputDecoration base,
  bool isInvalid, {
  String? errorHint,
}) {
  if (!isInvalid) return base;
  return base.copyWith(
    errorText: errorHint ?? 'Wajib diisi',
    enabledBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Color(0xFFDC2626), width: 1.4),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Color(0xFFDC2626), width: 1.8),
    ),
  );
}

class FormStepTab extends StatelessWidget {
  final String label;
  final int missingCount;
  final bool isOptional;
  final bool hasOptionalValue;

  const FormStepTab({
    super.key,
    required this.label,
    this.missingCount = 0,
    this.isOptional = false,
    this.hasOptionalValue = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget? indicator;
    if (isOptional) {
      if (hasOptionalValue) {
        indicator = const Icon(
          Icons.check_circle_rounded,
          size: 14,
          color: Color(0xFF16A34A),
        );
      }
    } else if (missingCount == 0) {
      indicator = const Icon(
        Icons.check_circle_rounded,
        size: 14,
        color: Color(0xFF16A34A),
      );
    } else {
      indicator = Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '$missingCount',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFFB45309),
          ),
        ),
      );
    }

    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (indicator != null) ...[
            const SizedBox(width: 6),
            indicator,
          ],
        ],
      ),
    );
  }
}

class FormBottomActionBar extends StatelessWidget {
  final int currentTab;
  final int tabCount;
  final List<FormCheckItem> missingFields;
  final List<String> tabNames;
  final String saveLabel;
  final bool isSaving;
  final VoidCallback onSave;
  final ValueChanged<int> onJumpToTab;

  const FormBottomActionBar({
    super.key,
    required this.currentTab,
    this.tabCount = 3,
    required this.missingFields,
    required this.tabNames,
    required this.saveLabel,
    required this.isSaving,
    required this.onSave,
    required this.onJumpToTab,
  });

  void _showMissingSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${missingFields.length} Field Wajib Belum Lengkap',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: missingFields.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final item = missingFields[idx];
                      final tabTitle = item.tabIndex < tabNames.length
                          ? tabNames[item.tabIndex]
                          : 'Tab ${item.tabIndex + 1}';
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Navigator.pop(ctx);
                          onJumpToTab(item.tabIndex);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.circle,
                                size: 8,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              Text(
                                tabTitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final missingCount = missingFields.length;
    final isLastTab = currentTab >= tabCount - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: missingCount > 0 ? () => _showMissingSheet(context) : null,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    Icon(
                      missingCount > 0
                          ? Icons.info_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 14,
                      color: missingCount > 0
                          ? const Color(0xFFB45309)
                          : const Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        missingCount > 0
                            ? '$missingCount field wajib belum lengkap'
                            : 'Semua field wajib lengkap',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: missingCount > 0
                              ? const Color(0xFFB45309)
                              : const Color(0xFF15803D),
                        ),
                      ),
                    ),
                    if (missingCount > 0)
                      const Text(
                        'Lihat',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (currentTab > 0) ...[
                  OutlinedButton(
                    onPressed: isSaving ? null : () => onJumpToTab(currentTab - 1),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Kembali'),
                  ),
                  const SizedBox(width: 8),
                ],
                if (!isLastTab) ...[
                  OutlinedButton(
                    onPressed: isSaving ? null : onSave,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(isSaving ? 'Menyimpan...' : 'Simpan'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving ? null : () => onJumpToTab(currentTab + 1),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Lanjut: ${tabNames[currentTab + 1]}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ] else
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving ? null : onSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        isSaving ? 'Menyimpan...' : saveLabel,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class Pin5StatusBanner extends StatelessWidget {
  final String status;
  final bool isTutupBuku;

  const Pin5StatusBanner({
    super.key,
    required this.status,
    this.isTutupBuku = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = status.trim().toUpperCase();
    if (s.isEmpty && !isTutupBuku) return const SizedBox.shrink();

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData icon;
    final String title;
    final String subtitle;

    if (s == 'ACC') {
      bgColor = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFF86EFAC);
      textColor = const Color(0xFF15803D);
      icon = Icons.check_circle_rounded;
      title = 'Izin Perubahan Data Disetujui (ACC)';
      subtitle = 'Persetujuan berlaku untuk 1x simpan. Simpan perubahan Anda sekarang.';
    } else if (s == 'WAIT') {
      bgColor = const Color(0xFFFFFBEB);
      borderColor = const Color(0xFFFDE68A);
      textColor = const Color(0xFFB45309);
      icon = Icons.hourglass_top_rounded;
      title = 'Menunggu Persetujuan Perubahan (WAIT)';
      subtitle = 'Pengajuan perubahan data sedang diproses. Simpan terkunci sampai di-ACC.';
    } else if (s == 'TOLAK') {
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      textColor = const Color(0xFFB91C1C);
      icon = Icons.cancel_rounded;
      title = 'Pengajuan Perubahan Ditolak (TOLAK)';
      subtitle = 'Izin perubahan data ditolak. Ajukan ulang lewat MANKSI.';
    } else {
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      textColor = const Color(0xFFB91C1C);
      icon = Icons.lock_clock_rounded;
      title = 'Periode Tutup Buku Terkunci';
      subtitle = 'Dokumen di periode yang sudah tutup buku. Ajukan perubahan lewat MANKSI.';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: textColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: textColor.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
