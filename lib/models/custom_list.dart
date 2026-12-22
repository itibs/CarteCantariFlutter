class CustomList {
  final String id;
  String name;
  List<String> songIds;
  bool pinned;

  /// When true, songs are shown in the saved [songIds] order.
  /// When false, songs are shown in the app's song order, like favorites.
  bool customOrder;

  CustomList({
    required this.id,
    required this.name,
    List<String>? songIds,
    this.pinned = false,
    this.customOrder = false,
  }) : songIds = songIds ?? [];

  factory CustomList.fromJson(Map<String, dynamic> json) {
    return CustomList(
      id: json['id'],
      name: json['name'],
      songIds: ((json['song_ids'] ?? []) as List<dynamic>).cast<String>(),
      pinned: json['pinned'] ?? false,
      customOrder: json['custom_order'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      "song_ids": songIds,
      "pinned": pinned,
      "custom_order": customOrder,
    };
  }
}
