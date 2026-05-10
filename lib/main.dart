import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'app.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Setup timeago untuk bahasa Indonesia
  timeago.setLocaleMessages('id', timeago.IdMessages());

  await Supabase.initialize(
    url: 'https://qjlouyiykkqrhtjelkzi.supabase.co',
    anonKey: 'sb_publishable_mxZGz3wnDvFotnISJU59rg_n1PsW7Ol',
  );

  // Inisialisasi Notifikasi (WAJIB Await biar TZ ke-set)
  await NotificationService().init();

  runApp(const NonotedApp());
}
