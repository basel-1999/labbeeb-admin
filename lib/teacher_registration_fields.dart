import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';

// ===== نفس إعدادات صفحة تسجيل المعلم بالمنصة (auth_flow.html) =====
const String kCloudinaryCloud = 'f4t8ayoq';
const String kCloudinaryPreset = 'labeeb_files_unsigned';
const int kMaxUploadBytes = 10 * 1024 * 1024; // 10 ميغا

const Map<String, List<String>> kCitiesMap = {
  'قطر': ['الدوحة', 'الريان', 'الوكرة', 'الخور', 'أم صلال', 'الشمال'],
  'المملكة العربية السعودية': ['الرياض', 'جدة', 'مكة المكرمة', 'المدينة المنورة', 'الدمام'],
  'فلسطين': ['غزة', 'خان يونس', 'القدس', 'رام الله', 'الخليل'],
  'جمهورية مصر العربية': ['القاهرة', 'الإسكندرية', 'المنصورة'],
  'الإمارات العربية المتحدة': ['دبي', 'أبو ظبي', 'الشارقة', 'عجمان'],
  'الأردن': ['عمان', 'إربد', 'الزرقاء', 'العقبة'],
  'بلجيكا': ['بروكسل', 'أنتويرب', 'غينت', 'شارلروا', 'لييج', 'بروج', 'نامور', 'لوفن', 'مونس', 'ميخيلين'],
};

const List<String> kSubjects = [
  'طب بشري', 'طب أسنان', 'هندسة', 'رياضيات', 'اللغة الإنجليزية', 'علوم', 'التربية الدينية',
  'كيمياء', 'فيزياء', 'اللغة العربية', 'اللغة الفرنسية', 'تعليم أساسي (تربية أطفال)',
  'الإحصاء', 'البرمجة', 'علم نفس', 'إدارة أعمال',
];

const List<String> kTargetAges = [
  'روضة الأطفال (تمهيدي)', 'الصف الأول الابتدائي', 'الصف الثاني الابتدائي', 'الصف الثالث الابتدائي',
  'الصف الرابع الابتدائي', 'الصف الخامس الابتدائي', 'الصف السادس الابتدائي',
  'الصف الأول المتوسط', 'الصف الثاني المتوسط', 'الصف الثالث المتوسط',
  'الصف الأول الثانوي', 'الصف الثاني الثانوي', 'الصف الثالث الثانوي',
  'التعليم الجامعي المستمر',
];

const List<String> kTeachingLanguages = ['العربية', 'الإنجليزية (انترناشونال)', 'كلاهما'];
const List<String> kDevices = ['هاتف محمول', 'تابلت', 'لابتوب'];
const List<String> kDegrees = ['لا أملك', 'ماجستير', 'دكتوراه'];

class TeacherUpload {
  String? url;
  String name = '';
  bool uploading = false;
  String? error;
}

/// كل بيانات تسجيل المعلم (نفس اللي بيسجلها المعلم بنفسه)
class TeacherRegData {
  String? country;
  String? city;
  final List<String> subjects = [];
  final List<String> targetAges = [];
  String? teachingLanguage;
  final List<String> devices = [];
  String? academicDegree;
  bool approveNow = true; // true: معتمد مباشرة | false: يدخل قيد المراجعة

  final TeacherUpload cert = TeacherUpload();
  final TeacherUpload identity = TeacherUpload();
  final TeacherUpload experience = TeacherUpload();
  final TeacherUpload advDegree = TeacherUpload();

  bool get needsAdvDegree => academicDegree == 'ماجستير' || academicDegree == 'دكتوراه';
  bool get isUploading => cert.uploading || identity.uploading || experience.uploading || advDegree.uploading;

  // نفس شروط صفحة التسجيل الذاتي
  String? validate() {
    if (country == null || country!.isEmpty) return 'اختر دولة المعلم.';
    if (city == null || city!.isEmpty) return 'اختر مدينة المعلم.';
    if (subjects.isEmpty) return 'اختر مادة واحدة على الأقل.';
    if (targetAges.isEmpty) return 'اختر فئة عمرية واحدة على الأقل.';
    if (teachingLanguage == null) return 'اختر لغة التدريس.';
    if (devices.isEmpty) return 'اختر الأجهزة اللي بيملكها المعلم.';
    if (academicDegree == null) return 'اختر الدرجة العلمية.';
    if (cert.url == null) return 'ارفع شهادة المعلم.';
    if (identity.url == null) return 'ارفع صورة الهوية أو جواز السفر.';
    if (experience.url == null) return 'ارفع شهادة الخبرة.';
    if (needsAdvDegree && advDegree.url == null) return 'ارفع شهادة الدرجة العلمية العليا (ماجستير/دكتوراه).';
    return null;
  }

  // نفس حقول وثيقة المعلم لما بيسجل لحاله
  Map<String, dynamic> toMap() {
    final m = <String, dynamic>{
      'country': country,
      'city': city,
      'subjects': List<String>.from(subjects),
      'targetAge': List<String>.from(targetAges),
      'teachingLanguage': teachingLanguage,
      'ownedDevices': List<String>.from(devices),
      'academicDegree': academicDegree,
      'certificates': cert.url == null ? <String>[] : <String>[cert.url!],
      'certificateUrl': cert.url,
      'certificateName': cert.name,
      'identityUrl': identity.url,
      'identityFileName': identity.name,
      'experienceCertificateUrl': experience.url,
      'experienceCertificateName': experience.name,
    };
    if (needsAdvDegree && advDegree.url != null) {
      m['advancedDegreeCertificateUrl'] = advDegree.url;
      m['advancedDegreeCertificateName'] = advDegree.name;
    }
    return m;
  }
}

class TeacherRegistrationFields extends StatefulWidget {
  final TeacherRegData data;
  final VoidCallback onChanged;

  const TeacherRegistrationFields({super.key, required this.data, required this.onChanged});

  @override
  State<TeacherRegistrationFields> createState() => _TeacherRegistrationFieldsState();
}

class _TeacherRegistrationFieldsState extends State<TeacherRegistrationFields> {
  TeacherRegData get d => widget.data;

  void _changed() {
    if (!mounted) return;
    setState(() {});
    widget.onChanged();
  }

  // ---------- رفع الملفات مباشرة لـ Cloudinary (نفس صفحة التسجيل) ----------
  Future<String> _uploadToCloudinary(html.File file, String folder) async {
    final form = html.FormData();
    form.appendBlob('file', file, file.name);
    form.append('upload_preset', kCloudinaryPreset);
    form.append('folder', folder);
    try {
      final req = await html.HttpRequest.request(
        'https://api.cloudinary.com/v1_1/$kCloudinaryCloud/auto/upload',
        method: 'POST',
        sendData: form,
      );
      final data = jsonDecode(req.responseText ?? '{}');
      final url = (data is Map) ? data['secure_url'] : null;
      if (url is String && url.isNotEmpty) return url;
      throw Exception('لم يرجع رابط للملف بعد الرفع.');
    } catch (e) {
      var detail = '';
      if (e is html.ProgressEvent) {
        final t = e.target;
        if (t is html.HttpRequest) {
          try {
            final j = jsonDecode(t.responseText ?? '{}');
            if (j is Map && j['error'] is Map) detail = (j['error']['message'] ?? '').toString();
          } catch (_) {}
        }
      }
      if (detail.isNotEmpty) throw Exception(detail);
      if (e is Exception && e.toString().startsWith('Exception: لم يرجع')) rethrow;
      throw Exception('تعذر رفع الملف. تأكد من الإنترنت وجرّب مرة ثانية.');
    }
  }

  Future<void> _pick(TeacherUpload f, String folder) async {
    final input = html.FileUploadInputElement()..accept = '.pdf,.jpg,.jpeg,.png';
    input.click();
    await input.onChange.first;
    final files = input.files;
    if (files == null || files.isEmpty) return;
    final file = files.first;
    if (file.size > kMaxUploadBytes) {
      f.error = 'الملف أكبر من 10 ميغا، اختر ملفاً أصغر.';
      _changed();
      return;
    }
    f.uploading = true;
    f.error = null;
    _changed();
    try {
      f.url = await _uploadToCloudinary(file, folder);
      f.name = file.name;
    } catch (e) {
      f.error = e.toString().replaceFirst('Exception: ', '');
    }
    f.uploading = false;
    _changed();
  }

  // ---------- عناصر الواجهة ----------
  Widget _title(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
  );

  Widget _multi(String title, List<String> options, List<String> selected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(title),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options
              .map((o) => FilterChip(
            label: Text(o, style: const TextStyle(fontSize: 12)),
            selected: selected.contains(o),
            onSelected: (v) {
              if (v) {
                selected.add(o);
              } else {
                selected.remove(o);
              }
              _changed();
            },
          ))
              .toList(),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _single(String title, List<String> options, String? current, void Function(String) onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(title),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options
              .map((o) => ChoiceChip(
            label: Text(o, style: const TextStyle(fontSize: 12)),
            selected: current == o,
            onSelected: (_) {
              onPick(o);
              _changed();
            },
          ))
              .toList(),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _fileTile(String label, TeacherUpload f, String folder, {bool required = true}) {
    Widget status;
    if (f.uploading) {
      status = const Text('جاري الرفع...', style: TextStyle(fontSize: 12, color: Colors.orange));
    } else if (f.url != null) {
      status = Text('✓ ${f.name}', style: const TextStyle(fontSize: 12, color: Colors.green), overflow: TextOverflow.ellipsis);
    } else if (f.error != null) {
      status = Text(f.error!, style: const TextStyle(fontSize: 12, color: Colors.red));
    } else {
      status = const Text('لم يتم اختيار ملف', style: TextStyle(fontSize: 12, color: Colors.grey));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: f.url != null ? Colors.green.shade300 : Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(required ? '$label *' : label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                status,
              ],
            ),
          ),
          if (f.uploading)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          else ...[
            if (f.url != null)
              TextButton(
                onPressed: () => html.window.open(f.url!, '_blank'),
                child: const Text('فتح'),
              ),
            OutlinedButton.icon(
              onPressed: () => _pick(f, folder),
              icon: const Icon(Icons.upload_file, size: 18),
              label: Text(f.url == null ? 'اختر ملف' : 'تغيير'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cities = kCitiesMap[d.country] ?? const <String>[];
    // عرض ثابت منطقي عشان الحوار ما يتمدد على كامل الشاشة
    final boxWidth = (MediaQuery.of(context).size.width - 140).clamp(260.0, 560.0).toDouble();
    return SizedBox(
      width: boxWidth,
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF4EFE6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C3A2B).withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📋 بيانات تسجيل المعلم (نفس اللي بيعبيها المعلم بنفسه)',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF2C3A2B)),
            ),
            const SizedBox(height: 4),
            const Text('الحقول اللي عليها * إلزامية، زي صفحة التسجيل الذاتي.', style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: d.country,
              decoration: const InputDecoration(labelText: 'الدولة *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
              items: kCitiesMap.keys.map((c) => DropdownMenuItem<String>(value: c, child: Text(c))).toList(),
              onChanged: (v) {
                d.country = v;
                d.city = null;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('city_${d.country}'),
              value: d.city,
              decoration: const InputDecoration(labelText: 'المدينة *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
              items: cities.map((c) => DropdownMenuItem<String>(value: c, child: Text(c))).toList(),
              onChanged: (v) {
                d.city = v;
                _changed();
              },
            ),
            const SizedBox(height: 14),
            _multi('المواد اللي بيدرّسها *', kSubjects, d.subjects),
            _multi('الفئات العمرية *', kTargetAges, d.targetAges),
            _single('لغة التدريس *', kTeachingLanguages, d.teachingLanguage, (v) => d.teachingLanguage = v),
            _multi('الأجهزة اللي بيملكها (هاتف، تابلت، لابتوب) *', kDevices, d.devices),
            _single('الدرجة العلمية *', kDegrees, d.academicDegree, (v) => d.academicDegree = v),
            _title('الملفات (PDF أو صورة، حتى 10 ميغا)'),
            _fileTile('الشهادة', d.cert, 'certificates'),
            _fileTile('الهوية أو جواز السفر', d.identity, 'identity_documents'),
            _fileTile('شهادة الخبرة', d.experience, 'experience_certificates'),
            if (d.needsAdvDegree) _fileTile('شهادة الدرجة العلمية العليا (ماجستير/دكتوراه)', d.advDegree, 'advanced_degrees'),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('اعتماد المعلم مباشرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: Text(
                d.approveNow
                    ? 'بيصير معتمد وبيظهر للطلاب فوراً.'
                    : 'بيدخل كطلب قيد المراجعة، ويمر بمسار الاعتماد والمقابلة العادي.',
                style: const TextStyle(fontSize: 12),
              ),
              value: d.approveNow,
              onChanged: (v) {
                d.approveNow = v;
                _changed();
              },
            ),
          ],
        ),
      ),
    );
  }
}