class EmotionService {
  // Detectar emoción del mensaje
  static String detectEmotion(String text) {
    final lowerText = text.toLowerCase();
    
    // Emociones felices
    if (_containsAny(lowerText, [
      'feliz', 'alegre', 'contento', 'genial', 'excelente', 'bien',
      'jaja', 'jeje', 'wow', 'increíble', 'amor', 'amo', 'quiero',
      '😊', '😁', '😄', '😃', '🥰', '😍', '❤️', '💕', '💖', '🎉', '🎊',
      '👍', '✨', '⭐', '🌟', '💫', '😎', '🤗', '😘'
    ])) {
      return 'happy';
    }
    
    // Emociones tristes
    if (_containsAny(lowerText, [
      'triste', 'mal', 'deprimido', 'llorar', 'lloro', 'pena', 'solo',
      'soledad', 'horrible', 'terrible', 'awful',
      '😢', '😭', '😔', '☹️', '🙁', '😞', '😿', '💔', '😩', '😫'
    ])) {
      return 'sad';
    }
    
    // Emociones de enojo
    if (_containsAny(lowerText, [
      'enojado', 'molesto', 'furioso', 'rabia', 'odio', 'enojo',
      'irritado', 'fastidiado', 'maldito',
      '😠', '😡', '🤬', '😤', '💢', '👿', '😾'
    ])) {
      return 'angry';
    }
    
    // Emociones de sorpresa
    if (_containsAny(lowerText, [
      'sorprendido', 'sorpresa', 'wow', 'guau', 'increíble', 'impresionante',
      'no puede ser', 'en serio', 'qué',
      '😲', '😮', '😯', '🤯', '😱', '🙀', '‼️', '⁉️'
    ])) {
      return 'surprised';
    }
    
    // Emociones de miedo
    if (_containsAny(lowerText, [
      'miedo', 'terror', 'asustado', 'pánico', 'nervioso', 'preocupado',
      '😨', '😰', '😱', '🙀', '😧', '😦'
    ])) {
      return 'fear';
    }
    
    // Emociones de amor/cariño
    if (_containsAny(lowerText, [
      'te amo', 'te quiero', 'amor', 'cariño', 'beso', 'abrazo',
      '❤️', '💕', '💖', '💗', '💓', '💝', '💘', '😘', '😍', '🥰',
      '💋', '🤗', '💑', '💏'
    ])) {
      return 'love';
    }
    
    // Emociones de risa
    if (_containsAny(lowerText, [
      'jajaja', 'jajaj', 'jeje', 'jiji', 'lol', 'jsjsjs', 'risa',
      '😂', '🤣', '😆', '😹'
    ])) {
      return 'laugh';
    }
    
    // Emociones de pensamiento
    if (_containsAny(lowerText, [
      'pensando', 'hmm', 'mmm', 'tal vez', 'quizás', 'no sé',
      '🤔', '💭', '🧐'
    ])) {
      return 'thinking';
    }
    
    return 'neutral';
  }
  
  // Obtener color según emoción
  static Map<String, dynamic> getEmotionStyle(String emotion) {
    switch (emotion) {
      case 'happy':
        return {
          'color': 0xFFFFF9C4, // Amarillo claro
          'textColor': 0xFF000000,
          'icon': '😊',
        };
      case 'sad':
        return {
          'color': 0xFFBBDEFB, // Azul claro
          'textColor': 0xFF000000,
          'icon': '😢',
        };
      case 'angry':
        return {
          'color': 0xFFFFCDD2, // Rojo claro
          'textColor': 0xFF000000,
          'icon': '😠',
        };
      case 'surprised':
        return {
          'color': 0xFFE1BEE7, // Púrpura claro
          'textColor': 0xFF000000,
          'icon': '😮',
        };
      case 'fear':
        return {
          'color': 0xFFB0BEC5, // Gris azulado
          'textColor': 0xFF000000,
          'icon': '😰',
        };
      case 'love':
        return {
          'color': 0xFFF8BBD0, // Rosa claro
          'textColor': 0xFF000000,
          'icon': '❤️',
        };
      case 'laugh':
        return {
          'color': 0xFFFFF59D, // Amarillo brillante
          'textColor': 0xFF000000,
          'icon': '😂',
        };
      case 'thinking':
        return {
          'color': 0xFFE0E0E0, // Gris claro
          'textColor': 0xFF000000,
          'icon': '🤔',
        };
      default: // neutral
        return {
          'color': 0xFFE0E0E0, // Gris
          'textColor': 0xFF000000,
          'icon': '',
        };
    }
  }
  
  // Helper method
  static bool _containsAny(String text, List<String> keywords) {
    return keywords.any((keyword) => text.contains(keyword));
  }
}