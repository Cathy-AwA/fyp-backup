import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Renders an [XFile] image with platform-aware decoding.
///
/// Uses [Image.memory] on the web (where file system access is unavailable)
/// and falls back to [Image.file] on mobile/desktop platforms.
class PickedImageView extends StatefulWidget {
  const PickedImageView({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  final XFile image;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  @override
  State<PickedImageView> createState() => _PickedImageViewState();
}

class _PickedImageViewState extends State<PickedImageView> {
  Future<Uint8List>? _bytesFuture;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _bytesFuture = widget.image.readAsBytes();
    }
  }

  @override
  void didUpdateWidget(PickedImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (kIsWeb &&
        (oldWidget.image.path != widget.image.path ||
            oldWidget.image != widget.image)) {
      _bytesFuture = widget.image.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return FutureBuilder<Uint8List>(
        future: _bytesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return widget.placeholder ??
                SizedBox(
                  width: widget.width,
                  height: widget.height,
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return widget.errorWidget ??
                SizedBox(
                  width: widget.width,
                  height: widget.height,
                  child: const Icon(Icons.broken_image_outlined),
                );
          }

          return Image.memory(
            snapshot.data!,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          );
        },
      );
    }

    return Image.file(
      File(widget.image.path),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
    );
  }
}
