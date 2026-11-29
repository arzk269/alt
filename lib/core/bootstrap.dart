import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../firebase_options.dart';

const utiliserEmulateurs = bool.fromEnvironment('USE_EMULATORS');
const regionFunctions = 'europe-west1';

Future<void> preparerLocale() async {
  Intl.defaultLocale = 'fr_FR';
  await initializeDateFormatting('fr_FR');
}

Future<void> bootstrap() async {
  await preparerLocale();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (utiliserEmulateurs) {
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
    FirebaseFunctions.instanceFor(region: regionFunctions).useFunctionsEmulator('localhost', 5001);
    await FirebaseStorage.instance.useStorageEmulator('localhost', 9199);
  }
}
