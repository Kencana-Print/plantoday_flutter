import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_compress_helper.dart';
import '../../../widgets/ui/app_card.dart';

class MapTabDesain extends StatelessWidget {
  final Map<String, dynamic> form;
  final bool isEdit;
  final Uint8List? mainImageBytes;
  final String? mainImageName;
  final Function(String key, dynamic value)? onChange;
  final Function(Uint8List bytes, String filename) onPickMainImage;
  final VoidCallback? onClearMainImage;

  const MapTabDesain({
    super.key,
    required this.form,
    required this.isEdit,
    this.mainImageBytes,
    this.mainImageName,
    this.onChange,
    required this.onPickMainImage,
    this.onClearMainImage,
  });

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final res = await ImageCompressHelper.pickAndCompress(
      picker,
      source: ImageSource.gallery,
    );
    if (res != null) {
      onPickMainImage(res.bytes, res.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nomor = form['Nomor']?.toString() ?? '';
    final rawCab = form['Cab']?.toString().trim() ?? '';
    final cab = rawCab.isNotEmpty ? rawCab : 'HO-';
    final isDesignBaru = form['DesignBaru'] == 'Y';

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () =>
                  onChange?.call('DesignBaru', isDesignBaru ? 'N' : 'Y'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: isDesignBaru,
                      onChanged: (val) =>
                          onChange?.call('DesignBaru', val == true ? 'Y' : 'N'),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Desain Baru',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Centang jika pesanan ini memerlukan pembuatan desain baru.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Design',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Ukuran maksimal 1 Mb.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                Center(
                  child: mainImageBytes != null
                      ? Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                mainImageBytes!,
                                height: 240,
                                width: double.infinity,
                                fit: BoxFit.contain,
                              ),
                            ),
                            if (onClearMainImage != null)
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Material(
                                  color: Colors.black54,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: onClearMainImage,
                                    child: const Padding(
                                      padding: EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.close,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : (nomor.isNotEmpty && isEdit)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            '${ApiConfig.imageBaseUrl}/images/$cab/map/${Uri.encodeComponent(nomor)}.jpg',
                            height: 240,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Container(
                              height: 160,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              alignment: Alignment.center,
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.image_not_supported_outlined,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Belum ada gambar desain di server',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Container(
                          height: 160,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          alignment: Alignment.center,
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada gambar yang dipilih',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.upload_file, size: 18),
                    label: Text(
                      mainImageName != null
                          ? 'Ganti Foto Desain ($mainImageName)'
                          : 'Pilih Foto Desain',
                    ),
                  ),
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
