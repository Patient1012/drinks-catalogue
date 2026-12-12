/// Screen for editing an existing drink.
///
/// Pre-populates the form with existing drink data.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/drink.dart';
import '../services/drink_service.dart';
import '../services/photo_service.dart';

/// Screen for editing an existing drink.
class EditDrinkScreen extends StatefulWidget {
  final Drink drink;

  const EditDrinkScreen({super.key, required this.drink});

  @override
  State<EditDrinkScreen> createState() => _EditDrinkScreenState();
}

class _EditDrinkScreenState extends State<EditDrinkScreen> {
  final _formKey = GlobalKey<FormState>();
  final DrinkService _drinkService = DrinkService.shared();
  final PhotoService _photoService = PhotoService();
  final ImagePicker _imagePicker = ImagePicker();

  late final _nameController = TextEditingController(text: widget.drink.name);
  late final _brandController = TextEditingController(text: widget.drink.brand);
  late final _volumeController = TextEditingController(
    text: widget.drink.volumeMl.toString(),
  );
  late final _retailerController = TextEditingController(
    text: widget.drink.retailer,
  );
  late final _priceController = TextEditingController(
    text: widget.drink.pricePence.toString(),
  );

  late String _selectedCategory = widget.drink.category;
  File? _selectedImage;
  bool _isSaving = false;
  bool _removePhoto = false;

  static const List<String> _categories = [
    'Wine',
    'Beer',
    'Cider',
    'Spirits',
    'Other',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _volumeController.dispose();
    _retailerController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingPhoto = widget.drink.photoPath != null && !_removePhoto;
    final displayImage =
        _selectedImage ??
        (hasExistingPhoto ? File(widget.drink.photoPath!) : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Drink'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveDrink,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Photo section
            _PhotoSection(
              image: displayImage,
              hasExistingPhoto: hasExistingPhoto,
              onTap: _pickImage,
              onRemove: hasExistingPhoto ? _removeExistingPhoto : null,
              onClearSelection: _selectedImage != null
                  ? _clearSelectedImage
                  : null,
            ),
            const SizedBox(height: 24),
            // Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name *',
                hintText: 'e.g., Chardonnay, IPA, Gin',
                prefixIcon: Icon(Icons.local_drink),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            // Brand
            TextFormField(
              controller: _brandController,
              decoration: const InputDecoration(
                labelText: 'Brand *',
                hintText: 'e.g., Tesco, BrewDog, Hendrick\'s',
                prefixIcon: Icon(Icons.branding_watermark),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a brand';
                }
                return null;
              },
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            // Category
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category *',
                prefixIcon: Icon(Icons.category),
              ),
              items: _categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
            ),
            const SizedBox(height: 16),
            // Volume and Retailer row
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _volumeController,
                    decoration: const InputDecoration(
                      labelText: 'Volume (ml) *',
                      hintText: 'e.g., 750',
                      prefixIcon: Icon(Icons.straighten),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required';
                      }
                      final volume = int.tryParse(value);
                      if (volume == null || volume <= 0) {
                        return 'Enter a valid volume';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _retailerController,
                    decoration: const InputDecoration(
                      labelText: 'Retailer *',
                      hintText: 'e.g., Tesco, Aldi',
                      prefixIcon: Icon(Icons.store),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a retailer';
                      }
                      return null;
                    },
                    textCapitalization: TextCapitalization.words,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Price
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price (pence) *',
                hintText: 'e.g., 1250 for £12.50',
                prefixIcon: Icon(Icons.attach_money),
                helperText: 'Enter price in pence (e.g., 1250 = £12.50)',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a price';
                }
                final price = int.tryParse(value);
                if (price == null || price < 0) {
                  return 'Enter a valid price in pence';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),
            // Save button
            FilledButton(
              onPressed: _isSaving ? null : _saveDrink,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSaving
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Saving...'),
                      ],
                    )
                  : const Text('Save Changes', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() {
          _selectedImage = File(image.path);
          _removePhoto = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to pick image: $e')));
      }
    }
  }

  void _removeExistingPhoto() {
    setState(() {
      _removePhoto = true;
      _selectedImage = null;
    });
  }

  void _clearSelectedImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  Future<void> _saveDrink() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Decide the photo path, copying any newly selected image into permanent
      // storage and removing the old one when it is replaced or cleared.
      String? photoPath = widget.drink.photoPath;

      if (_removePhoto) {
        await _photoService.deletePhoto(widget.drink.photoPath);
        photoPath = null;
      } else if (_selectedImage != null) {
        final newPath = await _photoService.savePhoto(_selectedImage!);
        await _photoService.deletePhoto(widget.drink.photoPath);
        photoPath = newPath;
      }

      // Build the drink explicitly rather than with copyWith, because we must
      // be able to set photoPath back to null when the photo is removed.
      final drink = Drink(
        id: widget.drink.id,
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        category: _selectedCategory,
        volumeMl: int.parse(_volumeController.text.trim()),
        retailer: _retailerController.text.trim(),
        pricePence: int.parse(_priceController.text.trim()),
        photoPath: photoPath,
        createdAt: widget.drink.createdAt,
        updatedAt: DateTime.now(),
        isFavourite: widget.drink.isFavourite,
      );

      await _drinkService.updateDrink(drink);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to save drink: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

/// Widget for displaying and selecting a drink photo in edit mode.
class _PhotoSection extends StatelessWidget {
  final File? image;
  final bool hasExistingPhoto;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final VoidCallback? onClearSelection;

  const _PhotoSection({
    required this.image,
    required this.hasExistingPhoto,
    required this.onTap,
    this.onRemove,
    this.onClearSelection,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: colourScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colourScheme.outlineVariant),
        ),
        child: image != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(image!, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (onRemove != null)
                          CircleAvatar(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.6,
                            ),
                            radius: 16,
                            child: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: Colors.white,
                              ),
                              onPressed: onRemove,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              tooltip: 'Remove photo',
                            ),
                          ),
                        if (onClearSelection != null) ...[
                          const SizedBox(width: 4),
                          CircleAvatar(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.6,
                            ),
                            radius: 16,
                            child: IconButton(
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                              onPressed: onClearSelection,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              tooltip: 'Clear selection',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasExistingPhoto
                        ? Icons.edit
                        : Icons.add_photo_alternate_outlined,
                    size: 48,
                    color: colourScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasExistingPhoto
                        ? 'Tap to change photo'
                        : 'Tap to add photo',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colourScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '(Optional)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colourScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
