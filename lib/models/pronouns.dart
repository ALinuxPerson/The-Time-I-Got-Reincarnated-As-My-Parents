/// Pronouns for the child, who is the player reborn, based on the chosen sex.
enum Pronouns {
  he('he', 'him', 'his'),
  she('she', 'her', 'her'),
  they('they', 'them', 'their');

  const Pronouns(this.subject, this.object, this.possessive);

  final String subject;
  final String object;
  final String possessive;

  /// Non-binary, undisclosed and unknown values all use they/them.
  static Pronouns fromSex(String sex) => switch (sex) {
    'Male' => Pronouns.he,
    'Female' => Pronouns.she,
    _ => Pronouns.they,
  };

  /// Fills a template. `{they}`, `{them}` and `{their}` name a pronoun
  /// (capitalise the token to capitalise the word). `{want|wants}` picks the
  /// form agreeing with "they" on the left, with "he" or "she" on the right.
  String fill(String template) {
    return template.replaceAllMapped(RegExp(r'\{([^{}]*)\}'), (match) {
      final token = match[1]!;
      final forms = token.split('|');
      if (forms.length == 2) {
        return this == Pronouns.they ? forms[0] : forms[1];
      }
      final word = switch (token.toLowerCase()) {
        'they' => subject,
        'them' => object,
        'their' => possessive,
        _ => throw ArgumentError.value(token, 'template', 'Unknown token'),
      };
      return token.startsWith('T')
          ? '${word[0].toUpperCase()}${word.substring(1)}'
          : word;
    });
  }
}
