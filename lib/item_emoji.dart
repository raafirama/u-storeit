// Match whole words so "keyboard" and "keys" can have different icons.
String itemEmoji(String name) {
  const icons = {
    'watch': '⌚',
    'keys': '🔑',
    'key': '🔑',
    'charger': '🔌',
    'adapter': '🔌',
    'cable': '🔌',
    'usb': '💾',
    'keyboard': '⌨️',
    'phone': '📱',
    'camera': '📷',
    'notebook': '📓',
    'book': '📚',
    'books': '📚',
    'pencil': '✏️',
    'pen': '🖊️',
    'glasses': '👓',
    'headphones': '🎧',
    'earbuds': '🎧',
    'remote': '📺',
    'shirt': '👕',
    'shoes': '👟',
    'battery': '🔋',
    'cards': '🃏',
    'badge': '🪪',
    'tape': '📏',
    'scissors': '✂️',
    'wallet': '👛',
    'bottle': '🧴',
    'laptop': '💻',
  };
  for (final word in name.toLowerCase().split(RegExp(r'[^a-z0-9]+')).reversed) {
    final icon = icons[word];
    if (icon != null) return icon;
  }
  return '📦';
}
