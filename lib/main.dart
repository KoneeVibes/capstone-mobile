import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/auth/presentation/providers/auth_overrides.dart';
import 'features/profile/presentation/providers/profile_overrides.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait only. Also enforced in the Android manifest and the iOS plist so
  // the app never briefly renders in landscape before this call takes effect.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Before any sign-in: it reads this install's Firebase id (ADR 0039).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Auth supplies the session, token and 401 handling to core here, and
  // profile the signed-in first name, so nothing else has to import them.
  runApp(
    ProviderScope(
      overrides: [...authOverrides, ...profileOverrides],
      child: const PropertyIntelApp(),
    ),
  );
}
