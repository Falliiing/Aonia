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

String qualityLabel(String? level) =>
    level == 'sky' ? '沉浸环绕声' : qualityNames[level] ?? level ?? '未报告';
