import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class _Tip {
  final IconData icon;
  final String title;
  final String body;
  final Color color;

  const _Tip({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });
}

const _tips = [
  _Tip(
    icon: Icons.water_drop,
    title: 'Stay Hydrated',
    body: 'Drink at least 500 ml of extra water 2 hours before donating.',
    color: Color(0xFF2196F3),
  ),
  _Tip(
    icon: Icons.restaurant,
    title: 'Eat Well',
    body: 'Have an iron-rich meal (spinach, beans, meat) before you donate.',
    color: Color(0xFF4CAF50),
  ),
  _Tip(
    icon: Icons.bed,
    title: 'Sleep Well',
    body: 'Get at least 7–8 hours of sleep the night before your donation.',
    color: Color(0xFF7C4DFF),
  ),
  _Tip(
    icon: Icons.no_drinks,
    title: 'Avoid Alcohol',
    body: 'Do not consume alcohol for at least 24 hours before donating.',
    color: Color(0xFFFF5722),
  ),
  _Tip(
    icon: Icons.no_food,
    title: 'Skip Fatty Foods',
    body: 'Avoid high-fat foods 3 hours before — they affect blood tests.',
    color: Color(0xFFFF9800),
  ),
  _Tip(
    icon: Icons.badge,
    title: 'Bring Your ID',
    body: 'Always carry a valid photo ID to the donation centre.',
    color: Color(0xFF009688),
  ),
  _Tip(
    icon: Icons.checkroom,
    title: 'Wear Loose Clothing',
    body: 'Wear a short-sleeved shirt or one where sleeves roll up easily.',
    color: Color(0xFF8BC34A),
  ),
  _Tip(
    icon: Icons.self_improvement,
    title: 'Rest Afterwards',
    body: 'Sit and relax for 10–15 minutes after donating. Enjoy a snack!',
    color: Color(0xFFE91E63),
  ),
];

class HealthTipsWidget extends StatefulWidget {
  const HealthTipsWidget({super.key});

  @override
  State<HealthTipsWidget> createState() => _HealthTipsWidgetState();
}

class _HealthTipsWidgetState extends State<HealthTipsWidget> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _autoScroll();
  }

  void _autoScroll() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      final next = (_currentPage + 1) % _tips.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      _autoScroll();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.health_and_safety, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Health Tips Before Donating',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 110,
          child: PageView.builder(
            controller: _controller,
            itemCount: _tips.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, i) {
              final tip = _tips[i];
              return _TipCard(tip: tip);
            },
          ),
        ),
        const SizedBox(height: 8),
        // Dot indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_tips.length, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _currentPage == i ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _currentPage == i
                    ? AppColors.primary
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  final _Tip tip;

  const _TipCard({required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tip.color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tip.color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tip.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(tip.icon, color: tip.color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  tip.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: tip.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip.body,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
