import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/controller.dart';
import 'design.dart';
import 'vinyl_player.dart';
import 'window_chrome.dart';

Future<void> openFullPlayer(
  BuildContext context,
  StudioController studio,
) async {
  Future<void> fullscreen(bool value) async {
    if (Platform.isWindows) {
      try {
        await windowChannel.invokeMethod('fullscreen', value);
      } on MissingPluginException {
        return;
      }
    }
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(
        value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
  }

  final entering = fullscreen(true);
  try {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: motionTime(context, 300),
        reverseTransitionDuration: motionTime(context, 240),
        transitionsBuilder: (_, animation, secondary, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(
              begin: .965,
              end: 1.0,
            ).animate(animation.drive(CurveTween(curve: cleanEase))),
            child: child,
          ),
        ),
        pageBuilder: (_, animation, secondary) =>
            VinylFullPlayer(studio: studio),
      ),
    );
  } finally {
    await entering;
    await fullscreen(false);
  }
}
