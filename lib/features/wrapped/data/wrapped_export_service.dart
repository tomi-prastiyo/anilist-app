import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

class WrappedExportService {
  WrappedExportService._();

  static const MethodChannel _channel =
      MethodChannel('com.tomiprastiyo.mankai/wrapped_export');

  /// Builds a consistent PNG filename for single or batch Wrapped exports.
  static String buildExportFileName({
    required String prefix,
    required String periodLabel,
    required String scopeSlug,
    required String partnerId,
    required String itemSlug,
    int? batchIndex,
  }) {
    final idxPart =
        batchIndex != null ? '${batchIndex.toString().padLeft(2, '0')}_' : '';
    final scopePart = scopeSlug == 'both' ? '' : '${scopeSlug}_';
    return '${prefix}_${periodLabel}_$scopePart$idxPart${itemSlug}_$partnerId.png';
  }

  /// Captures the [RepaintBoundary] attached to [boundaryKey] as PNG bytes.
  static Future<Uint8List?> captureBoundaryPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 2.2,
  }) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    final ui.Image image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Saves PNG bytes into Android Gallery (`Pictures/Mankai`).
  static Future<String?> savePngToGallery({
    required Uint8List bytes,
    required String fileName,
  }) async {
    return _channel.invokeMethod<String>('savePng', {
      'bytes': bytes,
      'fileName': fileName,
    });
  }

  /// Shares PNG bytes via Android native Share Sheet.
  static Future<bool> sharePng({
    required Uint8List bytes,
    required String fileName,
    required String caption,
  }) async {
    final res = await _channel.invokeMethod<bool>('sharePng', {
      'bytes': bytes,
      'fileName': fileName,
      'caption': caption,
    });
    return res ?? false;
  }
}
