import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:provider/provider.dart';

/// Data foto yang dipilih pengguna sebelum diunggah ke Supabase Storage.
class PickedPhotoData {
  const PickedPhotoData({
    required this.bytes,
    required this.fileName,
    this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String? contentType;
}

typedef PhotoPickerCallback = Future<PickedPhotoData?> Function();

/// Halaman formulir untuk menambah atau mengubah data kos milik Pemilik.
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({super.key, this.existingKos, this.onPickPhoto});

  final Kos? existingKos;
  final PhotoPickerCallback? onPickPhoto;

  static String? validateRequired(String? value, String label) {
    if ((value ?? '').trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? validatePositiveInt(String? value, String label) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed <= 0) {
      return '$label harus lebih dari 0';
    }
    return null;
  }

  static String? validateNonNegativeInt(String? value, String label) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 0) {
      return '$label minimal 0';
    }
    return null;
  }

  static String? validateWhatsApp(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Nomor WhatsApp wajib diisi';
    }
    if (digits.length < 9) {
      return 'Nomor WhatsApp minimal 9 digit';
    }
    return null;
  }

  static String? validateGmapsUrl(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Link Google Maps wajib diisi';
    }
    if (KosDetailScreen.parseHttpUri(value!) == null) {
      return 'Link Google Maps harus diawali http:// atau https://';
    }
    return null;
  }

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  static const List<String> _categories = ['Putra', 'Putri', 'Campur'];
  static const List<String> _defaultFacilities = [
    'WiFi',
    'AC',
    'Kamar Mandi Dalam',
    'Parkir',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _addressController;
  late final TextEditingController _priceController;
  late final TextEditingController _roomsController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _gmapsController;
  late final TextEditingController _descriptionController;

  late String _selectedCategory;
  late Set<String> _selectedFacilities;
  late List<String> _availableFacilities;

  PickedPhotoData? _pickedPhoto;
  String? _photoError;

  bool get _isEditing => widget.existingKos != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingKos;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _areaController = TextEditingController(text: existing?.area ?? '');
    _addressController = TextEditingController(text: existing?.address ?? '');
    _priceController = TextEditingController(
      text: existing != null ? existing.pricePerMonth.toString() : '',
    );
    _roomsController = TextEditingController(
      text: existing != null ? existing.availableRooms.toString() : '1',
    );
    _whatsappController = TextEditingController(
      text: existing?.whatsappNumber ?? '',
    );
    _gmapsController = TextEditingController(text: existing?.gmapsUrl ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );

    _selectedCategory =
        (existing != null && _categories.contains(existing.category))
            ? existing.category
            : _categories.first;
    _selectedFacilities = Set<String>.from(existing?.facilities ?? const []);
    _availableFacilities = <String>{
      ..._defaultFacilities,
      ..._selectedFacilities,
    }.toList()..sort();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _roomsController.dispose();
    _whatsappController.dispose();
    _gmapsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    PickedPhotoData? result;
    if (widget.onPickPhoto != null) {
      result = await widget.onPickPhoto!();
    } else {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        final lower = file.name.toLowerCase();
        final contentType = lower.endsWith('.png')
            ? 'image/png'
            : lower.endsWith('.webp')
                ? 'image/webp'
                : 'image/jpeg';
        result = PickedPhotoData(
          bytes: bytes,
          fileName: file.name,
          contentType: contentType,
        );
      }
    }

    if (result != null && mounted) {
      setState(() {
        _pickedPhoto = result;
        _photoError = null;
      });
    }
  }

  Future<void> _submit(KosProvider kosProvider) async {
    final isFormValid = _formKey.currentState!.validate();
    final hasPhoto =
        _pickedPhoto != null || (widget.existingKos?.photoUrl.isNotEmpty ?? false);

    if (!hasPhoto) {
      setState(() {
        _photoError = 'Foto kos wajib dipilih';
      });
    }

    if (!isFormValid || !hasPhoto) {
      return;
    }

    kosProvider.clearActionError();

    var photoUrl = widget.existingKos?.photoUrl ?? '';
    if (_pickedPhoto != null) {
      final uploadedUrl = await kosProvider.uploadKosPhoto(
        bytes: _pickedPhoto!.bytes,
        fileName: _pickedPhoto!.fileName,
        contentType: _pickedPhoto!.contentType,
      );
      if (uploadedUrl == null) {
        return;
      }
      photoUrl = uploadedUrl;
    }

    final input = KosInput(
      name: _nameController.text,
      area: _areaController.text,
      address: _addressController.text,
      category: _selectedCategory,
      pricePerMonth: int.parse(_priceController.text.trim()),
      availableRooms: int.parse(_roomsController.text.trim()),
      facilities: _selectedFacilities.toList()..sort(),
      description: _descriptionController.text,
      whatsappNumber: _whatsappController.text,
      gmapsUrl: _gmapsController.text,
      photoUrl: photoUrl,
    );

    final saved = _isEditing
        ? await kosProvider.updateKos(id: widget.existingKos!.id, input: input)
        : await kosProvider.createKos(input);

    if (saved == null || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? 'Kos berhasil diperbarui.' : 'Kos berhasil ditambahkan.',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final kosProvider = context.watch<KosProvider>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Ubah Kos' : 'Tambah Kos')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (kosProvider.actionError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    kosProvider.actionError!,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _buildPhotoSection(colors),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('kos_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kos',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => KosFormScreen.validateRequired(v, 'Nama kos'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kos_area_field'),
                controller: _areaController,
                decoration: const InputDecoration(
                  labelText: 'Area / Dekat Kampus',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => KosFormScreen.validateRequired(v, 'Area'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kos_address_field'),
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => KosFormScreen.validateRequired(v, 'Alamat'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('kos_category_field'),
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Kategori Kos',
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map(
                      (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                    )
                    .toList(),
                onChanged: kosProvider.isSaving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedCategory = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('kos_price_field'),
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga / Bulan (Rp)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          KosFormScreen.validatePositiveInt(v, 'Harga'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('kos_rooms_field'),
                      controller: _roomsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Kamar Tersedia',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => KosFormScreen.validateNonNegativeInt(
                        v,
                        'Jumlah kamar',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kos_wa_field'),
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  hintText: '081234567890',
                  border: OutlineInputBorder(),
                ),
                validator: KosFormScreen.validateWhatsApp,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kos_gmaps_field'),
                controller: _gmapsController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Link Google Maps',
                  hintText: 'https://maps.google.com/...',
                  border: OutlineInputBorder(),
                ),
                validator: KosFormScreen.validateGmapsUrl,
              ),
              const SizedBox(height: 16),
              Text('Fasilitas', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableFacilities.map((facility) {
                  final selected = _selectedFacilities.contains(facility);
                  return FilterChip(
                    label: Text(facility),
                    selected: selected,
                    onSelected: kosProvider.isSaving
                        ? null
                        : (isSelected) {
                            setState(() {
                              if (isSelected) {
                                _selectedFacilities.add(facility);
                              } else {
                                _selectedFacilities.remove(facility);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('kos_description_field'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (Opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: kosProvider.isSaving
                    ? null
                    : () => _submit(kosProvider),
                child: kosProvider.isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kos'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(ColorScheme colors) {
    final existingUrl = widget.existingKos?.photoUrl ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _pickedPhoto != null
              ? Image.memory(
                  _pickedPhoto!.bytes,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _photoPlaceholder(colors),
                )
              : existingUrl.isNotEmpty
                  ? Image.network(
                      existingUrl,
                      height: 160,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _photoPlaceholder(colors),
                    )
                  : _photoPlaceholder(colors),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickPhoto,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(
            (_pickedPhoto != null || existingUrl.isNotEmpty)
                ? 'Ganti Foto Kos'
                : 'Pilih Foto Kos',
          ),
        ),
        if (_photoError != null) ...[
          const SizedBox(height: 4),
          Text(
            _photoError!,
            style: TextStyle(color: colors.error, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _photoPlaceholder(ColorScheme colors) {
    return Container(
      height: 160,
      color: colors.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.add_a_photo_outlined, size: 40)),
    );
  }
}
