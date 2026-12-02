const qualityNames = {
  'standard': '标准',
  'higher': '较高',
  'exhigh': '极高',
  'lossless': '无损',
  'hires': 'Hi-Res',
  'jyeffect': '高清臻音',
  'dolby': '杜比全景声',
  'vivid': '臻音全景声',
  'jymaster': '超清母带',
};

const qualityEntitlements = {
  'standard': '免费',
  'higher': '免费',
  'exhigh': 'VIP',
  'lossless': 'VIP',
  'hires': 'VIP',
  'jyeffect': 'VIP',
  'dolby': 'SVIP',
  'vivid': 'SVIP',
  'sky': 'SVIP',
  'jymaster': 'SVIP',
};

const playbackSpeeds = [0.75, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0];

String speedLabel(double speed) =>
    '${speed.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')}x';

String qualityLabel(String? level) =>
    level == 'sky' ? '沉浸环绕声' : qualityNames[level] ?? level ?? '未报告';
