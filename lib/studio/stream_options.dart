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

const effectNames = {
  'normal': '原声',
  'ste2': '立体环绕 · 新版',
  'c512': 'C51 环绕 · 新版',
  'aac2': 'AAC 沉浸声 · 新版',
  'ste': '立体环绕',
  'c51': 'C51 环绕',
  'aac': 'AAC 沉浸声',
};

String qualityLabel(String? level) =>
    level == 'sky' ? '沉浸环绕声' : qualityNames[level] ?? level ?? '未报告';
