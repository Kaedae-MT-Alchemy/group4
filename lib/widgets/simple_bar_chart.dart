import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small vertical bar chart drawn with plain widgets (no chart package).
class SimpleBarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final Color color;
  final double height;
  final String Function(double) format;

  const SimpleBarChart({
    super.key,
    required this.labels,
    required this.values,
    this.color = AppTheme.deepBlue,
    this.height = 170,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(values[i] == 0 ? '' : format(values[i]),
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.greyText)),
                    const SizedBox(height: 4),
                    Container(
                      height: maxV == 0 ? 4 : 4 + (values[i] / maxV) * (height - 60),
                      decoration: BoxDecoration(
                        color: values[i] == 0 ? const Color(0xFFE4E0E9) : color,
                        borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(labels[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
