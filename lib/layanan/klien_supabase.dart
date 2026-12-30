import 'package:supabase_flutter/supabase_flutter.dart';

/// Jalan pintas ke Supabase (aktif setelah Supabase.initialize di main.dart).
SupabaseClient get supabase => Supabase.instance.client;
