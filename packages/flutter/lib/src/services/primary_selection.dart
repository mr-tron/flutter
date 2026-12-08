// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/foundation.dart';

import 'clipboard.dart';
import 'system_channels.dart';

/// Access to the Linux desktop's PRIMARY selection.
abstract final class PrimarySelection {
  /// Whether this platform uses the Linux PRIMARY selection.
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Offers the currently selected text to other applications.
  static Future<void> setText(String text) => SystemChannels.platform.invokeMethod<void>(
    'Clipboard.setPrimarySelection',
    <String, String>{'text': text},
  );

  /// Reads the text for a middle-button paste, if enabled in GTK.
  static Future<String?> getText() async {
    final Map<String, dynamic>? result = await SystemChannels.platform
        .invokeMapMethod<String, dynamic>('Clipboard.getPrimarySelection', Clipboard.kTextPlain);
    return result?['text'] as String?;
  }
}
