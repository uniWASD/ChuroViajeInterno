import 'dart:math' as math;

import 'package:flutter/material.dart';

/// La «G» de colores de Google para el botón «Iniciar sesión con Google» (T-129). Se dibuja en vez de usar una imagen
/// para que se vea nítida en cualquier pantalla.
class LogoGoogle extends StatelessWidget {
  const LogoGoogle({super.key, this.tamano = 24});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: tamano,
        child: const CustomPaint(painter: _PintorG()),
      ),
    );
  }
}

class _PintorG extends CustomPainter {
  const _PintorG();

  static const _azul = Color(0xFF4285F4);
  static const _verde = Color(0xFF34A853);
  static const _amarillo = Color(0xFFFBBC05);
  static const _rojo = Color(0xFFEA4335);

  static double _grados(double g) => g * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final lado = math.min(size.width, size.height);
    final grosor = lado * 0.2;
    final centro = Offset(size.width / 2, size.height / 2);
    final radio = lado / 2 - grosor / 2;
    final circulo = Rect.fromCircle(center: centro, radius: radio);

    // Ángulos en grados desde la derecha, en el sentido de las agujas del reloj. La abertura de la G queda arriba a
    // la derecha (entre -45° y 0°).
    void arco(Color color, double desde, double hasta) {
      final pincel = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor;
      canvas.drawArc(circulo, _grados(desde), _grados(hasta - desde), false, pincel);
    }

    arco(_azul, 0, 45);
    arco(_verde, 45, 140);
    arco(_amarillo, 140, 215);
    arco(_rojo, 215, 315);

    // La barra horizontal de la G.
    canvas.drawRect(
      Rect.fromLTRB(centro.dx, centro.dy - grosor / 2, centro.dx + lado / 2, centro.dy + grosor / 2),
      Paint()..color = _azul,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
