class InventoryItem {
  const InventoryItem(this.name, {this.photo});

  final String name;
  final String? photo;

  factory InventoryItem.fromJson(Object? value) {
    if (value is String) return InventoryItem(value);
    final fields = value as Map<String, dynamic>;
    return InventoryItem(
      fields['name'] as String,
      photo: fields['photo'] as String?,
    );
  }

  Object toJson() => photo == null ? name : {'name': name, 'photo': photo};
}
