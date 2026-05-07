class CommunicationIcon {
  final String id;
  final String label;
  final String category;
  final String emoji;
  final String? expandedText;

  const CommunicationIcon({
    required this.id,
    required this.label,
    required this.category,
    required this.emoji,
    this.expandedText,
  });

  static List<CommunicationIcon> get allIcons => [
        // ── Needs ──────────────────────────────────────────────────────────
        const CommunicationIcon(id: 'hungry', label: 'Hungry', category: 'needs', emoji: '🍎', expandedText: 'I want food'),
        const CommunicationIcon(id: 'thirsty', label: 'Thirsty', category: 'needs', emoji: '💧', expandedText: 'I want water'),
        const CommunicationIcon(id: 'bathroom', label: 'Bathroom', category: 'needs', emoji: '🚻', expandedText: 'I need the bathroom'),
        const CommunicationIcon(id: 'tired', label: 'Tired', category: 'needs', emoji: '😴', expandedText: 'I want to rest'),
        const CommunicationIcon(id: 'help', label: 'Help', category: 'needs', emoji: '🙋', expandedText: 'I need help'),
        const CommunicationIcon(id: 'pain', label: 'Hurt', category: 'needs', emoji: '🤕', expandedText: 'I feel hurt'),
        const CommunicationIcon(id: 'quiet', label: 'Quiet', category: 'needs', emoji: '🤫', expandedText: 'I need quiet'),
        const CommunicationIcon(id: 'break', label: 'Break', category: 'needs', emoji: '⏸️', expandedText: 'I want a break'),

        // ── Emotions ───────────────────────────────────────────────────────
        const CommunicationIcon(id: 'happy', label: 'Happy', category: 'emotions', emoji: '😊', expandedText: 'I feel happy'),
        const CommunicationIcon(id: 'sad', label: 'Sad', category: 'emotions', emoji: '😢', expandedText: 'I feel sad'),
        const CommunicationIcon(id: 'angry', label: 'Angry', category: 'emotions', emoji: '😠', expandedText: 'I feel angry'),
        const CommunicationIcon(id: 'scared', label: 'Scared', category: 'emotions', emoji: '😨', expandedText: 'I feel scared'),
        const CommunicationIcon(id: 'excited', label: 'Excited', category: 'emotions', emoji: '🤩', expandedText: 'I feel excited'),
        const CommunicationIcon(id: 'overwhelmed', label: 'Too Much', category: 'emotions', emoji: '😵', expandedText: 'This is too much'),

        // ── Actions ────────────────────────────────────────────────────────
        const CommunicationIcon(id: 'play', label: 'Play', category: 'actions', emoji: '🎮', expandedText: 'I want to play'),
        const CommunicationIcon(id: 'stop', label: 'Stop', category: 'actions', emoji: '✋', expandedText: 'Please stop'),
        const CommunicationIcon(id: 'go', label: 'Go', category: 'actions', emoji: '🏃', expandedText: 'I want to go'),
        const CommunicationIcon(id: 'yes', label: 'Yes', category: 'actions', emoji: '✅', expandedText: 'Yes'),
        const CommunicationIcon(id: 'no', label: 'No', category: 'actions', emoji: '❌', expandedText: 'No'),
        const CommunicationIcon(id: 'more', label: 'More', category: 'actions', emoji: '➕', expandedText: 'I want more'),

        // ── People ─────────────────────────────────────────────────────────
        const CommunicationIcon(id: 'mom', label: 'Mom', category: 'people', emoji: '👩', expandedText: 'I want Mom'),
        const CommunicationIcon(id: 'dad', label: 'Dad', category: 'people', emoji: '👨', expandedText: 'I want Dad'),
        const CommunicationIcon(id: 'teacher', label: 'Teacher', category: 'people', emoji: '👩‍🏫', expandedText: 'I want my teacher'),
        const CommunicationIcon(id: 'friend', label: 'Friend', category: 'people', emoji: '🧒', expandedText: 'I want my friend'),
      ];

  static List<CommunicationIcon> byCategory(String category) =>
      allIcons.where((i) => i.category == category).toList();

  static List<String> get categories =>
      ['needs', 'emotions', 'actions', 'people'];
}
