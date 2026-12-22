import 'dart:convert';

import 'package:ccc_flutter/models/custom_list.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializes to json and back', () {
    final list = CustomList(
      id: '123',
      name: 'Cântări de seară',
      songIds: ['CC1', 'JJ2'],
      pinned: true,
      customOrder: true,
      hasCustomOrder: true,
    );

    final restored = CustomList.fromJson(json.decode(json.encode(list.toJson())));

    expect(restored.id, '123');
    expect(restored.name, 'Cântări de seară');
    expect(restored.songIds, ['CC1', 'JJ2']);
    expect(restored.pinned, isTrue);
    expect(restored.customOrder, isTrue);
    expect(restored.hasCustomOrder, isTrue);
  });

  test('defaults to empty songs, unpinned, and app order', () {
    final list = CustomList(id: '1', name: 'Lista');
    expect(list.songIds, isEmpty);
    expect(list.pinned, isFalse);
    expect(list.customOrder, isFalse);
    expect(list.hasCustomOrder, isFalse);
  });

  test('fromJson tolerates missing optional fields', () {
    final list = CustomList.fromJson({'id': '1', 'name': 'Lista'});
    expect(list.songIds, isEmpty);
    expect(list.pinned, isFalse);
    expect(list.customOrder, isFalse);
    expect(list.hasCustomOrder, isFalse);
  });

  test('fromJson treats an older custom_order flag as a saved custom order', () {
    final list = CustomList.fromJson({
      'id': '1',
      'name': 'Lista',
      'song_ids': ['JJ1', 'CC1'],
      'custom_order': true,
    });
    expect(list.customOrder, isTrue);
    expect(list.hasCustomOrder, isTrue);
  });
}
