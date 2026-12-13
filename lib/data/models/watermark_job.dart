enum WatermarkPosition {
  topLeft, topCenter, topRight,
  middleLeft, center, middleRight,
  bottomLeft, bottomCenter, bottomRight,
}

enum WatermarkFileType { image, pdf }

class WatermarkConfig {
  final String text;
  final double fontSize;
  final int colorValue;
  final double opacity;
  final double rotation;
  final WatermarkPosition position;
  final bool tiled;

  const WatermarkConfig({
    this.text = 'DRAFT',
    this.fontSize = 48,
    this.colorValue = 0x80808080,
    this.opacity = 0.5,
    this.rotation = -45,
    this.position = WatermarkPosition.center,
    this.tiled = false,
  });

  WatermarkConfig copyWith({
    String? text,
    double? fontSize,
    int? colorValue,
    double? opacity,
    double? rotation,
    WatermarkPosition? position,
    bool? tiled,
  }) => WatermarkConfig(
    text:       text       ?? this.text,
    fontSize:   fontSize   ?? this.fontSize,
    colorValue: colorValue ?? this.colorValue,
    opacity:    opacity    ?? this.opacity,
    rotation:   rotation   ?? this.rotation,
    position:   position   ?? this.position,
    tiled:      tiled      ?? this.tiled,
  );

  Map<String, dynamic> toMap() => {
    'text':       text,
    'fontSize':   fontSize,
    'colorValue': colorValue,
    'opacity':    opacity,
    'rotation':   rotation,
    'position':   position.index,
    'tiled':      tiled ? 1 : 0,
  };

  factory WatermarkConfig.fromMap(Map<String, dynamic> m) => WatermarkConfig(
    text:       m['text'] as String,
    fontSize:   (m['fontSize'] as num).toDouble(),
    colorValue: m['colorValue'] as int,
    opacity:    (m['opacity'] as num).toDouble(),
    rotation:   (m['rotation'] as num).toDouble(),
    position:   WatermarkPosition.values[m['position'] as int],
    tiled:      (m['tiled'] as int) == 1,
  );
}

class WatermarkJob {
  final String id;
  final String originalPath;
  final String? outputPath;
  final WatermarkFileType fileType;
  final WatermarkConfig config;
  final DateTime createdAt;

  const WatermarkJob({
    required this.id,
    required this.originalPath,
    this.outputPath,
    required this.fileType,
    required this.config,
    required this.createdAt,
  });

  String get fileName => originalPath.split('/').last.split('\\').last;
  bool   get isDone   => outputPath != null;

  Map<String, dynamic> toMap() => {
    'id':           id,
    'originalPath': originalPath,
    'outputPath':   outputPath,
    'fileType':     fileType.index,
    'createdAt':    createdAt.millisecondsSinceEpoch,
    ...config.toMap(),
  };

  factory WatermarkJob.fromMap(Map<String, dynamic> m) => WatermarkJob(
    id:           m['id'] as String,
    originalPath: m['originalPath'] as String,
    outputPath:   m['outputPath'] as String?,
    fileType:     WatermarkFileType.values[m['fileType'] as int],
    config:       WatermarkConfig.fromMap(m),
    createdAt:    DateTime.fromMillisecondsSinceEpoch(m['createdAt'] as int),
  );
}
