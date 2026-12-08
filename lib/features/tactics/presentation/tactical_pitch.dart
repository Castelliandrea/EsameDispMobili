import 'package:flutter/material.dart';

class TacticalPitch extends StatelessWidget {
  const TacticalPitch({
    super.key,
    required this.positions,
    this.onMove,
    this.onTap,
  });
  final List<Map<String, dynamic>> positions;
  final void Function(int index, double x, double y)? onMove;
  final ValueChanged<int>? onTap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = c.maxWidth, height = width * 1.35;
      const padX = 34.0, padY = 30.0;
      final usableW = (width - 2 * padX).clamp(1.0, double.infinity).toDouble();
      final usableH = (height - 2 * padY)
          .clamp(1.0, double.infinity)
          .toDouble();
      return SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
              for (var i = 0; i < positions.length; i++)
                Positioned(
                  left:
                      padX +
                      usableW *
                          ((positions[i]['x_percent'] as num).toDouble() /
                              100) -
                      30,
                  top:
                      padY +
                      usableH *
                          (1 -
                              (positions[i]['y_percent'] as num).toDouble() /
                                  100) -
                      23,
                  child: Tooltip(
                    message:
                        positions[i]['label']?.toString() ??
                        positions[i]['code'].toString(),
                    child: GestureDetector(
                      onTap: onTap == null ? null : () => onTap!(i),
                      onPanUpdate: onMove == null
                          ? null
                          : (d) {
                              final x =
                                  ((positions[i]['x_percent'] as num)
                                              .toDouble() +
                                          d.delta.dx / usableW * 100)
                                      .clamp(0.0, 100.0)
                                      .toDouble();
                              final y =
                                  ((positions[i]['y_percent'] as num)
                                              .toDouble() -
                                          d.delta.dy / usableH * 100)
                                      .clamp(0.0, 100.0)
                                      .toDouble();
                              onMove!(i, x, y);
                            },
                      child: Container(
                        width: 60,
                        height: 46,
                        decoration: BoxDecoration(
                          color: positions[i]['is_goalkeeper'] == true
                              ? const Color(0xFFFFD56A)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 4),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  5,
                                  positions[i]['leader_badge'] == null ? 5 : 10,
                                  5,
                                  5,
                                ),
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      positions[i]['code'].toString(),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFF143D2A),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (positions[i]['leader_badge'] == 'C' ||
                                positions[i]['leader_badge'] == 'V')
                              Positioned(
                                top: 1,
                                right: 1,
                                child: Container(
                                  width: 19,
                                  height: 19,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: positions[i]['leader_badge'] == 'C'
                                        ? const Color(0xFF7B1FA2)
                                        : const Color(0xFF1565C0),
                                  ),
                                  child: Text(
                                    positions[i]['leader_badge'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF226D42),
    );
    for (var i = 0; i < 10; i++) {
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * i / 10, size.width, size.height / 10),
          Paint()..color = const Color(0xFF287C4B),
        );
      }
    }
    final paint = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final r = Rect.fromLTWH(16, 16, size.width - 32, size.height - 32);
    canvas.drawRect(r, paint);
    canvas.drawLine(
      Offset(r.left, r.center.dy),
      Offset(r.right, r.center.dy),
      paint,
    );
    canvas.drawCircle(r.center, r.width * 0.14, paint);
    for (final bottom in [false, true]) {
      final y = bottom ? r.bottom - r.height * 0.15 : r.top;
      canvas.drawRect(
        Rect.fromLTWH(
          r.left + r.width * 0.22,
          y,
          r.width * 0.56,
          r.height * 0.15,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) => false;
}
