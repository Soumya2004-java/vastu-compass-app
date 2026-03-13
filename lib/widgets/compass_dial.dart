import 'dart:math' as math;

import 'package:flutter/material.dart';

class CompassDial extends StatelessWidget {
  const CompassDial({
    super.key,
    required this.heading,
    this.size = 320,
    this.showShadow = true,
  });

  final double heading;
  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: showShadow
                  ? const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Transform.rotate(
              angle: -heading * math.pi / 180,
              child: ClipOval(
                clipBehavior: Clip.hardEdge,
                child: Image.asset(
                  'assets/images/Vastu-Chakra-201-1024x1024.png',
                  width: size - 20,
                  height: size - 20,
                  fit: BoxFit.contain,
                ),
              ),

              // Container(
              //   width: 14,
              //   height: 14,
              //   decoration: const BoxDecoration(
              //     color: Color(0xFFFFB703),
              //     shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
