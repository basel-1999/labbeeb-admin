import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

/// السيرفرات المتاحة بالترتيب (القديم أولاً ثم الاحتياطي)
const List<String> kApiBases = [
  'https://labbeeb-wep.onrender.com',
  'https://labbeeb-backup-201953565667.me-central1.run.app',
];

/// آخر سيرفر اشتغل معنا (بيتحدث تلقائياً)
String kApiBase = kApiBases.first;

List<String> _orderedBases() => [kApiBase, ...kApiBases.where((b) => b != kApiBase)];

/// السيرفر موقوف/غير جاهز (رسالة Render أو بوابة خاطئة) وليس خطأ من التطبيق نفسه
bool _looksDown(http.Response r) {
  if (r.statusCode != 502 && r.statusCode != 503 && r.statusCode != 504) return false;
  try {
    final decoded = jsonDecode(utf8.decode(r.bodyBytes));
    if (decoded is Map && decoded['detail'] != null) return false;
  } catch (_) {}
  return true;
}

/// بيرجع أول سيرفر شغّال (للروابط اللي بتنفتح بتبويب جديد مثل مراقبة الحصة)
Future<String> resolveApiBase() async {
  for (final base in _orderedBases()) {
    try {
      final r = await http.get(Uri.parse('$base/')).timeout(const Duration(seconds: 20));
      if (r.statusCode < 500) {
        kApiBase = base;
        return base;
      }
    } catch (_) {}
  }
  return kApiBase;
}

/// نداء مسار إدارة بالسيرفر، مع توكن المستخدم المسجل (أدمن أو مسؤول مالي حسب المسار)
Future<Map<String, dynamic>> callAdminApi(String path, {Map<String, dynamic>? body}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw Exception('انتهت الجلسة، سجّل دخولك من جديد.');
  }
  final token = await user.getIdToken();
  if (token == null) {
    throw Exception('تعذر التحقق من هويتك، سجّل دخولك من جديد.');
  }

  http.Response? res;
  for (final base in _orderedBases()) {
    try {
      final r = await http
          .post(
        Uri.parse('$base$path'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body ?? <String, dynamic>{}),
      )
          .timeout(const Duration(seconds: 90));
      if (_looksDown(r)) continue; // السيرفر موقوف: جرّب الثاني
      kApiBase = base;
      res = r;
      break;
    } on TimeoutException {
      rethrow; // ما نعيد الطلب على سيرفر ثاني (ممكن يكون نُفّذ)
    } catch (_) {
      continue; // ما قدر يتصل: الطلب ما وصل، جرّب الثاني
    }
  }

  if (res == null) {
    throw Exception('تعذر الاتصال بأي سيرفر. انتظر دقيقة وأعد المحاولة.');
  }

  Map<String, dynamic> data = {};
  try {
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    if (decoded is Map<String, dynamic>) data = decoded;
  } catch (_) {}

  if (res.statusCode >= 200 && res.statusCode < 300) return data;

  final detail = data['detail'];
  throw Exception(detail is String ? detail : 'خطأ من الخادم (${res.statusCode})');
}

/// تحويل أي خطأ لنص عربي واضح
String cleanError(Object e) {
  if (e is TimeoutException) {
    return 'الخادم تأخر بالرد. ممكن يكون نائماً، انتظر دقيقة وأعد المحاولة.';
  }
  var s = e.toString();
  if (s.startsWith('Exception: ')) s = s.substring('Exception: '.length);
  if (s.contains('XMLHttpRequest') || s.contains('Failed to fetch') || s.contains('ClientException')) {
    return 'تعذر الاتصال بالخادم (قد يكون نائماً أو الإنترنت منقطع). انتظر دقيقة وأعد المحاولة.';
  }
  return s;
}