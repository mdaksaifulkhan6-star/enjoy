import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Phase 01 (Updated Plan): Language Selection / Switcher
/// Default & First Launch = English • Bangla option • change anytime • saved
class AppStrings {
  AppStrings._();
  static String lang = 'en';

  static const _en = <String, String>{
    'nav_home': 'Home',
    'nav_shorts': 'Shorts',
    'nav_create': 'Create',
    'nav_fnf': 'FNF',
    'nav_profile': 'Profile',
    'settings': 'Settings',
    'language': 'Language',
    'lang_en': 'English',
    'lang_bn': 'বাংলা',
    'edit_profile': 'Edit Profile',
    'online_status': 'Show Online Status',
    'online_status_sub': 'Others can see you online',
    'dark_mode': 'Dark Mode',
    'privacy_security': 'Privacy & Security',
    'report_problem': 'Report a Problem',
    'privacy_policy': 'Privacy Policy',
    'logout': 'Log Out',
    'logout_confirm': 'Log out of ENJOY?',
    'cancel': 'Cancel',
    'quick_call': 'Quick Borrow Call',
    'quick_call_settings': 'Quick Borrow Call Settings',
    'auto_accept': 'Auto-Accept Calls',
    'auto_accept_sub': 'After first accepted call, trusted callers connect automatically',
    'auto_camera': 'Auto Camera',
    'auto_camera_sub': 'Camera turns on automatically when permissions granted',
    'quiet_mode': 'Quiet Mode',
    'quiet_mode_sub': 'No incoming Quick Borrow Calls',
    'favorites': 'Favorite People',
    'incoming_call': 'Incoming Quick Borrow Call',
    'accept': 'Accept',
    'decline': 'Decline',
    'calling': 'Connecting…',
    'call_ends_in': 'Call auto-ends in',
    'end_call': 'End Call',
    'no_internet': 'No internet connection',
    'cost_free': 'Free',
    'cost_coin': '5 Coin',
  };

  static const _bn = <String, String>{
    'nav_home': 'হোম',
    'nav_shorts': 'শর্টস',
    'nav_create': 'তৈরি করুন',
    'nav_fnf': 'FNF',
    'nav_profile': 'প্রোফাইল',
    'settings': 'সেটিংস',
    'language': 'ভাষা',
    'lang_en': 'English',
    'lang_bn': 'বাংলা',
    'edit_profile': 'প্রোফাইল এডিট করুন',
    'online_status': 'অনলাইন স্ট্যাটাস দেখান',
    'online_status_sub': 'অন্যরা আপনাকে অনলাইন দেখতে পাবে',
    'dark_mode': 'ডার্ক মোড',
    'privacy_security': 'গোপনীয়তা ও নিরাপত্তা',
    'report_problem': 'রিপোর্ট সমস্যা',
    'privacy_policy': 'গোপনীয়তা নীতি',
    'logout': 'লগ আউট',
    'logout_confirm': 'ENJOY থেকে লগ আউট করবেন?',
    'cancel': 'বাতিল',
    'quick_call': 'কুইক বরো কল',
    'quick_call_settings': 'কুইক বরো কল সেটিংস',
    'auto_accept': 'অটো-অ্যাক্সেপ্ট কল',
    'auto_accept_sub': 'প্রথম গৃহীত কলের পর trusted কলার অটো কানেক্ট হবে',
    'auto_camera': 'অটো ক্যামেরা',
    'auto_camera_sub': 'অনুমতি থাকলে ক্যামেরা স্বয়ংক্রিয়ভাবে চালু হবে',
    'quiet_mode': 'কোয়ায়েট মোড',
    'quiet_mode_sub': 'কোনো ইনকামিং কুইক বরো কল আসবে না',
    'favorites': 'প্রিয় মানুষ',
    'incoming_call': 'ইনকামিং কুইক বরো কল',
    'accept': 'গ্রহণ করুন',
    'decline': 'বাতিল',
    'calling': 'সংযোগ হচ্ছে…',
    'call_ends_in': 'কল অটো-শেষ হবে',
    'end_call': 'কল শেষ করুন',
    'no_internet': 'ইন্টারনেট সংযোগ নেই',
    'cost_free': 'ফ্রি',
    'cost_coin': '৫ Coin',
  };

  static String t(String key) =>
      (lang == 'bn' ? _bn : _en)[key] ?? _en[key] ?? key;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString('app_language') ?? 'en';
  }

  static Future<void> setLanguage(String l) async {
    lang = l;
    final p = await SharedPreferences.getInstance();
    await p.setString('app_language', l);
    try {
      await Supabase.instance.client.from('profiles').update(
          {'language': l}).eq(
          'id', Supabase.instance.client.auth.currentUser!.id);
    } catch (_) {}
  }
}