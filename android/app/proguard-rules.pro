# 🛡️ ProGuard Rules for Nonoted

# Kasih tau R8 biar gak hapus Model classes kita
-keep class com.example.nonoted.models.** { *; }

# Pertahankan semua class yang pake @JsonSerializable (kalau ada)
-keepattributes Signature,Annotation

# Supabase & Http Clients
-keep class com.supabase.** { *; }
-keep class okhttp3.** { *; }
-keep class retrofit2.** { *; }
-keep enum com.supabase.** { *; }

# Flutter Local Notifications & Timezone
-keep class com.dexterous.flutter_local_notifications.** { *; }
-keep class io.flutter.plugins.** { *; }

# Biar nama field di Map gak berubah (penting buat dari JSON)
# Ganti dengan rule standar biar gak error R8
-keepclassmembers class * {
  *** fromMap(***);
  *** toMap();
}

# Supaya stacktrace gak ilang pas error
-keepattributes SourceFile,LineNumberTable
