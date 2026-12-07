/// Penentu label status Penawaran pada picker MAP/SO.
///
/// Dipisah dari widget agar bisa diuji tanpa membangun UI. Inputnya adalah
/// baris hasil `GET /api/lookups/penawaran` yang kini membawa agregat status
/// item (`open_count`, `close_count`, `batal_count`, `total_count`) dan
/// penanda pemakaian MAP (`used_by_map`, `map_nomor`).
///
/// Hanya informasi: seperti di Manksi, semua penawaran tetap bisa dipilih.
enum PenawaranPickerTone { neutral, info, warning, danger }

class PenawaranPickerStatus {
  final String? badge;
  final String hint;
  final PenawaranPickerTone tone;

  const PenawaranPickerStatus({
    required this.badge,
    required this.hint,
    required this.tone,
  });
}

int _asInt(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value.toString()) ?? 0;
}

bool _asBool(dynamic value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value.toString().trim().toUpperCase();
  return text == '1' || text == 'TRUE' || text == 'Y';
}

PenawaranPickerStatus resolvePenawaranPickerStatus(
  Map<String, dynamic> item,
) {
  final isApproved =
      _asBool(item['is_approved']) ||
      (item['pen_digitalsign']?.toString().toUpperCase() ?? '') == 'Y';

  final hasAggregates = item.containsKey('open_count');
  final openCount = _asInt(item['open_count']);
  final closeCount = _asInt(item['close_count']);
  final batalCount = _asInt(item['batal_count']);
  final totalCount = _asInt(item['total_count']);
  final hasOpenItem = hasAggregates
      ? openCount > 0
      : _asBool(item['has_open_item']);
  final usedByMap = _asBool(item['used_by_map']);
  final mapNomor = item['map_nomor']?.toString().trim() ?? '';

  final mapInfo = mapNomor.isNotEmpty ? ' MAP $mapNomor' : ' MAP';

  if (hasOpenItem) {
    if (usedByMap) {
      return PenawaranPickerStatus(
        badge: 'Sebagian Dipakai MAP',
        hint: 'Sebagian item sudah dipakai$mapInfo',
        tone: PenawaranPickerTone.info,
      );
    }
    if (!isApproved) {
      return const PenawaranPickerStatus(
        badge: 'Belum Approval',
        hint: 'Ketuk untuk memilih barang penawaran',
        tone: PenawaranPickerTone.warning,
      );
    }
    return const PenawaranPickerStatus(
      badge: null,
      hint: 'Ketuk untuk memilih barang penawaran',
      tone: PenawaranPickerTone.neutral,
    );
  }

  if (totalCount == 0) {
    return const PenawaranPickerStatus(
      badge: 'Tidak Ada Item',
      hint: 'Penawaran belum memiliki item barang',
      tone: PenawaranPickerTone.danger,
    );
  }

  if (batalCount > 0 && batalCount == totalCount) {
    return const PenawaranPickerStatus(
      badge: 'Dibatalkan',
      hint: 'Seluruh item penawaran berstatus BATAL',
      tone: PenawaranPickerTone.danger,
    );
  }

  if (usedByMap && closeCount > 0 && closeCount == totalCount) {
    return PenawaranPickerStatus(
      badge: 'Sudah Dipakai MAP',
      hint: 'Seluruh item sudah dipakai$mapInfo',
      tone: PenawaranPickerTone.info,
    );
  }

  if (closeCount > 0 && closeCount == totalCount) {
    return const PenawaranPickerStatus(
      badge: 'Semua Item CLOSE',
      hint: 'Seluruh item penawaran berstatus CLOSE',
      tone: PenawaranPickerTone.neutral,
    );
  }

  return const PenawaranPickerStatus(
    badge: 'Tidak Ada Item Aktif',
    hint: 'Tidak ada item penawaran yang masih OPEN',
    tone: PenawaranPickerTone.neutral,
  );
}
