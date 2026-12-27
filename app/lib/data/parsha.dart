// Annual Torah cycle. Each year shape is keyed by length, weekday of
// 1 Tishrei and region. One letter per Saturday, starting with A for
// Bereshit. Doubles use the first reading. A dash means a festival.
// Calendar facts checked against pyluach 2.3.0 over Hebrew years 5500–6099.
const _weeks = {
  '35310': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35311': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35360': '-0--ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35361': '-0--ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35420': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefh-ijklmoprstuvwxy',
  '35421': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35440': '0--ABCDEFGHIJKLMNOPQRSTUVXY--Zacefhijklmnoprstuvwxy',
  '35441': '0--ABCDEFGHIJKLMNOPQRSTUVXY-Zacefghijklmnoprstuvwxy',
  '35510': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefh-ijklmoprstuvwxy',
  '35511': 'z0-ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35540': '0--ABCDEFGHIJKLMNOPQRSTUVWXY-Zacefhijklmnoprstuvwxy',
  '35541': '0--ABCDEFGHIJKLMNOPQRSTUVWXY-Zacefhijklmnoprstuvwxy',
  '35560': '-0--ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '35561': '-0--ABCDEFGHIJKLMNOPQRSTUVXY-Zacefhijklmnoprstuvwxy',
  '38310': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefgh-ijklmoprstuvwxy',
  '38311': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnoprstuvwxy',
  '38340': '0--ABCDEFGHIJKLMNOPQRSTUVWXYZabc-defghijklmnopqrstuvwxy',
  '38341': '0--ABCDEFGHIJKLMNOPQRSTUVWXYZabc-defghijklmnopqrstuvwxy',
  '38360': '-0--ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnoprstuvwxy',
  '38361': '-0--ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnoprstuvwxy',
  '38420': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab--cdefghijklmnoprstuvwxy',
  '38421': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnopqrstuvwxy',
  '38510': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab--cdefghijklmnoprstuvwxy',
  '38511': 'z0-ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnopqrstuvwxy',
  '38540': '0--ABCDEFGHIJKLMNOPQRSTUVWXYZabc-defghijklmnopqrstuvwxy',
  '38541': '0--ABCDEFGHIJKLMNOPQRSTUVWXYZabc-defghijklmnopqrstuvwxy',
  '38560': '-0--ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefgh-ijklmoprstuvwxy',
  '38561': '-0--ABCDEFGHIJKLMNOPQRSTUVWXYZab-cdefghijklmnoprstuvwxy',
};
const _starts = [
  'GEN.1.1',
  'GEN.6.9',
  'GEN.12.1',
  'GEN.18.1',
  'GEN.23.1',
  'GEN.25.19',
  'GEN.28.10',
  'GEN.32.4',
  'GEN.37.1',
  'GEN.41.1',
  'GEN.44.18',
  'GEN.47.28',
  'EXO.1.1',
  'EXO.6.2',
  'EXO.10.1',
  'EXO.13.17',
  'EXO.18.1',
  'EXO.21.1',
  'EXO.25.1',
  'EXO.27.20',
  'EXO.30.11',
  'EXO.35.1',
  'EXO.38.21',
  'LEV.1.1',
  'LEV.6.1',
  'LEV.9.1',
  'LEV.12.1',
  'LEV.14.1',
  'LEV.16.1',
  'LEV.19.1',
  'LEV.21.1',
  'LEV.25.1',
  'LEV.26.3',
  'NUM.1.1',
  'NUM.4.21',
  'NUM.8.1',
  'NUM.13.1',
  'NUM.16.1',
  'NUM.19.1',
  'NUM.22.2',
  'NUM.25.10',
  'NUM.30.2',
  'NUM.33.1',
  'DEU.1.1',
  'DEU.3.23',
  'DEU.7.12',
  'DEU.11.26',
  'DEU.16.18',
  'DEU.21.10',
  'DEU.26.1',
  'DEU.29.9',
  'DEU.31.1',
  'DEU.32.1',
];

// Molad and postponements in days since 1 January 1 (day 1).
int _molad(int year) {
  final months = (235 * year - 234) ~/ 19;
  final day = 29 * months + (12084 + 13753 * months) ~/ 25920;
  return day + (3 * (day + 1) % 7 < 3 ? 1 : 0);
}

int _newYear(int year) {
  final day = _molad(year);
  return day -
      1373427 +
      (_molad(year + 1) - day == 356
          ? 2
          : day - _molad(year - 1) == 382
          ? 1
          : 0);
}

/// Upcoming Saturday, including today. Skip festival readings.
String weeklyPortion(DateTime local, {bool israel = false}) {
  final date = DateTime.utc(local.year, local.month, local.day);
  var day = date.difference(DateTime.utc(1)).inDays + 1 + (6 - date.weekday) % 7;
  var year = local.year + 3760;
  while (_newYear(year) > day) {
    year--;
  }
  for (; ; day += 7) {
    while (_newYear(year + 1) <= day) {
      year++;
    }
    final start = _newYear(year);
    final key = '${_newYear(year + 1) - start}${(start - 1) % 7 + 1}${israel ? 1 : 0}';
    final letter = _weeks[key]![(day - start) ~/ 7];
    if (letter != '-') {
      return _starts['ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0'.indexOf(letter)];
    }
  }
}
