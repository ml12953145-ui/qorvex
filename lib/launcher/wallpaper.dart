class _StudioWall extends CustomPainter {
  _StudioWall(this.w);
  final int w;
  @override
  void paint(Canvas canvas, Size size) {
    final iphone = w < 106;
    final hue = _studioHues[(w - 100) % 6];
    Color c(double h, double l, [double a = 1]) =>
        HSLColor.fromAHSL(a, h % 360, .95, l).toColor();
    canvas.drawRect(Offset.zero & size,
        Paint()..color = iphone ? Colors.black : c(hue, .16));
    final center = Offset(size.width / 2, size.height * .4);
    if (iphone) {
      // Black wall, glowing ring and orb like iPhone.
      for (var i = 5; i >= 1; i--) {
        canvas.drawCircle(center, size.width * .34,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = i * 7.0
              ..color = c(hue, .55, .10));
      }
      canvas.drawCircle(center, size.width * .34,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..shader = SweepGradient(colors: [c(hue, .65), c(hue + 70, .6), c(hue, .65)])
                .createShader(Rect.fromCircle(center: center, radius: size.width * .34)));
      canvas.drawCircle(center, size.width * .2,
          Paint()
            ..shader = RadialGradient(colors: [c(hue + 40, .7), c(hue, .3), Colors.black])
                .createShader(Rect.fromCircle(center: center, radius: size.width * .2)));
      canvas.drawCircle(Offset(size.width / 2, size.height * .86), size.width * .5,
          Paint()
            ..shader = RadialGradient(colors: [c(hue, .45, .55), Colors.transparent])
                .createShader(Rect.fromCircle(
                    center: Offset(size.width / 2, size.height * .86),
                    radius: size.width * .5)));
    } else {
      // Android 18: big material shapes.
      canvas.drawCircle(Offset(size.width * .85, size.height * .16),
          size.width * .42, Paint()..color = c(hue, .55));
      canvas.drawRRect(
          RRect.fromRectAndCorners(
              Rect.fromLTWH(-size.width * .2, size.height * .38,
                  size.width * .85, size.height * .34),
              topRight: Radius.circular(size.width * .45),
              bottomRight: Radius.circular(size.width * .45)),
          Paint()..color = c(hue + 70, .5));
      canvas.drawCircle(Offset(size.width * .72, size.height * .82),
          size.width * .36, Paint()..color = c(hue + 140, .55));
      canvas.drawCircle(Offset(size.width * .18, size.height * .78),
          size.width * .16, Paint()..color = c(hue + 200, .65));
    }
  }

  @override
  bool shouldRepaint(_StudioWall old) => old.w != w;
}
