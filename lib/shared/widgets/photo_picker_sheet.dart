import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';

/// Bottom sheet for choosing photo source (camera or gallery).
///
/// Returns [ImageSource.camera] or [ImageSource.gallery] when an option is selected,
/// or null if the user dismisses the sheet.
class PhotoPickerSheet extends StatelessWidget {
  const PhotoPickerSheet({super.key});

  /// Show the photo picker sheet and return the selected source.
  static Future<ImageSource?> show(BuildContext context) {
    final colors = AppColors.of(context);
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: colors.bgPage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const PhotoPickerSheet(),
    );
  }

  Future<void> _handleCamera(BuildContext context) async {
    final status = await Permission.camera.request();
    if (!context.mounted) return;

    if (status.isGranted) {
      Navigator.pop(context, ImageSource.camera);
    } else if (status.isPermanentlyDenied) {
      _showPermissionDeniedDialog(context, 'Cámara');
    } else {
      _showPermissionRationale(context, 'Cámara',
          'SquadUp necesita acceso a la cámara para tomar fotos de tu perfil y chats.');
    }
  }

  Future<void> _handleGallery(BuildContext context) async {
    final Permission permission;
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      permission = androidInfo.version.sdkInt >= 33
          ? Permission.photos
          : Permission.storage;
    } else {
      permission = Permission.photos;
    }
    final status = await permission.request();
    if (!context.mounted) return;

    if (status.isGranted || status.isLimited) {
      Navigator.pop(context, ImageSource.gallery);
    } else if (status.isPermanentlyDenied) {
      _showPermissionDeniedDialog(context, 'Fotos');
    } else {
      _showPermissionRationale(context, 'Fotos',
          'SquadUp necesita acceso a tu galería de fotos para elegir fotos de tu perfil y chats.');
    }
  }

  void _showPermissionDeniedDialog(BuildContext context, String permissionName) {
    final colors = AppColors.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.badgeCoral,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(LucideIcons.shieldOff,
                  color: AppColors.accentCoral, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Acceso a $permissionName',
              style: GoogleFonts.bricolageGrotesque(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Text(
          'El acceso a $permissionName fue denegado. Actívalo en Configuración para usar esta función.',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: colors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancelar',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: Text(
              'Abrir Configuración',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: AppColors.accentCoral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPermissionRationale(
      BuildContext context, String permissionName, String rationale) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          rationale,
          style: GoogleFonts.dmSans(color: Colors.white),
        ),
        backgroundColor: AppColors.accentCoral,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Title
            Text(
              'Agregar foto',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Options
            _PickerOption(
              icon: LucideIcons.camera,
              label: 'Tomar foto',
              onTap: () => _handleCamera(context),
            ),
            const SizedBox(height: 12),
            _PickerOption(
              icon: LucideIcons.image,
              label: 'Elegir de galería',
              onTap: () => _handleGallery(context),
            ),
            const SizedBox(height: 16),
            // Cancel
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Material(
      color: colors.bgCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.textWhite, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: colors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
