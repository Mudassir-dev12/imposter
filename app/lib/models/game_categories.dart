/// Centralized category model and registry for both Pass & Play and Play on Wi-Fi.
class GameCategory {
  final String id;
  final String displayName;
  final String emoji;

  const GameCategory({
    required this.id,
    required this.displayName,
    required this.emoji,
  });
}

class GameCategories {
  static const List<GameCategory> all = [
    GameCategory(id: 'Animals', displayName: 'Animals', emoji: '🦁'),
    GameCategory(id: 'Food & Drink', displayName: 'Food & Drink', emoji: '🍕'),
    GameCategory(id: 'Sports & Games', displayName: 'Sports & Games', emoji: '⚽'),
    GameCategory(id: 'Countries & Cities', displayName: 'Countries & Cities', emoji: '🌍'),
    GameCategory(id: 'Occupations', displayName: 'Occupations', emoji: '👷'),
    GameCategory(id: 'Household Objects', displayName: 'Household Objects', emoji: '🏠'),
    GameCategory(id: 'Vehicles & Transport', displayName: 'Vehicles & Transport', emoji: '🚗'),
    GameCategory(id: 'Nature & Geography', displayName: 'Nature & Geography', emoji: '🌲'),
    GameCategory(id: 'Musical Instruments', displayName: 'Musical Instruments', emoji: '🎸'),
    GameCategory(id: 'Science & Technology', displayName: 'Science & Technology', emoji: '💻'),
    GameCategory(id: 'Movies & Fiction', displayName: 'Movies & Fiction', emoji: '🎬'),
    GameCategory(id: 'Clothing & Fashion', displayName: 'Clothing & Fashion', emoji: '👗'),
    GameCategory(id: 'Famous People', displayName: 'Famous People', emoji: '👑'),
    GameCategory(id: 'Brands & Logos', displayName: 'Brands & Logos', emoji: '🏷️'),
    GameCategory(id: 'Colors & Shapes', displayName: 'Colors & Shapes', emoji: '🎨'),
  ];

  static final Map<String, String> categoryEmojis = {
    for (final c in all) c.id: c.emoji,
  };

  static final List<String> allCategoryIds = all.map((c) => c.id).toList();

  static String getEmoji(String? categoryId) {
    if (categoryId == null || categoryId.toLowerCase() == 'random') return '🎲';
    return categoryEmojis[categoryId] ?? '📦';
  }

  static String getDisplayName(String? categoryId) {
    if (categoryId == null || categoryId.toLowerCase() == 'random') {
      return 'Random Category';
    }
    return categoryId;
  }
}

