class Client {
  final Object? id;
  final DateTime? createdAt;

  String name;
  String age;
  String number;
  String height;
  String weight;

  Client({
    this.id,
    this.createdAt,
    required this.name,
    required this.age,
    required this.number,
    required this.height,
    required this.weight,
  });

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'],
      createdAt: _parseDate(map['created_at']),
      name: '${map['name'] ?? ''}',
      age: '${map['age'] ?? ''}',
      number: '${map['phone'] ?? ''}',
      height: '${map['height'] ?? ''}',
      weight: '${map['weight'] ?? ''}',
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    if (value is String) return DateTime.tryParse(value)?.toLocal();
    return null;
  }

  Map<String, dynamic> toMap() {
    final parsedAge = int.tryParse(age.trim());
    final parsedHeight = double.tryParse(height.trim());
    final parsedWeight = double.tryParse(weight.trim());

    if (parsedAge == null) {
      throw const FormatException('Age must be a valid number.');
    }
    if (parsedHeight == null) {
      throw const FormatException('Height must be a valid number.');
    }
    if (parsedWeight == null) {
      throw const FormatException('Weight must be a valid number.');
    }

    return {
      'name': name.trim(),
      'age': parsedAge,
      'phone': number.trim(),
      'height': parsedHeight,
      'weight': parsedWeight,
    };
  }
}
