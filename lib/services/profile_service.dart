import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/supabase_client.dart';
import '../models/profile_model.dart';

class ProfileService {
  Future<ProfileModel?> fetchProfile(String userId) async {
    try {
      final data = await supabase
          .from(AppConstants.profilesTable)
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (data == null) return null;
      return ProfileModel.fromMap(data);
    } catch (e) {
      return null;
    }
  }

  Future<ProfileModel> upsertProfile(ProfileModel profile) async {
    final data = await supabase
        .from(AppConstants.profilesTable)
        .upsert({'id': profile.id, ...profile.toMap()})
        .select()
        .single();
    return ProfileModel.fromMap(data);
  }

  Future<String?> uploadAvatar(String userId, File image) async {
    try {
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);
      final fileExt = image.path.split('.').last;

      // Create Data URL
      final dataUrl = 'data:image/$fileExt;base64,$base64String';

      debugPrint(
          '📸 Avatar dikonversi ke Base64 (Size: ${dataUrl.length} bytes)');

      // Update profile with Base64 string directly in the column
      await supabase
          .from(AppConstants.profilesTable)
          .update({'avatars': dataUrl}).eq('id', userId);

      return dataUrl;
    } catch (e) {
      debugPrint('❌ Gagal proses Base64: $e');
      rethrow;
    }
  }

  Future<int> getNoteCount(String userId) async {
    try {
      final res = await supabase
          .from(AppConstants.notesTable)
          .select('id')
          .eq('user_id', userId);
      return res.length;
    } catch (e) {
      return 0;
    }
  }

  Future<int> getDoneTaskCount(String userId) async {
    try {
      final res = await supabase
          .from(AppConstants.tasksTable)
          .select('id')
          .eq('user_id', userId)
          .eq('is_done', true);
      return res.length;
    } catch (e) {
      return 0;
    }
  }
}
