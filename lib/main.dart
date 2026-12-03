import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart'; // Import intl package
import 'package:flutter_localizations/flutter_localizations.dart'; // Import for localization support
import 'package:http/http.dart' as http;
import 'package:waste_app/domain/network.dart';
import 'package:waste_app/presentation/widgets/no_internet_dialog.dart';
import 'package:waste_app/splash_screen.dart';

Future<void> main() async {
  // Every http.get/post/... and MultipartRequest in the app goes through
  // NetworkAwareClient, which shows the "Tidak ada koneksi internet" dialog
  // when a request fails for lack of connection.
  await http.runWithClient(
    () async {
      // Secure environment with .env file
      WidgetsFlutterBinding.ensureInitialized();
      try {
        await dotenv.load(fileName: '.env');
      } catch (e) {
        // ignore: avoid_print
        print("Error loading .env file: $e");
      }
      // Set default locale for intl package to Indonesian
      Intl.defaultLocale = 'id_ID';
      runApp(const MyApp());
    },
    () => NetworkAwareClient(onNoInternet: NoInternetDialog.show),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NoInternetDialog.navigatorKey,
      builder: EasyLoading.init(),
      title: 'WasteApp',
      theme: ThemeData(
        fontFamily: "Poppins",
        bottomAppBarTheme: const BottomAppBarThemeData(
          elevation: 0,
          color: Colors.transparent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id', 'ID'), // Indonesian
        Locale('en', 'US'), // English
      ],
      home: const SplashScreen(),
    );
  }
}
