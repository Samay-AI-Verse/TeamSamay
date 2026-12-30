import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/demo_models.dart';
import '../services/media_service.dart';
import '../theme/app_theme.dart';

/// Opens a stylish bottom sheet letting citizens attach MULTIPLE images
/// from Gallery (multi-select), Camera, or quick civic demo photos.
Future<List<AttachedPhoto>> showMultiPhotoOptionsSheet(
  BuildContext context,
) async {
  final result = await showModalBottomSheet<List<AttachedPhoto>>(
    context: context,
    useRootNavigator: false,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _MultiPhotoOptionsSheet(),
  );
  return result ?? const [];
}

class _MultiPhotoOptionsSheet extends StatefulWidget {
  const _MultiPhotoOptionsSheet();

  @override
  State<_MultiPhotoOptionsSheet> createState() =>
      _MultiPhotoOptionsSheetState();
}

class _MultiPhotoOptionsSheetState extends State<_MultiPhotoOptionsSheet> {
  bool _busy = false;

  void _safePop(List<AttachedPhoto> photos) {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) {
      Navigator.of(context).pop(photos);
    }
  }

  Future<void> _pickGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    List<AttachedPhoto> imgs;
    try {
      imgs = await MediaService.pickMultipleImages();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the photo gallery: $error')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (imgs.isNotEmpty) {
      _safePop(imgs);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No images selected.')));
    }
  }

  Future<void> _pickCamera() async {
    if (_busy) return;
    setState(() => _busy = true);
    AttachedPhoto? img;
    try {
      img = await MediaService.captureFromCamera();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the camera: $error')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (img != null) {
      _safePop([img]);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Camera unavailable. You can choose an image from your gallery.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.violetSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.photo_library_rounded,
                  color: AppColors.violet,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attach Evidence Photos',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    Text(
                      'Upload multiple angles so officers verify faster',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _OptionTile(
              icon: Icons.collections_rounded,
              color: AppColors.violet,
              bgColor: AppColors.violetSoft,
              title: 'Select Multiple from Gallery',
              subtitle: 'Choose 2, 3, or more photos at once',
              onTap: _pickGallery,
            ),
            const SizedBox(height: 10),
            if (!kIsWeb) ...[
              _OptionTile(
                icon: Icons.camera_alt_rounded,
                color: AppColors.magenta,
                bgColor: AppColors.magentaSoft,
                title: 'Capture with Camera',
                subtitle: 'Snap a live photo of the issue',
                onTap: _pickCamera,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgCanvas,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal multi-image preview strip with add button, remove X, and fullscreen tap.
class MultiPhotoStrip extends StatelessWidget {
  final List<AttachedPhoto> photos;
  final VoidCallback onAddTap;
  final void Function(String photoId) onRemove;
  final double itemSize;

  const MultiPhotoStrip({
    super.key,
    required this.photos,
    required this.onAddTap,
    required this.onRemove,
    this.itemSize = 72,
  });

  void _openPreview(BuildContext context, AttachedPhoto photo) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.memory(photo.bytes, fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: itemSize + 8,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...photos.map(
            (photo) => Padding(
              padding: const EdgeInsets.only(right: 10, top: 4),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: () => _openPreview(context, photo),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: itemSize,
                        height: itemSize,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Image.memory(photo.bytes, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -6,
                    right: -6,
                    child: GestureDetector(
                      onTap: () => onRemove(photo.id),
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.inkPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: InkWell(
              onTap: onAddTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: itemSize,
                height: itemSize,
                decoration: BoxDecoration(
                  color: AppColors.violetSoft.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.violet.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_a_photo_rounded,
                      color: AppColors.violet,
                      size: 22,
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Add',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.violet,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
