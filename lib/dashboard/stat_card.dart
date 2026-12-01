// One statistic card. Uses Row (icon beside text) on narrow screens and
// Column (icon above text) on wider screens.
import 'package:flutter/material.dart';

class StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color tint;
  final bool horizontal;
  final double valueSize;
  final double padding;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
    required this.horizontal,
    required this.valueSize,
    required this.padding,
  });

  // 1248 -> "1,248"
  String get _formatted => value.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (m) => '${m[1]},',
      );

  @override
  Widget build(BuildContext context) {
    final iconCircle = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: 28),
    );

    final texts = <Widget>[
      Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF6B7785),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        _formatted,
        style: TextStyle(
          fontSize: valueSize,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF1C2733),
        ),
      ),
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: horizontal
          ? Row(
              children: [
                iconCircle,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: texts,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [iconCircle, const SizedBox(height: 16), ...texts],
            ),
    );
  }
}
