import 'package:flutter/material.dart';

/// Lightweight English/Sinhala localization used by InsureDrive.
///
/// English remains the canonical source string so existing business logic does
/// not need to change. UI widgets translate those source strings at render time.
class AppLocalizations {
  const AppLocalizations._();

  static const Locale english = Locale('en');
  static const Locale sinhala = Locale('si');
  static const supportedLocales = <Locale>[english, sinhala];

  static bool isSinhala(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'si';

  static String of(BuildContext context, String englishText) {
    if (!isSinhala(context)) return englishText;
    final exact = _si[englishText];
    if (exact != null) return exact;
    return _translateDynamic(englishText);
  }

  static String _translateDynamic(String value) {
    var result = value;

    // Translate common embedded role/status words in dynamic labels.
    const replacements = <String, String>{
      'Administrator': 'පරිපාලක',
      'Insurance Officer': 'රක්ෂණ නිලධාරී',
      'Vehicle Owner': 'වාහන හිමිකරු',
      'Owner': 'හිමිකරු',
      'Officer': 'නිලධාරී',
      'Admin': 'පරිපාලක',
      'Active': 'සක්‍රීය',
      'Inactive': 'අක්‍රීය',
      'Suspended': 'අත්හිටුවා ඇත',
      'Successful': 'සාර්ථක',
      'Failed': 'අසාර්ථක',
      'System': 'පද්ධතිය',
    'Edit': 'සංස්කරණය කරන්න',
    'All providers': 'සියලු රක්ෂණ සමාගම්',
    'Load more policies': 'තවත් රක්ෂණ ඔප්පු පෙන්වන්න',
    'Void policy?': 'රක්ෂණ ඔප්පුව අවලංගු කරන්නද?',
    'Automatic reminders are designed for 10, 7, 3 and 1 day(s) before expiry, the expiry day, and a one-time expired alert.': 'ස්වයංක්‍රීය මතක් කිරීම් කල් ඉකුත්වීමට පෙර දින 10, 7, 3 සහ 1 දී, කල් ඉකුත්වන දිනයේ සහ එක් වරක් කල් ඉකුත් වූ දැනුම්දීමක් ලෙස සකසා ඇත.',
    'Detailed breakdowns are based on the currently loaded paginated records; dashboard totals come from secure PostgreSQL metrics.': 'විස්තරාත්මක බෙදීම් දැනට පූරණය කර ඇති පිටුගත වාර්තා මත පදනම් වන අතර මුල් පුවරුවේ එකතුව ආරක්ෂිත PostgreSQL මිනුම් වලින් ලබා ගනී.',
    'New accounts may be created as Vehicle Owner or Insurance Officer. Administrator promotion is a separate protected action.': 'නව ගිණුම් වාහන හිමිකරු හෝ රක්ෂණ නිලධාරී ලෙස සාදා ගත හැක. පරිපාලක භූමිකාවට උසස් කිරීම වෙනම ආරක්ෂිත ක්‍රියාවකි.',
    'Sri Lankan Rupee (LKR) is used for all premiums.': 'සියලු වාරික සඳහා ශ්‍රී ලංකා රුපියල් (LKR) භාවිතා වේ.',
    'Asia/Colombo': 'Asia/Colombo',
    'Expires': 'කල් ඉකුත් වන දිනය',
      'Unknown user': 'නොදන්නා පරිශීලක',
      'Not set': 'සකසා නැත',
      'Not recorded': 'වාර්තා කර නැත',
      'days': 'දින',
      'day': 'දින',
      'vehicles': 'වාහන',
      'vehicle': 'වාහනය',
      'policies': 'රක්ෂණ ඔප්පු',
      'policy': 'රක්ෂණ ඔප්පුව',
      'unread': 'නොකියවූ',
      'notification records': 'දැනුම්දීම් වාර්තා',
      'remaining': 'ඉතිරි',
    };
    for (final entry in replacements.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }

    if (value.startsWith('Next insurance expiry:')) {
      return result.replaceFirst('Next insurance expiry:', 'ඊළඟ රක්ෂණ කල් ඉකුත්වීම:');
    }
    if (value.startsWith('Revenue Licence working-day payment deadline:')) {
      return result.replaceFirst(
        'Revenue Licence working-day payment deadline:',
        'ආදායම් බලපත්‍ර වැඩකරන දින ගෙවීම් අවසන් දිනය:',
      );
    }
    if (value.startsWith('Role:')) {
      return result.replaceFirst('Role:', 'භූමිකාව:');
    }
    if (value.startsWith('Assigned on:')) {
      return result.replaceFirst('Assigned on:', 'පවරන ලද්දේ:');
    }
    if (value.startsWith('Base role:')) {
      return result.replaceFirst('Base role:', 'මූලික භූමිකාව:');
    }
    if (value.startsWith('Delivered:')) {
      return result.replaceFirst('Delivered:', 'යවා ඇත:');
    }
    if (value.startsWith('Status:')) {
      return result.replaceFirst('Status:', 'තත්ත්වය:');
    }
    if (value.startsWith('Actor:')) {
      return result.replaceFirst('Actor:', 'ක්‍රියාකරු:');
    }
    if (value.startsWith('Target:')) {
      return result.replaceFirst('Target:', 'ඉලක්කය:');
    }
    if (value.startsWith('Entity:')) {
      return result.replaceFirst('Entity:', 'වස්තුව:');
    }
    if (value.startsWith('Renew ')) {
      return result.replaceFirst('Renew ', 'අලුත් කරන්න ');
    }
    if (value.startsWith('Void policy ') && value.contains('administrator-only action')) {
      final policyPart = value.split('?').first.replaceFirst('Void policy ', '');
      return '$policyPart රක්ෂණ ඔප්පුව අවලංගු කරන්නද? මෙය පරිපාලකයාට පමණක් කළ හැකි ක්‍රියාවකි.';
    }
    if (value.startsWith('No ') && value.endsWith(' policies found.')) {
      final filter = value.substring(3, value.length - ' policies found.'.length);
      return '${_translateDynamic(filter)} රක්ෂණ ඔප්පු හමු නොවීය.';
    }
    if (value.endsWith(' visible users')) {
      return result.replaceAll('visible users', 'පෙන්වන පරිශීලකයින්');
    }
    if (value.contains(' visible vehicle owner')) {
      return result.replaceAll('visible vehicle owners', 'පෙන්වන වාහන හිමිකරුවන්')
          .replaceAll('visible vehicle owner', 'පෙන්වන වාහන හිමිකරු');
    }
    if (value.startsWith('You are changing permissions for ')) {
      return result
          .replaceFirst('You are changing permissions for ', 'ඔබ ප්‍රවේශ අවසර වෙනස් කරන්නේ: ')
          .replaceAll('Base role:', 'මූලික භූමිකාව:');
    }
    if (value.startsWith('Login Activity •')) {
      return result.replaceFirst('Login Activity', 'පිවිසුම් ක්‍රියාකාරකම්');
    }
    if (value.contains('within the 10-day reminder window')) {
      return result.replaceAll(
        'within the 10-day reminder window',
        'දින 10 මතක් කිරීමේ කාල සීමාව තුළ',
      );
    }
    if (value.endsWith(' day(s) remaining')) {
      return value.replaceAll(' day(s) remaining', ' දින ඉතිරි');
    }
    if (value.endsWith(' day(s) overdue')) {
      return value.replaceAll(' day(s) overdue', ' දින ප්‍රමාදයි');
    }
    if (value.startsWith('Estimated Due Date:')) {
      return value.replaceFirst('Estimated Due Date:', 'ඇස්තමේන්තුගත නියමිත දිනය:');
    }
    if (value.startsWith('Expires:')) {
      return value.replaceFirst('Expires:', 'කල් ඉකුත් වන දිනය:');
    }
    return result;
  }

  static const Map<String, String> _si = <String, String>{
    'InsureDrive': 'InsureDrive',
    'Dashboard': 'මුල් පුවරුව',
    'Users': 'පරිශීලකයින්',
    'Customers': 'පාරිභෝගිකයින්',
    'Vehicles': 'වාහන',
    'My Vehicles': 'මගේ වාහන',
    'Policies': 'රක්ෂණ ඔප්පු',
    'My Insurance': 'මගේ රක්ෂණය',
    'Insurance': 'රක්ෂණය',
    'Expiring Soon': 'ළඟදීම කල් ඉකුත් වන',
    'Notifications': 'දැනුම්දීම්',
    'Mark as read': 'කියවූ ලෙස සලකුණු කරන්න',
    'Notification Settings': 'දැනුම්දීම් සැකසුම්',
    'Choose which InsureDrive alerts you want to receive on this device.': 'මෙම උපාංගයට ලැබිය යුතු InsureDrive දැනුම්දීම් වර්ග තෝරන්න.',
    'Notifications Allowed': 'දැනුම්දීම් සක්\u200dරීයයි',
    'Notifications Disabled': 'දැනුම්දීම් අක්\u200dරීයයි',
    'Notification permission not requested': 'දැනුම්දීම් අවසරය තවම ඉල්ලා නැත',
    'Notifications unavailable': 'දැනුම්දීම් ලබාගත නොහැක',
    'Important authorized notifications can be delivered to this device.': 'වැදගත් සහ බලයලත් දැනුම්දීම් මෙම උපාංගයට ලබා දිය හැක.',
    'Allow notifications to receive insurance, vehicle and security alerts.': 'රක්ෂණ, වාහන සහ ආරක්ෂක දැනුම්දීම් ලබා ගැනීමට දැනුම්දීම් සඳහා අවසර දෙන්න.',
    'Firebase notifications are not configured on this build yet.': 'මෙම build එක සඳහා Firebase දැනුම්දීම් තවම සකසා නැත.',
    'Notifications enabled successfully.': 'දැනුම්දීම් සාර්ථකව සක්\u200dරීය කර ඇත.',
    'Notifications are disabled in device settings.': 'උපාංග සැකසුම් තුළ දැනුම්දීම් අක්\u200dරීය කර ඇත.',
    'Enable Notifications': 'දැනුම්දීම් සක්\u200dරීය කරන්න',
    'Open Settings': 'සැකසුම් විවෘත කරන්න',
    'Refresh notification status': 'දැනුම්දීම් තත්ත්වය නැවත පරීක්ෂා කරන්න',
    'Notification Categories': 'දැනුම්දීම් වර්ග',
    'Insurance Reminders': 'රක්ෂණ මතක් කිරීම්',
    '10, 7, 3 and 1 day reminders, expiry day and expired follow-up.': 'දින 10, 7, 3 සහ 1 පෙර මතක් කිරීම්, කල් ඉකුත් වන දිනය සහ කල් ඉකුත් වූ පසු මතක් කිරීම.',
    'Vehicle Updates': 'වාහන යාවත්කාලීන කිරීම්',
    'Vehicle assignment and important vehicle changes.': 'වාහන පැවරීම් සහ වැදගත් වාහන වෙනස්කම්.',
    'Vehicle assignment, Revenue Licence, emission and fitness reminders.': 'වාහන පැවරීම්, ආදායම් බලපත්‍ර, වායු විමෝචන සහ යෝග්‍යතා සහතික මතක් කිරීම්.',
    'Policy Updates': 'රක්ෂණ ඔප්පු යාවත්කාලීන කිරීම්',
    'Policy creation, renewal, update and status changes.': 'රක්ෂණ ඔප්පු සෑදීම, අලුත් කිරීම, යාවත්කාලීන කිරීම සහ තත්ත්ව වෙනස්කම්.',
    'Security Alerts': 'ආරක්ෂක දැනුම්දීම්',
    'Important account, access and security changes.': 'වැදගත් ගිණුම්, ප්\u200dරවේශ සහ ආරක්ෂක වෙනස්කම්.',
    'General Notifications': 'සාමාන්\u200dය දැනුම්දීම්',
    'Other non-urgent InsureDrive information.': 'අනෙකුත් හදිසි නොවන InsureDrive තොරතුරු.',
    'Notification Test': 'දැනුම්දීම් පරීක්ෂණය',
    'Tests are delivered only to the current authenticated administrator account.': 'පරීක්ෂණ දැනුම්දීම් යවනු ලබන්නේ දැනට සත්\u200dයාපිත පරිපාලක ගිණුමට පමණි.',
    'Test Insurance Reminder': 'රක්ෂණ මතක් කිරීම පරීක්ෂා කරන්න',
    'Test Vehicle Assignment': 'වාහන පැවරීම පරීක්ෂා කරන්න',
    'Test Security Alert': 'ආරක්ෂක දැනුම්දීම පරීක්ෂා කරන්න',
    'Notification Privacy': 'දැනුම්දීම් පෞද්ගලිකත්වය',
    'Push notifications use short, privacy-conscious messages. Sensitive details are loaded only after authentication and RLS checks inside InsureDrive.': 'Push දැනුම්දීම් සඳහා කෙටි සහ පෞද්ගලිකත්වය සුරකින පණිවිඩ භාවිතා කරයි. සංවේදී විස්තර පෙන්වන්නේ InsureDrive තුළ සත්\u200dයාපනය සහ RLS පරීක්ෂාවෙන් පසුව පමණි.',
    'Test notification requested.': 'පරීක්ෂණ දැනුම්දීම ඉල්ලා ඇත.',
    'Unable to send test notification.': 'පරීක්ෂණ දැනුම්දීම යැවීමට නොහැකි විය.',
    'Allow InsureDrive to notify you about insurance expiry dates, policy renewals, vehicle updates, security events, and other important account information.': 'රක්ෂණ කල් ඉකුත් වීම, රක්ෂණ අලුත් කිරීම්, වාහන යාවත්කාලීන කිරීම්, ආරක්ෂක සිදුවීම් සහ වැදගත් ගිණුම් තොරතුරු පිළිබඳව ඔබට දැනුම් දීමට InsureDrive වෙත අවසර දෙන්න.',
    'Not Now': 'දැනට නොවේ',
    'Allow Notifications': 'දැනුම්දීම් සක්\u200dරීය කරන්න',
    'Insurance Reminder': 'රක්ෂණ මතක් කිරීම',
    'Policy Expiring': 'රක්ෂණය කල් ඉකුත් වීමට ආසන්නයි',
    'Vehicle Assigned': 'වාහනය පවරා ඇත',
    'Security Alert': 'ආරක්ෂක දැනුම්දීම',
    'Reports': 'වාර්තා',
    'Access Privileges': 'ප්‍රවේශ අවසර',
    'Login Activity': 'පිවිසුම් ක්‍රියාකාරකම්',
    'Audit Logs': 'විගණන සටහන්',
    'Settings': 'සැකසුම්',
    'Profile': 'පැතිකඩ',
    'My Profile': 'මගේ පැතිකඩ',
    'Logout': 'පිටවීම',
    'Sign out': 'පිටවන්න',
    'Sign in': 'පිවිසෙන්න',
    'Sign in to continue': 'ඉදිරියට යාමට පිවිසෙන්න',
    'Email': 'විද්‍යුත් තැපෑල',
    'Password': 'මුරපදය',
    'Show password': 'මුරපදය පෙන්වන්න',
    'Hide password': 'මුරපදය සඟවන්න',
    'Enter a valid email address': 'වලංගු විද්‍යුත් තැපැල් ලිපිනයක් ඇතුළත් කරන්න',
    'Enter your password': 'ඔබගේ මුරපදය ඇතුළත් කරන්න',
    'Administrator': 'පරිපාලක',
    'Insurance Officer': 'රක්ෂණ නිලධාරී',
    'Vehicle Owner': 'වාහන හිමිකරු',
    'Admin': 'පරිපාලක',
    'Officer': 'නිලධාරී',
    'Owner': 'හිමිකරු',
    'Active': 'සක්‍රීය',
    'Inactive': 'අක්‍රීය',
    'Suspended': 'අත්හිටුවා ඇත',
    'Personal Information': 'පුද්ගලික තොරතුරු',
    'Personal': 'පුද්ගලික',
    'Account': 'ගිණුම',
    'Security': 'ආරක්ෂාව',
    'Resources': 'සම්පත්',
    'Address': 'ලිපිනය',
    'Emergency Contact': 'හදිසි සම්බන්ධතා',
    'Full Name': 'සම්පූර්ණ නම',
    'Name': 'නම',
    'NIC': 'ජාතික හැඳුනුම්පත් අංකය',
    'NIC Number': 'ජාතික හැඳුනුම්පත් අංකය',
    'Date of Birth': 'උපන් දිනය',
    'Date of birth': 'උපන් දිනය',
    'Gender': 'ස්ත්‍රී/පුරුෂ භාවය',
    'Mobile': 'ජංගම දුරකථනය',
    'Mobile Number': 'ජංගම දුරකථන අංකය',
    'Phone': 'දුරකථනය',
    'Alternative Phone': 'විකල්ප දුරකථනය',
    'Alternative phone': 'විකල්ප දුරකථනය',
    'Preferred Language': 'කැමති භාෂාව',
    'Preferred language': 'කැමති භාෂාව',
    'Address Line 1': 'ලිපින පේළිය 1',
    'Address line 1': 'ලිපින පේළිය 1',
    'Address Line 2': 'ලිපින පේළිය 2',
    'Address line 2': 'ලිපින පේළිය 2',
    'City / Town': 'නගරය',
    'Province': 'පළාත',
    'District': 'දිස්ත්‍රික්කය',
    'Postal Code': 'තැපැල් කේතය',
    'Postal code': 'තැපැල් කේතය',
    'Emergency Contact Name': 'හදිසි සම්බන්ධතා නම',
    'Emergency Contact Number': 'හදිසි සම්බන්ධතා අංකය',
    'Profile Photo URL (optional)': 'පැතිකඩ ඡායාරූප URL (විකල්ප)',
    'Role': 'භූමිකාව',
    'Status': 'තත්ත්වය',
    'Member since': 'සාමාජික වූ දිනය',
    'Last updated': 'අවසන් යාවත්කාලීන කිරීම',
    'Last Activity': 'අවසන් ක්‍රියාකාරකම',
    'Smart animations': 'ස්මාර්ට් සජීවීකරණ',
    'Smooth lightweight transitions': 'සැහැල්ලු සහ සුමට මාරුවීම්',
    'Compact cards': 'සංක්ෂිප්ත කාඩ්',
    'Fit more information on screen': 'තිරයේ වැඩි තොරතුරු පෙන්වන්න',
    'Edit profile': 'පැතිකඩ සංස්කරණය කරන්න',
    'Edit Profile': 'පැතිකඩ සංස්කරණය කරන්න',
    'Save Profile': 'පැතිකඩ සුරකින්න',
    'Full name is required.': 'සම්පූර්ණ නම අවශ්‍යයි.',
    'Your role, account status and authentication email are managed securely and cannot be changed here.':
        'ඔබගේ භූමිකාව, ගිණුම් තත්ත්වය සහ සත්‍යාපන විද්‍යුත් තැපෑල ආරක්ෂිතව කළමනාකරණය වන අතර මෙතැනින් වෙනස් කළ නොහැක.',
    'Not set': 'සකසා නැත',
    'System configuration': 'පද්ධති සැකසුම්',
    'Administrative view of the Sri Lanka operating defaults and security architecture.':
        'ශ්‍රී ලංකා ක්‍රියාකාරී පෙරනිමි සහ ආරක්ෂක ව්‍යුහය පිළිබඳ පරිපාලන දර්ශනය.',
    'Currency': 'මුදල් ඒකකය',
    'Sri Lankan Rupee': 'ශ්‍රී ලංකා රුපියල',
    'Country code': 'රටේ දුරකථන කේතය',
    'Timezone': 'වේලා කලාපය',
    'Geographic defaults': 'භූගෝලීය පෙරනිමි',
    '9 provinces and 25 districts are preloaded.': 'පළාත් 9 සහ දිස්ත්‍රික්ක 25 පෙර සකසා ඇත.',
    'Expiry reminder window': 'කල් ඉකුත්වීමේ මතක් කිරීමේ කාල සීමාව',
    'Primary app reminder threshold': 'ප්‍රධාන යෙදුම් මතක් කිරීමේ සීමාව',
    'Backend': 'පසුපස පද්ධතිය',
    'Privileged operations': 'විශේෂ අවසර ක්‍රියාකාරකම්',
    'Client secrets': 'සේවාදායක රහස්',
    'Theme': 'තේමාව',
    'Language': 'භාෂාව',
    'English': 'English',
    'Sinhala': 'සිංහල',
    'Light mode': 'ආලෝක මාදිලිය',
    'Dark mode': 'අඳුරු මාදිලිය',
    'Appearance': 'පෙනුම',
    'Use light theme': 'ආලෝක තේමාව භාවිත කරන්න',
    'Use dark theme': 'අඳුරු තේමාව භාවිත කරන්න',
    'Switch to Sinhala': 'සිංහලට මාරු වන්න',
    'Switch to English': 'English වෙත මාරු වන්න',
    'Vehicle': 'වාහනය',
    'Vehicle record': 'වාහන වාර්තාව',
    'Register Vehicle': 'වාහනය ලියාපදිංචි කරන්න',
    'Register': 'ලියාපදිංචි කරන්න',
    'Add Vehicle': 'වාහනය එක් කරන්න',
    'Edit Vehicle': 'වාහනය සංස්කරණය කරන්න',
    'Vehicle Type': 'වාහන වර්ගය',
    'Registration Number': 'ලියාපදිංචි අංකය',
    'Registration Date': 'ලියාපදිංචි දිනය',
    'Make': 'නිෂ්පාදකයා',
    'Model': 'මාදිලිය',
    'Manufacture Year': 'නිෂ්පාදන වර්ෂය',
    'Vehicle Colour': 'වාහන වර්ණය',
    'Fuel Type': 'ඉන්ධන වර්ගය',
    'Chassis Number': 'චැසි අංකය',
    'Engine Number': 'එන්ජින් අංකය',
    'Search registration, owner or model': 'ලියාපදිංචි අංකය, හිමිකරු හෝ මාදිලිය සොයන්න',
    'Search registration, owner, NIC or model': 'ලියාපදිංචි අංකය, හිමිකරු, ජා.හැ.අංකය හෝ මාදිලිය සොයන්න',
    'No matching vehicles found': 'ගැළපෙන වාහන හමු නොවීය',
    'No vehicles registered yet': 'තවම වාහන ලියාපදිංචි කර නැත',
    'No vehicle data loaded yet.': 'තවම වාහන දත්ත පූරණය කර නැත.',
    'No vehicles have been registered to your account yet.\nPlease contact the Administrator to register your vehicle.':
        'ඔබගේ ගිණුමට තවම වාහනයක් ලියාපදිංචි කර නැත.\nවාහනය ලියාපදිංචි කිරීමට පරිපාලක අමතන්න.',
    'Vehicles can only be registered and assigned by an Administrator.':
        'වාහන ලියාපදිංචි කර පැවරිය හැක්කේ පරිපාලකයෙකුට පමණි.',
    'You do not have permission to add vehicles.': 'වාහන එක් කිරීමට ඔබට අවසර නැත.',
    'Owner, registration, make and model are required.': 'හිමිකරු, ලියාපදිංචි අංකය, නිෂ්පාදකයා සහ මාදිලිය අවශ්‍යයි.',
    'Unable to save vehicle.': 'වාහනය සුරැකීමට නොහැකි විය.',
    'Unable to update vehicle.': 'වාහනය යාවත්කාලීන කිරීමට නොහැකි විය.',
    'Search vehicle owners': 'වාහන හිමිකරුවන් සොයන්න',
    'No matching customers found.': 'ගැළපෙන පාරිභෝගිකයින් හමු නොවීය.',
    'Load more customers': 'තවත් පාරිභෝගිකයින් පෙන්වන්න',
    'Load more vehicles': 'තවත් වාහන පෙන්වන්න',
    'Policy': 'රක්ෂණ ඔප්පුව',
    'Policy number': 'රක්ෂණ ඔප්පු අංකය',
    'Insurance provider': 'රක්ෂණ සමාගම',
    'Cover type': 'ආවරණ වර්ගය',
    'Cover': 'ආවරණය',
    'Provider': 'සපයන්නා',
    'Premium': 'වාරික මුදල',
    'Start date': 'ආරම්භක දිනය',
    'Expiry date': 'කල් ඉකුත්වන දිනය',
    'Start': 'ආරම්භය',
    'Expiry': 'කල් ඉකුත්වීම',
    'Issue': 'නිකුත් කරන්න',
    'Issue motor policy': 'වාහන රක්ෂණ ඔප්පුව නිකුත් කරන්න',
    'Edit policy': 'රක්ෂණ ඔප්පුව සංස්කරණය කරන්න',
    'Save policy': 'රක්ෂණ ඔප්පුව සුරකින්න',
    'Search policy, vehicle or owner': 'රක්ෂණ ඔප්පුව, වාහනය හෝ හිමිකරු සොයන්න',
    'Active Policies': 'සක්‍රීය රක්ෂණ ඔප්පු',
    'Expired Policies': 'කල් ඉකුත් වූ රක්ෂණ ඔප්පු',
    'Expiring': 'කල් ඉකුත් වීමට ආසන්න',
    'Expiring soon': 'ළඟදීම කල් ඉකුත් වේ',
    'Expired': 'කල් ඉකුත් වී ඇත',
    'Renewed': 'අලුත් කර ඇත',
    'Renew': 'අලුත් කරන්න',
    'Renewals': 'අලුත් කිරීම්',
    'Request renewal': 'අලුත් කිරීම ඉල්ලන්න',
    'Renewal request submitted.': 'අලුත් කිරීමේ ඉල්ලීම යවා ඇත.',
    'New policy number': 'නව රක්ෂණ ඔප්පු අංකය',
    'New premium': 'නව වාරික මුදල',
    'Create renewal': 'අලුත් කිරීම සාදන්න',
    'Void': 'අවලංගු කරන්න',
    'Void policy': 'රක්ෂණ ඔප්පුව අවලංගු කරන්න',
    'Unable to save policy.': 'රක්ෂණ ඔප්පුව සුරැකීමට නොහැකි විය.',
    'Unable to renew policy.': 'රක්ෂණ ඔප්පුව අලුත් කිරීමට නොහැකි විය.',
    'Unable to request renewal.': 'අලුත් කිරීම ඉල්ලීමට නොහැකි විය.',
    'Unable to void policy.': 'රක්ෂණ ඔප්පුව අවලංගු කිරීමට නොහැකි විය.',
    'Enter a valid policy number, premium and date range.': 'වලංගු ඔප්පු අංකය, වාරික මුදල සහ දින පරාසය ඇතුළත් කරන්න.',
    'No policy data loaded yet.': 'තවම රක්ෂණ ඔප්පු දත්ත පූරණය කර නැත.',
    'No policies are expiring within 10 days.': 'දින 10 ඇතුළත කල් ඉකුත් වන රක්ෂණ ඔප්පු නොමැත.',
    'No insurance policies need attention right now.': 'දැනට අවධානය අවශ්‍ය රක්ෂණ ඔප්පු නොමැත.',
    'Needs attention': 'අවධානය අවශ්‍යයි',
    'View all': 'සියල්ල බලන්න',
    'No notifications yet.': 'තවම දැනුම්දීම් නොමැත.',
    'Mark all read': 'සියල්ල කියවූ ලෙස සලකුණු කරන්න',
    'Resend reminder': 'මතක් කිරීම නැවත යවන්න',
    'Reminder resend requested.': 'මතක් කිරීම නැවත යැවීම ඉල්ලා ඇත.',
    'Unable to resend reminder.': 'මතක් කිරීම නැවත යැවීමට නොහැකි විය.',
    'Insurance expires today': 'රක්ෂණය අද කල් ඉකුත් වේ',
    'Insurance expiring soon': 'රක්ෂණය ළඟදීම කල් ඉකුත් වේ',
    'Action required: policy expires today.': 'ක්‍රියාමාර්ග අවශ්‍යයි: රක්ෂණ ඔප්පුව අද කල් ඉකුත් වේ.',
    'Total Users': 'මුළු පරිශීලකයින්',
    'Vehicle Owners': 'වාහන හිමිකරුවන්',
    'Owners': 'හිමිකරුවන්',
    'Insurance Officers': 'රක්ෂණ නිලධාරීන්',
    'Officers': 'නිලධාරීන්',
    'Admins': 'පරිපාලකයින්',
    'Create': 'සාදන්න',
    'Create User': 'පරිශීලකයෙකු සාදන්න',
    'Create Account': 'ගිණුම සාදන්න',
    'Search name, email, phone or NIC': 'නම, විද්‍යුත් තැපෑල, දුරකථනය හෝ NIC සොයන්න',
    'All roles': 'සියලු භූමිකා',
    'All statuses': 'සියලු තත්ත්ව',
    'No users match the selected filters.': 'තෝරාගත් පෙරහන්වලට ගැළපෙන පරිශීලකයින් නොමැත.',
    'Load more users': 'තවත් පරිශීලකයින් පෙන්වන්න',
    'View': 'බලන්න',
    'Edit User': 'පරිශීලකයා සංස්කරණය කරන්න',
    'Edit User Profile': 'පරිශීලක පැතිකඩ සංස්කරණය කරන්න',
    'Manage Access': 'ප්‍රවේශය කළමනාකරණය කරන්න',
    'View Activity': 'ක්‍රියාකාරකම් බලන්න',
    'Change access role?': 'ප්‍රවේශ භූමිකාව වෙනස් කරන්නද?',
    'Change role': 'භූමිකාව වෙනස් කරන්න',
    'Cancel': 'අවලංගු කරන්න',
    'Activate': 'සක්‍රීය කරන්න',
    'Deactivate': 'අක්‍රීය කරන්න',
    'Activate Account': 'ගිණුම සක්‍රීය කරන්න',
    'Disable Account': 'ගිණුම අක්‍රීය කරන්න',
    'Unable to change role.': 'භූමිකාව වෙනස් කිරීමට නොහැකි විය.',
    'Unable to change account status.': 'ගිණුම් තත්ත්වය වෙනස් කිරීමට නොහැකි විය.',
    'Temporary Password': 'තාවකාලික මුරපදය',
    'Initial Role': 'ආරම්භක භූමිකාව',
    'Enter a name, valid email and password of at least 8 characters.':
        'නමක්, වලංගු විද්‍යුත් තැපෑලක් සහ අවම වශයෙන් අක්ෂර 8ක මුරපදයක් ඇතුළත් කරන්න.',
    'Unable to create user.': 'පරිශීලකයා සෑදීමට නොහැකි විය.',
    'Role and account status are managed through protected administrator actions.':
        'භූමිකාව සහ ගිණුම් තත්ත්වය ආරක්ෂිත පරිපාලක ක්‍රියා හරහා කළමනාකරණය වේ.',
    'Access privileges updated successfully.': 'ප්‍රවේශ අවසර සාර්ථකව යාවත්කාලීන කරන ලදී.',
    'Unable to update access privileges.': 'ප්‍රවේශ අවසර යාවත්කාලීන කිරීමට නොහැකි විය.',
    'You do not have permission to manage access privileges.': 'ප්‍රවේශ අවසර කළමනාකරණයට ඔබට අවසර නැත.',
    'Search user': 'පරිශීලකයා සොයන්න',
    'Select User': 'පරිශීලකයෙකු තෝරන්න',
    'Select a user to manage access privileges.': 'ප්‍රවේශ අවසර කළමනාකරණයට පරිශීලකයෙකු තෝරන්න.',
    'Base role': 'මූලික භූමිකාව',
    'Custom override': 'අභිරුචි අවසර වෙනස',
    'Reset to role default': 'භූමිකා පෙරනිමියට යළි සකසන්න',
    'Save Access Changes': 'ප්‍රවේශ වෙනස්කම් සුරකින්න',
    'Save Changes': 'වෙනස්කම් සුරකින්න',
    'Change Access Privileges?': 'ප්‍රවේශ අවසර වෙනස් කරන්නද?',
    'Confirm Changes': 'වෙනස්කම් තහවුරු කරන්න',
    'Inherited from role': 'භූමිකාවෙන් ලැබුණු',
    'Not available for this base role': 'මෙම මූලික භූමිකාවට ලබා ගත නොහැක',
    'Search user or email': 'පරිශීලකයා හෝ විද්‍යුත් තැපෑල සොයන්න',
    'Event Type': 'සිදුවීම් වර්ගය',
    'Result': 'ප්‍රතිඵලය',
    'Date Range': 'දින පරාසය',
    'All events': 'සියලු සිදුවීම්',
    'All results': 'සියලු ප්‍රතිඵල',
    'Successful': 'සාර්ථක',
    'Failed': 'අසාර්ථක',
    'No login activity matches the selected filters.': 'තෝරාගත් පෙරහන්වලට ගැළපෙන පිවිසුම් ක්‍රියාකාරකම් නොමැත.',
    'Load more activity': 'තවත් ක්‍රියාකාරකම් පෙන්වන්න',
    'Last Successful Login': 'අවසන් සාර්ථක පිවිසුම',
    'Failed Login Attempts': 'අසාර්ථක පිවිසුම් උත්සාහ',
    'Last Login IP': 'අවසන් පිවිසුම් IP',
    'Last Device': 'අවසන් උපාංගය',
    'Last Browser': 'අවසන් බ්‍රවුසරය',
    'Last Platform': 'අවසන් වේදිකාව',
    'Search user, action or entity': 'පරිශීලකයා, ක්‍රියාව හෝ වස්තුව සොයන්න',
    'Action': 'ක්‍රියාව',
    'Entity': 'වස්තුව',
    'All actions': 'සියලු ක්‍රියා',
    'All entities': 'සියලු වස්තු',
    'Clear': 'ඉවත් කරන්න',
    'No audit records match the selected filters.': 'තෝරාගත් පෙරහන්වලට ගැළපෙන විගණන සටහන් නොමැත.',
    'Load more audit logs': 'තවත් විගණන සටහන් පෙන්වන්න',
    'Close': 'වසන්න',
    'Policies by provider': 'රක්ෂණ සමාගම අනුව ඔප්පු',
    'Vehicles by district': 'දිස්ත්‍රික්කය අනුව වාහන',
    'Sri Lanka portfolio': 'ශ්‍රී ලංකා රක්ෂණ කළඹ',
    'Expiring 10d': 'දින 10 තුළ කල් ඉකුත් වන',
    'Logins Today': 'අද පිවිසුම්',
    'Failed Logins': 'අසාර්ථක පිවිසුම්',
    'You do not have permission to perform this action.': 'මෙම ක්‍රියාව සිදු කිරීමට ඔබට අවසර නැත.',
    'You do not have permission to view audit logs.': 'විගණන සටහන් බැලීමට ඔබට අවසර නැත.',
    'You do not have permission to view login activity.': 'පිවිසුම් ක්‍රියාකාරකම් බැලීමට ඔබට අවසර නැත.',
    'Try changing the search or filters.': 'සෙවුම හෝ පෙරහන් වෙනස් කර බලන්න.',
    'All': 'සියල්ල',
    'Unknown': 'නොදන්නා',
    'Not recorded': 'වාර්තා කර නැත',
    'Details not loaded': 'විස්තර පූරණය කර නැත',
    'User ID': 'පරිශීලක ID',
    'Created At': 'සාදන ලද දිනය',
    'IP': 'IP',
    'Your insurance, under control': 'ඔබගේ රක්ෂණය ඔබගේ පාලනය යටතේ',
    'Motor portfolio at a glance': 'වාහන රක්ෂණ කළඹ එකම තැනක',
    'InsureDrive system overview': 'InsureDrive පද්ධති සාරාංශය',
    'Vehicle insurance, simplified': 'වාහන රක්ෂණය සරලව',
    'Track your vehicles, policies, renewal requests and expiry alerts.': 'ඔබගේ වාහන, රක්ෂණ ඔප්පු, අලුත් කිරීමේ ඉල්ලීම් සහ කල් ඉකුත් වීමේ දැනුම්දීම් නිරීක්ෂණය කරන්න.',
    'Manage customer vehicles and policies that need operational attention.': 'ක්‍රියාකාරී අවධානය අවශ්‍ය පාරිභෝගික වාහන සහ රක්ෂණ ඔප්පු කළමනාකරණය කරන්න.',
    'Monitor users, access privileges, vehicles, policies and notification delivery.': 'පරිශීලකයින්, ප්‍රවේශ අවසර, වාහන, රක්ෂණ ඔප්පු සහ දැනුම්දීම් නිරීක්ෂණය කරන්න.',
    'Track vehicles and insurance policies.': 'වාහන සහ රක්ෂණ ඔප්පු නිරීක්ෂණය කරන්න.',
    'Central': 'මධ්‍යම',
    'Eastern': 'නැගෙනහිර',
    'North Central': 'උතුරු මැද',
    'Northern': 'උතුරු',
    'North Western': 'වයඹ',
    'Sabaragamuwa': 'සබරගමුව',
    'Southern': 'දකුණු',
    'Uva': 'ඌව',
    'Western': 'බස්නාහිර',
    'Kandy': 'මහනුවර',
    'Matale': 'මාතලේ',
    'Nuwara Eliya': 'නුවරඑළිය',
    'Ampara': 'අම්පාර',
    'Batticaloa': 'මඩකලපුව',
    'Trincomalee': 'ත්‍රිකුණාමලය',
    'Anuradhapura': 'අනුරාධපුරය',
    'Polonnaruwa': 'පොළොන්නරුව',
    'Jaffna': 'යාපනය',
    'Kilinochchi': 'කිලිනොච්චිය',
    'Mannar': 'මන්නාරම',
    'Mullaitivu': 'මුලතිව්',
    'Vavuniya': 'වවුනියාව',
    'Kurunegala': 'කුරුණෑගල',
    'Puttalam': 'පුත්තලම',
    'Kegalle': 'කෑගල්ල',
    'Ratnapura': 'රත්නපුර',
    'Galle': 'ගාල්ල',
    'Hambantota': 'හම්බන්තොට',
    'Matara': 'මාතර',
    'Badulla': 'බදුල්ල',
    'Monaragala': 'මොනරාගල',
    'Colombo': 'කොළඹ',
    'Gampaha': 'ගම්පහ',
    'Kalutara': 'කළුතර',
    'Car': 'මෝටර් රථය',
    'SUV': 'SUV',
    'Van': 'වෑන් රථය',
    'Motorcycle': 'යතුරුපැදිය',
    'Three Wheeler': 'ත්‍රිරෝද රථය',
    'Dual Purpose': 'ද්විත්ව කාර්ය වාහනය',
    'Lorry': 'ලොරි රථය',
    'Bus': 'බස් රථය',
    'Other': 'වෙනත්',
    'Petrol': 'පෙට්‍රල්',
    'Diesel': 'ඩීසල්',
    'Hybrid': 'හයිබ්‍රිඩ්',
    'Plug-in Hybrid': 'ප්ලග්-ඉන් හයිබ්‍රිඩ්',
    'Electric': 'විදුලි',
    'Male': 'පුරුෂ',
    'Female': 'ස්ත්‍රී',
    'Prefer not to say': 'සඳහන් නොකිරීමට කැමතියි',
    'Tamil': 'தமிழ்',
    'Comprehensive': 'සම්පූර්ණ ආවරණය',
    'Third Party': 'තෙවන පාර්ශ්ව',
    'Third Party Fire & Theft': 'තෙවන පාර්ශ්ව ගිනි හා සොරකම්',
    'e.g. CAB-4587': 'උදා: CAB-4587',
    'No service-role key or PostgreSQL password is stored in the Flutter client.': 'Flutter යෙදුම තුළ service-role යතුරක් හෝ PostgreSQL මුරපදයක් ගබඩා කර නොමැත.',
    'Supabase Auth + PostgreSQL + Row Level Security': 'Supabase Auth + PostgreSQL + Row Level Security',
    'Role changes use RPC; account administration and resend actions use protected Edge Functions.': 'භූමිකා වෙනස්කම් RPC හරහාද, ගිණුම් පරිපාලනය සහ නැවත යැවීම් ආරක්ෂිත Edge Functions හරහාද සිදු වේ.',
    'View own profile': 'තම පැතිකඩ බලන්න',
    'Edit own profile': 'තම පැතිකඩ සංස්කරණය කරන්න',
    'View all users': 'සියලු පරිශීලකයින් බලන්න',
    'View vehicle owners': 'වාහන හිමිකරුවන් බලන්න',
    'Create users': 'පරිශීලකයින් සාදන්න',
    'Manage roles': 'භූමිකා කළමනාකරණය කරන්න',
    'Manage account status': 'ගිණුම් තත්ත්වය කළමනාකරණය කරන්න',
    'Manage access privileges': 'ප්‍රවේශ අවසර කළමනාකරණය කරන්න',
    'View all vehicles': 'සියලු වාහන බලන්න',
    'View own vehicles': 'තම වාහන බලන්න',
    'Add own vehicle': 'තම වාහනය එක් කරන්න',
    'Add vehicles': 'වාහන එක් කරන්න',
    'Edit own vehicle': 'තම වාහනය සංස්කරණය කරන්න',
    'Edit vehicles': 'වාහන සංස්කරණය කරන්න',
    'Deactivate vehicles': 'වාහන අක්‍රීය කරන්න',
    'View all policies': 'සියලු රක්ෂණ ඔප්පු බලන්න',
    'View own policies': 'තම රක්ෂණ ඔප්පු බලන්න',
    'Create policies': 'රක්ෂණ ඔප්පු සාදන්න',
    'Edit policies': 'රක්ෂණ ඔප්පු සංස්කරණය කරන්න',
    'Renew policies': 'රක්ෂණ ඔප්පු අලුත් කරන්න',
    'Void policies': 'රක්ෂණ ඔප්පු අවලංගු කරන්න',
    'View all notifications': 'සියලු දැනුම්දීම් බලන්න',
    'View own notifications': 'තම දැනුම්දීම් බලන්න',
    'Resend notifications': 'දැනුම්දීම් නැවත යවන්න',
    'View reports': 'වාර්තා බලන්න',
    'View operational reports': 'ක්‍රියාකාරී වාර්තා බලන්න',
    'View login activity': 'පිවිසුම් ක්‍රියාකාරකම් බලන්න',
    'View audit logs': 'විගණන සටහන් බලන්න',
    'Manage system settings': 'පද්ධති සැකසුම් කළමනාකරණය කරන්න',
    'Users & access': 'පරිශීලකයින් සහ ප්‍රවේශය',
    'System': 'පද්ධතිය',
    'Invalid email or password.': 'විද්‍යුත් තැපෑල හෝ මුරපදය වැරදියි.',
    'Please confirm your email before signing in.': 'පිවිසීමට පෙර ඔබගේ විද්‍යුත් තැපෑල තහවුරු කරන්න.',
    'Your account has been suspended. Please contact the system administrator.': 'ඔබගේ ගිණුම අත්හිටුවා ඇත. පද්ධති පරිපාලක අමතන්න.',
    'Your account is currently inactive.': 'ඔබගේ ගිණුම දැනට අක්‍රීයයි.',
    'Unable to connect. Please check your internet connection.': 'සම්බන්ධ වීමට නොහැක. ඔබගේ අන්තර්ජාල සම්බන්ධතාවය පරීක්ෂා කරන්න.',
    'Unable to complete the request. Please try again.': 'ඉල්ලීම සම්පූර්ණ කිරීමට නොහැකි විය. නැවත උත්සාහ කරන්න.',
    'This vehicle registration number already exists for the owner.': 'මෙම වාහන ලියාපදිංචි අංකය හිමිකරු සඳහා දැනටමත් පවතී.',
    'This policy number already exists for the owner.': 'මෙම රක්ෂණ ඔප්පු අංකය හිමිකරු සඳහා දැනටමත් පවතී.',
    'This record already exists.': 'මෙම වාර්තාව දැනටමත් පවතී.',
    'The policy expiry date must be on or after the start date.': 'රක්ෂණ ඔප්පුවේ කල් ඉකුත් වන දිනය ආරම්භක දිනයට පසුව හෝ එදිනම විය යුතුය.',
    'Assign Vehicle to Owner': 'වාහනය හිමිකරුට පවරන්න',
    'Select Vehicle Owner': 'වාහන හිමිකරු තෝරන්න',
    'Change Vehicle Owner': 'වාහන හිමිකරු වෙනස් කරන්න',
    'Change Owner': 'හිමිකරු වෙනස් කරන්න',
    'Remove Owner': 'හිමිකරු ඉවත් කරන්න',
    'Assigned Owner': 'පවරා ඇති හිමිකරු',
    'Assigned Owner Date': 'හිමිකරු පවරන ලද දිනය',
    'Unassigned': 'පවරා නොමැත',
    'Assigned': 'පවරා ඇත',
    'Owner Status': 'හිමිකරු තත්ත්වය',
    'Search Vehicle Owner': 'වාහන හිමිකරු සොයන්න',
    'Search by full name, NIC, mobile number or email.': 'සම්පූර්ණ නම, ජා.හැ.අංකය, ජංගම දුරකථන අංකය හෝ විද්‍යුත් තැපෑල අනුව සොයන්න.',
    'No active vehicle owners found.': 'සක්‍රීය වාහන හිමිකරුවන් හමු නොවීය.',
    'No Vehicle Owner selected.': 'වාහන හිමිකරුවෙකු තෝරා නොමැත.',
    'Load more owners': 'තවත් හිමිකරුවන් පෙන්වන්න',
    'Unable to load Vehicle Owners.': 'වාහන හිමිකරුවන් පූරණය කිරීමට නොහැකි විය.',
    'Unable to change vehicle owner.': 'වාහන හිමිකරු වෙනස් කිරීමට නොහැකි විය.',
    'Vehicle ownership updated successfully.': 'වාහන හිමිකාරිත්වය සාර්ථකව යාවත්කාලීන කරන ලදී.',
    'Administrator access required to assign vehicle owners.': 'වාහන හිමිකරුවන් පවරීමට පරිපාලක ප්‍රවේශය අවශ්‍යයි.',
    'Select an active Vehicle Owner.': 'සක්‍රීය වාහන හිමිකරුවෙකු තෝරන්න.',
    'Select an active Vehicle Owner before registering the vehicle.': 'වාහනය ලියාපදිංචි කිරීමට පෙර සක්‍රීය වාහන හිමිකරුවෙකු තෝරන්න.',
    'Assign Vehicle': 'වාහනය පවරන්න',
    'Retry': 'නැවත උත්සාහ කරන්න',
    'No vehicles have been assigned to your account. Please contact the Administrator.': 'ඔබගේ ගිණුමට තවම වාහන පවරා නොමැත. කරුණාකර පරිපාලකයා අමතන්න.',
    'Vehicle Compliance': 'වාහන අනුකූලතා තත්ත්වය',
    'Compliance': 'අනුකූලතාව',
    'All Documents Valid': 'සියලු ලේඛන වලංගුයි',
    'Attention Required': 'අවධානය අවශ්‍යයි',
    'Urgent Action Required': 'හදිසි ක්‍රියාමාර්ග අවශ්‍යයි',
    'Document Expired': 'ලේඛනය කල් ඉකුත් වී ඇත',
    'Status Unknown': 'තත්ත්වය නොදනී',
    'Estimated Due Date': 'ඇස්තමේන්තුගත නියමිත දිනය',
    'Vehicle Compliance Details': 'වාහන අනුකූලතා විස්තර',
    'Revenue Licence History': 'ආදායම් බලපත්\u200dර ඉතිහාසය',
    'Before renewing your Revenue Licence': 'ආදායම් බලපත්\u200dරය අලුත් කිරීමට පෙර',
    'Insurance Valid': 'රක්ෂණය වලංගුයි',
    'Emission Test Valid': 'වායු විමෝචන පරීක්ෂණය වලංගුයි',
    'Fitness Certificate Valid / N/A': 'යෝග්\u200dයතා සහතිකය වලංගුයි / අවශ්\u200dය නොවේ',
    'View Compliance': 'අනුකූලතාව බලන්න',
    'Search vehicle compliance': 'වාහන අනුකූලතාව සොයන්න',
    'Registration, vehicle or owner': 'ලියාපදිංචි අංකය, වාහනය හෝ හිමිකරු',
    'Revenue Licence': 'වාහන ආදායම් බලපත්‍රය',
    'Emission Test': 'වායු විමෝචන පරීක්ෂාව',
    'Fitness Certificate': 'යෝග්‍යතා සහතිකය',
    'Valid': 'වලංගුයි',
    'Due Soon': 'කල් ඉකුත් වීමට ආසන්නයි',
    'Urgent': 'හදිසි',
    'Expires Tomorrow': 'හෙට කල් ඉකුත් වේ',
    'Expires Today': 'අද කල් ඉකුත් වේ',
    'Not Required': 'අවශ්‍ය නොවේ',
    'Check Official Revenue Licence': 'නිල ආදායම් බලපත්‍ර තත්ත්වය පරීක්ෂා කරන්න',
    'This Revenue Licence date is a calculated estimate from the registration anniversary. Confirm the actual date using the latest licence or official service.': 'මෙම ආදායම් බලපත්‍ර දිනය ලියාපදිංචි වාර්ෂික දිනයෙන් ගණනය කළ ඇස්තමේන්තුවකි. නවතම බලපත්‍රය හෝ නිල සේවාව භාවිතා කර සැබෑ දිනය තහවුරු කරන්න.',
    'Ready for Revenue Licence renewal checks': 'ආදායම් බලපත්‍ර අලුත් කිරීමේ පරීක්ෂාව සඳහා සූදානම්',
    'Vehicle documents require attention before Revenue Licence renewal': 'ආදායම් බලපත්‍රය අලුත් කිරීමට පෙර වාහන ලේඛන සඳහා අවධානය අවශ්‍යයි',
    'Administrator Compliance Actions': 'පරිපාලක අනුකූලතා ක්‍රියා',
    'Add Revenue Licence': 'ආදායම් බලපත්‍රය එක් කරන්න',
    'Edit Revenue Licence': 'ආදායම් බලපත්‍රය සංස්කරණය කරන්න',
    'Renew Revenue Licence': 'ආදායම් බලපත්‍රය අලුත් කරන්න',
    'Save Revenue Licence': 'ආදායම් බලපත්‍රය සුරකින්න',
    'Save Renewal': 'අලුත් කිරීම සුරකින්න',
    'Official Revenue Licence Service': 'නිල ආදායම් බලපත්‍ර සේවාව',
    'Revenue Licence Number': 'ආදායම් බලපත්‍ර අංකය',
    'Annual Licence Fee (LKR, optional)': 'වාර්ෂික බලපත්‍ර ගාස්තුව (රු., විකල්ප)',
    'Notes': 'සටහන්',
    'Actual Licence': 'සැබෑ බලපත්‍රය',
    'Government Verified': 'රජය විසින් තහවුරු කළ',
    'Manual Entry': 'අතින් ඇතුළත් කිරීම',
    'Calculated Estimate': 'ගණනය කළ ඇස්තමේන්තුව',
    'Government Verified is preserved only for an already verified record. Manual edits cannot create government verification.': 'රජය විසින් තහවුරු කළ තත්ත්වය දැනටමත් තහවුරු කර ඇති වාර්තාවකට පමණක් තබා ගනී. අතින් කරන සංස්කරණයකින් රජයේ තහවුරු කිරීමක් සෑදිය නොහැක.',
    'The official Revenue Licence service is currently unavailable. Please try again later or contact the relevant authority.': 'නිල ආදායම් බලපත්‍ර සේවාව දැනට ලබාගත නොහැක. කරුණාකර පසුව නැවත උත්සාහ කරන්න හෝ අදාළ බලධාරියා අමතන්න.',
    'Update Revenue Licence': 'ආදායම් බලපත්‍රය යාවත්කාලීන කරන්න',
    'Add Renewal Record': 'අලුත් කිරීමේ වාර්තාව එක් කරන්න',
    'Revenue Licence renewal record added.': 'ආදායම් බලපත්‍ර අලුත් කිරීමේ වාර්තාව එක් කරන ලදී.',
    'Add Emission Certificate': 'වායු විමෝචන සහතිකය එක් කරන්න',
    'Update Emission Certificate': 'වායු විමෝචන සහතිකය යාවත්කාලීන කරන්න',
    'Add Fitness Certificate': 'යෝග්‍යතා සහතිකය එක් කරන්න',
    'Update Fitness Certificate': 'යෝග්‍යතා සහතිකය යාවත්කාලීන කරන්න',
    'Licence Number': 'බලපත්‍ර අංකය',
    'Source': 'මූලාශ්‍රය',
    'Verified': 'තහවුරු කළ',
    'Manual': 'අතින් ඇතුළත් කළ',
    'Calculated estimate': 'ගණනය කළ ඇස්තමේන්තුව',
    'Annual Fee (LKR, optional)': 'වාර්ෂික ගාස්තුව (රු., විකල්ප)',
    'Issue Date': 'නිකුත් කළ දිනය',
    'Expiry Date': 'කල් ඉකුත් වන දිනය',
    'Days Remaining': 'ඉතිරි දින',
    'Details': 'විස්තර',
    'Certificate Number': 'සහතික අංකය',
    'Required': 'අවශ්‍යයි',
    'Revenue Licence updated.': 'ආදායම් බලපත්‍රය යාවත්කාලීන කරන ලදී.',
    'Estimated Late Penalty': 'ඇස්තමේන්තුගත ප්‍රමාද දඩ මුදල',
    'Estimated penalty only. Confirm the final amount with the relevant authority.': 'මෙය ඇස්තමේන්තුගත දඩ මුදලක් පමණි. අවසන් මුදල අදාළ බලධාරියා සමඟ තහවුරු කරන්න.',
    'Emission Certificate updated.': 'වායු විමෝචන සහතිකය යාවත්කාලීන කරන ලදී.',
    'Fitness Certificate updated.': 'යෝග්‍යතා සහතිකය යාවත්කාලීන කරන ලදී.',
    'Unable to save compliance details.': 'අනුකූලතා විස්තර සුරැකීමට නොහැකි විය.',
    'Unable to open the official service.': 'නිල සේවාව විවෘත කිරීමට නොහැකි විය.',
    'No vehicle compliance records found.': 'වාහන අනුකූලතා වාර්තා හමු නොවීය.',
    'Revenue Due': 'ආදායම් බලපත්‍රය ආසන්නයි',
    'Revenue Expired': 'ආදායම් බලපත්‍රය කල් ඉකුත් වී ඇත',
    'Emission Due': 'වායු විමෝචන සහතිකය ආසන්නයි',
    'Fully Compliant': 'සම්පූර්ණයෙන් අනුකූලයි',
    'Compliance Settings': 'අනුකූලතා සැකසුම්',
    'Penalty up to 6 months (%)': 'මාස 6 දක්වා දඩ ප්‍රතිශතය (%)',
    'Penalty 6–12 months (%)': 'මාස 6–12 දඩ ප්‍රතිශතය (%)',
    'Penalty over 12 months (%)': 'මාස 12 ඉක්මවූ දඩ ප්‍රතිශතය (%)',
    'Revenue payment working days': 'ආදායම් බලපත්‍ර ගෙවීම් වැඩකරන දින',
    'New vehicle initial days': 'නව වාහන ආරම්භක දින',
    'Compliance settings updated.': 'අනුකූලතා සැකසුම් යාවත්කාලීන කරන ලදී.',
    'Unable to save compliance settings.': 'අනුකූලතා සැකසුම් සුරැකීමට නොහැකි විය.',
    'Compliant': 'අනුකූලයි',
  };
}

extension BuildContextLocalization on BuildContext {
  String tr(String englishText) => AppLocalizations.of(this, englishText);
}

/// Drop-in localized replacement for Flutter's [Text] widget.
///
/// Existing source strings remain English and are translated at build time.
class LText extends StatelessWidget {
  const LText(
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
    this.selectionColor,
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
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    final translated = AppLocalizations.of(context, data);
    return Text(
      translated,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel == null
          ? null
          : AppLocalizations.of(context, semanticsLabel!),
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}
