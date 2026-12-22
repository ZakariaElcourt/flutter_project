import '../core/network/api_client.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/avatar_image.dart';
import '../theme/app_theme.dart';

class AvatarSelection {
  const AvatarSelection({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;
}

/// Sélecteur de photo de profil limité aux fichiers PNG et JPEG.
class AvatarPickerField extends StatelessWidget {
  const AvatarPickerField({
    super.key,
    required this.imageUrl,
    required this.previewBytes,
    required this.isSaving,
    required this.chooseLabel,
    required this.removeLabel,
    required this.hint,
    required this.tooLargeMessage,
    required this.invalidFormatMessage,
    required this.pickErrorMessage,
    required this.onSelected,
    required this.onRemove,
  });

  final String? imageUrl;
  final Uint8List? previewBytes;
  final bool isSaving;
  final String chooseLabel;
  final String removeLabel;
  final String hint;
  final String tooLargeMessage;
  final String invalidFormatMessage;
  final String pickErrorMessage;
  final ValueChanged<AvatarSelection> onSelected;
  final VoidCallback onRemove;

  bool get _hasImage =>
      previewBytes != null || (imageUrl != null && imageUrl!.isNotEmpty);

  Future<void> _pick(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final message = _validate(bytes);
      if (message != null) {
        if (context.mounted) _showError(context, message);
        return;
      }

      final extension = avatarExtensionFor(bytes);
      final originalName = picked.name.trim();
      final filename = originalName.isEmpty
          ? 'avatar.$extension'
          : originalName;
      onSelected(AvatarSelection(bytes: bytes, filename: filename));
    } catch (_) {
      if (context.mounted) _showError(context, pickErrorMessage);
    }
  }

  String? _validate(Uint8List bytes) {
    if (bytes.length > maxAvatarFileBytes) return tooLargeMessage;
    if (avatarExtensionFor(bytes) == null) return invalidFormatMessage;
    return null;
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AvatarPreview(bytes: previewBytes, imageUrl: imageUrl),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : () => _pick(context),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(chooseLabel),
                  ),
                  if (_hasImage)
                    TextButton.icon(
                      onPressed: isSaving ? null : onRemove,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(removeLabel),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                hint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({required this.bytes, required this.imageUrl});

  final Uint8List? bytes;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_outline_rounded,
      size: 32,
      color: context.semanticColors.blue,
    );

    Widget child;
    if (bytes != null) {
      child = Image.memory(bytes!, fit: BoxFit.cover);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      child = Image.network(
        imageUrl!,
        headers: sharedApiClient.avatarHeaders(imageUrl!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(child: fallback),
      );
    } else {
      child = Center(child: fallback);
    }

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: context.semanticColors.infoSoft,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
