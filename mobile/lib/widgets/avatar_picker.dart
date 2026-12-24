import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme.dart';

const int maxAvatarBytes = 2 * 1024 * 1024; // 2 MB (matches Supabase bucket limit)

class PickedAvatar {
  final Uint8List bytes;
  final String ext;
  final String contentType;

  const PickedAvatar({
    required this.bytes,
    required this.ext,
    required this.contentType,
  });
}

enum AvatarAction { pick, remove }

class AvatarPickerResult {
  final AvatarAction action;
  final PickedAvatar? image;

  const AvatarPickerResult.pick(this.image) : action = AvatarAction.pick;
  const AvatarPickerResult.remove()
      : action = AvatarAction.remove,
        image = null;
}

({String ext, String contentType}) _resolveImageFormat(XFile file) {
  final mime = (file.mimeType ?? '').toLowerCase();
  final name = file.name.toLowerCase();
  if (mime == 'image/png' || name.endsWith('.png')) {
    return (ext: 'png', contentType: 'image/png');
  }
  if (mime == 'image/webp' || name.endsWith('.webp')) {
    return (ext: 'webp', contentType: 'image/webp');
  }
  return (ext: 'jpg', contentType: 'image/jpeg');
}

Future<AvatarPickerResult?> showAvatarPickerSheet(
  BuildContext context, {
  required bool hasExistingPhoto,
}) async {
  final picker = ImagePicker();
  final messenger = ScaffoldMessenger.of(context);

  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Profile photo',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.photo_library_outlined,
                color: MitraColors.violetDark),
            title: Text('Choose from gallery'),
            onTap: () => Navigator.of(ctx).pop('gallery'),
          ),
          if (!kIsWeb)
            ListTile(
              leading:
                  Icon(Icons.camera_alt_outlined, color: MitraColors.violetDark),
              title: Text('Take a photo'),
              onTap: () => Navigator.of(ctx).pop('camera'),
            ),
          if (hasExistingPhoto)
            ListTile(
              leading: Icon(Icons.delete_outline, color: MitraColors.danger),
              title: Text(
                'Remove photo',
                style: TextStyle(color: MitraColors.danger),
              ),
              onTap: () => Navigator.of(ctx).pop('remove'),
            ),
          SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (choice == null) return null;
  if (choice == 'remove') return const AvatarPickerResult.remove();

  try {
    final file = await picker.pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 82,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    if (bytes.length > maxAvatarBytes) {
      messenger.showSnackBar(
        SnackBar(content: Text('Please pick an image smaller than 2 MB.')),
      );
      return null;
    }

    final fmt = _resolveImageFormat(file);
    return AvatarPickerResult.pick(
      PickedAvatar(
        bytes: bytes,
        ext: fmt.ext,
        contentType: fmt.contentType,
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not pick image: $e')),
    );
    return null;
  }
}
