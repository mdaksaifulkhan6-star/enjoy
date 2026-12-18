package com.example.enjoy

import io.flutter.embedding.android.FlutterFragmentActivity

// ⭐ google_sign_in ^7-এর বাধ্যতামূলক শর্ত — FlutterFragmentActivity
// (নতুন টেমপ্লেটে FlutterActivity বসে; সেটাই লঞ্চ crash-এর কারণ হতে পারে)
class MainActivity : FlutterFragmentActivity()