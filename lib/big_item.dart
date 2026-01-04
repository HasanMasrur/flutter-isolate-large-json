class BigItem {
  final int id;
  final String name;
  final int ts;

  BigItem({required this.id, required this.name, required this.ts});

  factory BigItem.fromJson(Map<String, dynamic> j) => BigItem(
        id: j['id'] as int,
        name: j['name'] as String,
        ts: j['ts'] as int,
      );
}
