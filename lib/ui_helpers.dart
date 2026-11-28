import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _kGreen = Color(0xFF2C3A2B);

/// اسم الدور بالعربي بدل student / teacher / admin
String roleLabelAr(String role) {
  switch (role) {
    case 'admin':
      return 'أدمن';
    case 'teacher':
      return 'معلم';
    case 'student':
      return 'طالب';
    default:
      return role;
  }
}

/// أرقام فقط بدون + أو 00 (الصيغة اللي بيطلبها رابط واتس اب wa.me)
String _waDigits(String phone) {
  var d = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('00')) d = d.substring(2);
  return d;
}

/// رقم الهاتف كزر واضح: بيظهر + بالبداية، وبالضغط بيفتح ديالوج (نسخ / واتس اب)
class PhoneChip extends StatelessWidget {
  final String? phone;
  final String name;
  const PhoneChip({super.key, required this.phone, this.name = ''});

  @override
  Widget build(BuildContext context) {
    final p = (phone ?? '').trim();
    if (p.isEmpty) {
      return const Text('الهاتف: غير محدد',
          style: TextStyle(fontSize: 13, color: Colors.grey));
    }
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => showPhoneActionsDialog(context, phone: p, name: name),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0E6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kGreen.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.phone, size: 14, color: _kGreen),
            const SizedBox(width: 6),
            // LTR إجباري: عشان علامة + تضل قبل الرقم مش بعده
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                p,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _kGreen,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الإيميل بنفس الفكرة: LTR وواضح
class LtrText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const LtrText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Text(text, style: style),
  );
}

Future<void> showPhoneActionsDialog(
    BuildContext context, {
      required String phone,
      String name = '',
    }) {
  bool copied = false;
  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          name.isEmpty ? 'رقم الهاتف' : name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, color: _kGreen),
        ),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  phone,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: Icon(copied ? Icons.check : Icons.copy, size: 18),
                  label: Text(copied ? 'تم النسخ ✓' : 'نسخ الرقم'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: phone));
                    setState(() => copied = true);
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text('تواصل عبر واتس اب'),
                  onPressed: () async {
                    final uri = Uri.parse('https://wa.me/${_waDigits(phone)}');
                    final ok = await launchUrl(uri,
                        mode: LaunchMode.externalApplication);
                    if (!ok && ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(content: Text('تعذر فتح واتس اب')),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    ),
  );
}