import 'package:flutter/widgets.dart';

class AppStrings {
  AppStrings._();

  static const Map<String, String> _sinhala = {
    'Profile': 'පැතිකඩ',
    'Farmer ID': 'ගොවි අංකය',
    'Active': 'සක්‍රීය',
    'Inactive': 'අක්‍රීය',

    'Phone': 'දුරකථන අංකය',
    'Address': 'ලිපිනය',
    'Land': 'ඉඩම් ප්‍රමාණය',
    'My collector': 'මගේ තේ එකතු කරන්නා',

    'acres': 'අක්කර',
    'Language': 'භාෂාව',

    'Change password': 'මුරපදය වෙනස් කරන්න',
    'Log out': 'ඉවත් වන්න',
    'Cancel': 'අවලංගු කරන්න',

    'Are you sure you want to log out?': 'ඔබට ඉවත් වීමට අවශ්‍ය බව විශ්වාසද?',

    'Not available': 'ලබා ගත නොහැක',
    'Not assigned': 'පවරා නැත',

    'Loading profile...': 'පැතිකඩ පූරණය වෙමින්...',
    'Unable to load profile.': 'පැතිකඩ පූරණය කළ නොහැක.',

    'Unable to save language.': 'භාෂාව සුරැකීමට නොහැක.',

    'Unable to log out.': 'ඉවත් වීමට නොහැක.',

    'Try again': 'නැවත උත්සාහ කරන්න',

    'Home': 'මුල් පිටුව',
    'Passbook': 'පාස් පොත',
    'Earnings': 'ආදායම',
    'Finance': 'මූල්‍ය',
    'Settlement': 'පියවීම්',
    'Settlements': 'පියවීම්',

    'Notifications': 'දැනුම්දීම්',
    'Tea Ready': 'තේ සූදානම්',
    'Back': 'ආපසු',
  };

  static String of(BuildContext context, String text) {
    final locale = Localizations.localeOf(context);

    if (locale.languageCode == 'si') {
      return _sinhala[text] ?? text;
    }

    return text;
  }
}
