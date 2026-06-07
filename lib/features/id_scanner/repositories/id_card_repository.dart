import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/id_card.dart';

class IdCardRepository {
  IdCardRepository(this._client);

  final SupabaseClient _client;

  Future<IdCard> save(IdCard card) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('You must be signed in before saving an ID card.');
    }

    final data = await _client
        .from('id_cards')
        .insert(card.toInsertJson(userId: userId))
        .select()
        .single();

    return IdCard.fromJson(data);
  }

  Future<List<IdCard>> fetchMine() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final rows = await _client
        .from('id_cards')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return rows.map((row) => IdCard.fromJson(row)).toList();
  }
}
