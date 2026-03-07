import 'package:flutter/material.dart';
import 'package:vastucompass/pages/about_screen.dart';
import 'package:vastucompass/pages/flow_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Widget _buildActionRow(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        final imageSetupButton = OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const FlowScreen(initialStep: 1),
              ),
            );
          },
          icon: const Icon(Icons.image_search_rounded),
          label: const Text('Image Setup'),
        );
        final compassViewButton = OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const FlowScreen(initialStep: 3),
              ),
            );
          },
          icon: const Icon(Icons.explore_rounded),
          label: const Text('Compass View'),
        );

        if (compact) {
          return Column(
            children: [
              SizedBox(width: double.infinity, child: imageSetupButton),
              const SizedBox(height: 10),
              SizedBox(width: double.infinity, child: compassViewButton),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: imageSetupButton),
            const SizedBox(width: 10),
            Expanded(child: compassViewButton),
          ],
        );
      },
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const FlowScreen()),
          );
        },
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text(
          ' Start ',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const _HomeBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        maxWidth: 560,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _TopBar(),
                          const SizedBox(height: 24),
                          const _HeroSection(),
                          const SizedBox(height: 18),
                          const _HighlightsSection(),
                          const SizedBox(height: 14),
                          _buildActionRow(context),
                          const SizedBox(height: 12),
                          _buildStartButton(context),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBackground extends StatelessWidget {
  const _HomeBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF08111F), Color(0xFF0D1B2A), Color(0xFF123A52)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x5000B4D8), Color(0x00123A52)],
                ),
              ),
            ),
          ),
          Positioned(
            left: -70,
            bottom: 60,
            child: Container(
              width: 200,
              height: 200,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x40FFB703), Color(0x0008111F)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        return Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: const DecorationImage(
                  image: AssetImage('assets/images/logo1.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Vastu Compass',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
            ),
            if (!compact)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: const Color(0x2210D4A8),
                  border: Border.all(color: const Color(0x4410D4A8)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: Color(0xFF10D4A8),
                    ),
                    SizedBox(width: 6),
                    Text('Ready', style: TextStyle(color: Color(0xFF10D4A8))),
                  ],
                ),
              ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                );
              },
              icon: const Icon(Icons.info_outline_rounded),
              tooltip: 'About',
            ),
          ],
        );
      },
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xAA152A3D),
        border: Border.all(color: const Color(0x2A8ECDF8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Align Your Layout\nWith Precision',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 10),
                Text(
                  'Use your Vastu compass image, detect direction, and center your plan with smart overlays.',
                  style: TextStyle(color: Colors.white70, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF0A4B64), Color(0xFF082537)],
              ),
              border: Border.all(color: const Color(0x6654D1F4), width: 2),
              image: const DecorationImage(
                image: AssetImage('assets/images/logo1.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightsSection extends StatelessWidget {
  const _HighlightsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FeatureTile(
          icon: Icons.center_focus_strong_rounded,
          title: 'Center Detection',
          subtitle:
              'Diagonal intersection automatically marks the image center.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const _CenterDetectionTheoryPage(),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        _FeatureTile(
          icon: Icons.tune_rounded,
          title: 'Quick Alignment',
          subtitle:
              'Use Auto Fit, rotation, scaling, and axis controls instantly.',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const _QuickAlignmentTheoryPage(),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0x99112538),
            border: Border.all(color: const Color(0x3342B6D6)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: const Color(0x3317B5DC),
                ),
                child: Icon(icon, color: const Color(0xFF7DE3FF)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterDetectionTheoryPage extends StatelessWidget {
  const _CenterDetectionTheoryPage();

  @override
  Widget build(BuildContext context) {
    return _TheoryScaffold(
      title: 'Center Detection Theory',
      icon: Icons.center_focus_strong_rounded,
      theory: const [
        'Center detection uses geometric diagonals from 4 corner points of your uploaded layout.',
        'When corners are marked correctly, diagonal intersection gives a stable center reference even if the image is rotated.',
        'This center is used to align your plan with the compass dial so directional mapping stays consistent.',
        'Best accuracy comes from placing corners at true boundary extremes, then refining by dragging each corner.',
      ],
      buttonLabel: 'Open Center Detection',
      onContinue: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const FlowScreen(initialStep: 2),
          ),
        );
      },
    );
  }
}

class _QuickAlignmentTheoryPage extends StatelessWidget {
  const _QuickAlignmentTheoryPage();

  @override
  Widget build(BuildContext context) {
    return _TheoryScaffold(
      title: 'Quick Alignment Theory',
      icon: Icons.tune_rounded,
      theory: const [
        'Quick alignment focuses on speed: Auto Fit gives a near-centered baseline before manual refinement.',
        'Rotation corrects angular mismatch between floor plan and compass North reference.',
        'Scale and XY offsets are fine controls that remove drift and improve overlay readability.',
        'Use small iterative adjustments instead of large jumps to avoid alignment overshoot.',
      ],
      buttonLabel: 'Open Quick Alignment',
      onContinue: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const FlowScreen(initialStep: 2),
          ),
        );
      },
    );
  }
}

class _TheoryScaffold extends StatelessWidget {
  const _TheoryScaffold({
    required this.title,
    required this.icon,
    required this.theory,
    required this.buttonLabel,
    required this.onContinue,
  });

  final String title;
  final IconData icon;
  final List<String> theory;
  final String buttonLabel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D1B2A), Color(0xFF1B263B)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: const Color(0x3317B5DC),
                      ),
                      child: Icon(icon, color: const Color(0xFF7DE3FF)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    itemCount: theory.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: const Color(0x99112538),
                          border: Border.all(color: const Color(0x3342B6D6)),
                        ),
                        child: Text(
                          theory[index],
                          style: const TextStyle(
                            color: Colors.white70,
                            height: 1.35,
                            fontSize: 14,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onContinue,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(buttonLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
