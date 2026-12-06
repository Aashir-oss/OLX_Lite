import 'package:firebase_core/firebase_core.dart';

class FirebaseService {
  FirebaseService._();

  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  static Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }
    // Copy the 5 values from android/app/google-services.json:
    // apiKey = api_key[0].current_key
    // appId = client[0].client_info.mobilesdk_app_id
    // messagingSenderId = project_info.project_number
    // projectId = project_info.project_id
    // storageBucket = project_info.storage_bucket
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyAssT_zwG2Ji48I2cZ1PQR4j6JCNJ-YTcY',
        appId: '1:376481977037:android:24b925e7b329b4da960f84',
        messagingSenderId: '376481977037',
        projectId: 'olx-lite-36bd0',
        storageBucket: 'olx-lite-36bd0.firebasestorage.app',
      ),
    );
    _isInitialized = true;
  }
}
