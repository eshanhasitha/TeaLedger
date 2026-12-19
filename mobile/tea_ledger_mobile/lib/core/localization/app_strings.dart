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

    'My Requests': 'මගේ ඉල්ලීම්',

    'View my requests': 'මගේ ඉල්ලීම් බලන්න',
    'View collection details': 'තේ එකතු කිරීමේ විස්තර බලන්න',
    'Collection Detail': 'තේ එකතු කිරීමේ විස්තර',
    'Verified': 'තහවුරු කරන ලදී',
    'kg final weight': 'කි.ග්‍රෑ. අවසාන බර',
    'Weight breakdown': 'බර පිළිබඳ විස්තර',
    'Gross bag weight': 'මලු සහිත මුළු බර',
    'Bag tare deduction': 'මලුවල බර අඩු කිරීම',
    'Moisture deduction': 'තෙතමනය සඳහා අඩු කිරීම',
    'Other reductions': 'වෙනත් අඩු කිරීම්',
    'Net accepted weight': 'පිළිගත් ශුද්ධ බර',
    'Value': 'වටිනාකම',
    'Price applied': 'අදාළ මිල',
    'Income (posted to passbook)': 'ආදායම (පාස්පොතට ඇතුළත් කර ඇත)',
    'Collection income': 'තේ එකතු කිරීමේ ආදායම',
    'View in passbook': 'පාස්පොතේ බලන්න',
    'Collected by {collector}': '{collector} විසින් එකතු කරන ලදී',
    'Collector information unavailable.': 'තේ එකතු කරන්නාගේ තොරතුරු නොමැත.',
    'Loading collection details...': 'තේ එකතු කිරීමේ විස්තර ලබා ගනිමින්...',
    'Unable to load collection details': 'තේ එකතු කිරීමේ විස්තර ලබා ගත නොහැක',
    'Weight verification is pending. Final weight and income will appear after processing.':
        'බර තහවුරු කිරීම තවම සිදු කර නොමැත. එය අවසන් වූ පසු අවසාන බර සහ ආදායම පෙන්වනු ලැබේ.',
    'This collection has been cancelled.': 'මෙම තේ එකතු කිරීම අවලංගු කර ඇත.',
    'The amount shown uses the price recorded for this collection.':
        'පෙන්වා ඇති මුදල මෙම තේ එකතු කිරීම සඳහා සටහන් කළ මිල අනුව වේ.',
    'Passbook posting has not been confirmed.':
        'පාස්පොතට ඇතුළත් කිරීම තවම තහවුරු කර නොමැත.',
    'Synced': 'සමමුහුර්ත කර ඇත',

    'View all requests': 'සියලු ඉල්ලීම් බලන්න',

    'All': 'සියල්ල',

    'Pending': 'පොරොත්තුවෙන්',

    'Accepted': 'පිළිගෙන ඇත',

    'Collected': 'එකතු කර ඇත',

    'Rejected': 'ප්‍රතික්ෂේප කර ඇත',

    'Cancelled': 'අවලංගු කර ඇත',

    'Not Collected': 'එකතු කර නැත',

    'Request': 'ඉල්ලීම',

    'Estimated quantity': 'ඇස්තමේන්තුගත ප්‍රමාණය',

    'Estimated': 'ඇස්තමේන්තුව',

    'Submitted': 'යොමු කර ඇත',

    'Today': 'අද',

    'Accepted by': 'පිළිගත්තේ',

    'Collected & weighed': 'එකතු කර බර මැන ඇත',

    'Waiting for collector': 'තේ එකතු කරන්නා බලාපොරොත්තුවෙන්',

    'Waiting for acceptance': 'පිළිගැනීම බලාපොරොත්තුවෙන්',

    'Earlier requests': 'පෙර ඉල්ලීම්',

    'Other requests': 'අනෙකුත් ඉල්ලීම්',

    'Collector note': 'තේ එකතු කරන්නාගේ සටහන',

    'Final weight': 'අවසන් බර',

    'bag': 'මල්ල',

    'bags': 'මලු',

    'Loading requests...': 'ඉල්ලීම් පූරණය වෙමින්...',

    'Unable to load your requests.': 'ඔබගේ ඉල්ලීම් පූරණය කළ නොහැක.',

    'No requests found': 'ඉල්ලීම් හමු නොවීය',

    'No requests match this filter.': 'මෙම පෙරහනට ගැළපෙන ඉල්ලීම් නොමැත.',

    'Your tea-ready requests will appear here.':
        'ඔබගේ තේ එකතු කිරීමේ ඉල්ලීම් මෙහි පෙන්වනු ඇත.',

    'Time unavailable': 'වේලාව ලබා ගත නොහැක',

    'Acceptance details unavailable': 'පිළිගැනීමේ තොරතුරු ලබා ගත නොහැක',

    'Tea-ready request submitted successfully.':
        'තේ එකතු කිරීමේ ඉල්ලීම සාර්ථකව යොමු කරන ලදී.',
    'Request sent': 'ඉල්ලීම යොමු කරන ලදී',

    'Request ID': 'ඉල්ලීම් අංකය',

    'Bags': 'මලු',

    'Status': 'තත්ත්වය',

    'Back to home': 'මුල් පිටුවට යන්න',

    '{collector} has been notified about your request.':
        'ඔබගේ ඉල්ලීම පිළිබඳව {collector} වෙත දැනුම් දී ඇත.',

    'Your collector has been notified about your request.':
        'ඔබගේ ඉල්ලීම පිළිබඳව තේ එකතු කරන්නාට දැනුම් දී ඇත.',

    'You can track acceptance and collection updates in My Requests.':
        'ඉල්ලීම පිළිගැනීම සහ තේ එකතු කිරීම පිළිබඳ තොරතුරු මගේ ඉල්ලීම් තුළින් බැලිය හැක.',

    'You will get a notification when your collector accepts or collects.':
        'තේ එකතු කරන්නා ඔබගේ ඉල්ලීම පිළිගත් විට හෝ තේ එකතු කළ විට ඔබට දැනුම්දීමක් ලැබෙනු ඇත.',
  };

  static String of(BuildContext context, String text) {
    final locale = Localizations.localeOf(context);

    if (locale.languageCode == 'si') {
      return _sinhala[text] ?? text;
    }

    return text;
  }
}
