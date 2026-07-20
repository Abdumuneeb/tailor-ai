import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class FittingColors {
  static const ink = Color(0xFF17251F), jade = Color(0xFF176B55), mint = Color(0xFFEAF4EF), saffron = Color(0xFFE6A23C), paper = Color(0xFFFBFCFA);
}

ThemeData fittingTheme(Locale locale) {
  final urdu = locale.languageCode == 'ur';
  final base = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: FittingColors.jade, surface: FittingColors.paper), useMaterial3: true);
  return base.copyWith(textTheme: urdu ? GoogleFonts.notoNastaliqUrduTextTheme(base.textTheme) : GoogleFonts.interTextTheme(base.textTheme), scaffoldBackgroundColor: FittingColors.paper, inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), filled: true, fillColor: Colors.white));
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  @override Widget build(BuildContext context) => SizedBox(width: double.infinity, height: 54, child: FilledButton.icon(onPressed: onPressed, icon: Icon(icon ?? Icons.arrow_forward_rounded), label: Text(label))).animate().fadeIn(duration: 250.ms);
}

class FittingCard extends StatelessWidget {
  const FittingCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override Widget build(BuildContext context) => Card(elevation: 0, color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Theme.of(context).dividerColor.withOpacity(.35))), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap, child: Padding(padding: const EdgeInsets.all(18), child: child)));
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.active = false});
  final String label;
  final bool active;
  @override Widget build(BuildContext context) => AnimatedContainer(duration: const Duration(milliseconds: 280), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: active ? FittingColors.jade : FittingColors.mint, borderRadius: BorderRadius.circular(99)), child: Text(label, style: TextStyle(color: active ? Colors.white : FittingColors.jade, fontWeight: FontWeight.w700)));
}

class PoseGuidePainter extends CustomPainter {
  const PoseGuidePainter({required this.aligned});
  final bool aligned;
  @override void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = aligned ? Colors.greenAccent : Colors.white..style = PaintingStyle.stroke..strokeWidth = 4;
    final center = Offset(size.width / 2, size.height * .18);
    canvas.drawCircle(center, size.width * .09, paint);
    final path = Path()..moveTo(center.dx, center.dy + size.width * .09)..lineTo(center.dx, size.height * .52)..moveTo(size.width * .26, size.height * .32)..lineTo(size.width * .74, size.height * .32)..moveTo(center.dx, size.height * .52)..lineTo(size.width * .36, size.height * .88)..moveTo(center.dx, size.height * .52)..lineTo(size.width * .64, size.height * .88);
    canvas.drawPath(path, paint);
  }
  @override bool shouldRepaint(covariant PoseGuidePainter oldDelegate) => oldDelegate.aligned != aligned;
}

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.labels, required this.activeIndex});
  final List<String> labels;
  final int activeIndex;
  @override Widget build(BuildContext context) => Column(children: List.generate(labels.length, (index) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Column(children: [AnimatedContainer(duration: 400.ms, width: 24, height: 24, decoration: BoxDecoration(shape: BoxShape.circle, color: index <= activeIndex ? FittingColors.jade : Colors.grey.shade300), child: index <= activeIndex ? const Icon(Icons.check, size: 16, color: Colors.white) : null), if (index < labels.length - 1) Container(width: 2, height: 38, color: index < activeIndex ? FittingColors.jade : Colors.grey.shade300)]), const SizedBox(width: 14), Padding(padding: const EdgeInsets.only(top: 2), child: Text(labels[index], style: const TextStyle(fontWeight: FontWeight.w600)))])).animate(interval: 70.ms).fadeIn().slideY(begin: .15));
}
