import 'package:material_ui/material_ui.dart';

import 'urdu_strings.dart';

String tr(BuildContext context, String text) {
  if (Localizations.localeOf(context).languageCode != 'ur') return text;
  return translateUrdu(text);
}

/// Translates app-owned labels; unknown/user-authored content is kept intact.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
  });
  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  @override
  Widget build(BuildContext context) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final translated = tr(context, data);
    final hasUrdu = RegExp(r'[\u0600-\u06FF]').hasMatch(translated);
    return Text(
      translated,
      style: urdu && hasUrdu
          ? (style ?? const TextStyle()).copyWith(
              fontFamily: 'JameelNoori',
              fontFamilyFallback: const ['DMSans'],
              fontSize: (style?.fontSize ?? 14) < 16 ? 16 : style?.fontSize,
              height: 1.8,
              letterSpacing: 0,
            )
          : (style ?? const TextStyle()).copyWith(fontFamily: 'DMSans'),
      textAlign: textAlign,
      strutStyle: strutStyle,
      locale: locale,
      textDirection: textDirection,
      softWrap: softWrap,
      overflow: overflow,
      maxLines: maxLines,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel == null
          ? null
          : tr(context, semanticsLabel!),
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }
}
