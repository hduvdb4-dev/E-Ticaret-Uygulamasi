import 'package:flutter/services.dart';

class UnicodeTextInputFormatter extends TextInputFormatter {
  const UnicodeTextInputFormatter();

  static final RegExp _controlCharacters = RegExp(
    r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]',
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final filteredText = newValue.text.replaceAll(_controlCharacters, '');
    if (filteredText == newValue.text) {
      return newValue;
    }

    final baseOffset = _adjustOffset(
      newValue.selection.baseOffset,
      _removedCharactersBefore(newValue.text, newValue.selection.baseOffset),
      filteredText.length,
    );
    final extentOffset = _adjustOffset(
      newValue.selection.extentOffset,
      _removedCharactersBefore(newValue.text, newValue.selection.extentOffset),
      filteredText.length,
    );

    return newValue.copyWith(
      text: filteredText,
      selection: TextSelection(
        baseOffset: baseOffset,
        extentOffset: extentOffset,
      ),
      composing: TextRange.empty,
    );
  }

  int _adjustOffset(int offset, int removed, int maxLength) {
    final adjusted = offset - removed;
    if (adjusted < 0) return 0;
    if (adjusted > maxLength) return maxLength;
    return adjusted;
  }

  int _removedCharactersBefore(String text, int offset) {
    if (offset <= 0) return 0;
    final safeOffset = offset > text.length ? text.length : offset;
    return _controlCharacters
        .allMatches(text.substring(0, safeOffset))
        .length;
  }
}
