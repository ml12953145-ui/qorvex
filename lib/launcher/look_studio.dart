Widget sample(int style) {
  final colors = [0xFF22C55E, 0xFF1D5BFF, 0xFFEC4899, 0xFFFFC53D];
  final icons = [Icons.call, Icons.camera_alt, Icons.music_note, Icons.map];
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      for (var i = 0; i < 4; i++)
        styledSample(icons[i], Color(colors[i]), 52, style, i),
    ]),
  );
}
