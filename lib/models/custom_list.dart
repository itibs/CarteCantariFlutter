class CustomList {
  final String id;
  String name;
  List<String> songIds;
  bool pinned;

  /// When true, songs are shown in the saved [songIds] order.
  /// When false, songs are shown in the app's song order, like favorites.
  bool customOrder;

  /// True after the user has saved a custom order. Switching back to the
  /// default catalog order leaves [songIds] and this flag in place.
  bool hasCustomOrder;

  CustomList({
    required this.id,
    required this.name,
    List<String>? songIds,
    this.pinned = false,
    this.customOrder = false,
    bool? hasCustomOrder,
  })  : songIds = songIds ?? [],
        hasCustomOrder = hasCustomOrder ?? customOrder;

  factory CustomList.fromJson(Map<String, dynamic> json) {
    final customOrder = json['custom_order'] ?? false;
    return CustomList(
      id: json['id'],
      name: json['name'],
      songIds: ((json['song_ids'] ?? []) as List<dynamic>).cast<String>(),
      pinned: json['pinned'] ?? false,
      customOrder: customOrder,
      hasCustomOrder: json['has_custom_order'] ?? customOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      "song_ids": songIds,
      "pinned": pinned,
      "custom_order": customOrder,
      "has_custom_order": hasCustomOrder,
    };
  }
}
