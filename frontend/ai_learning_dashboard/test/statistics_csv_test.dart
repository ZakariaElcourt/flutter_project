import 'dart:convert';

import 'package:ai_learning_dashboard/services/statistics_csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CSV quotes cells and neutralizes formulas from user text', () {
    final bytes = encodeCsv([
      ['Algèbre, II', 'Une "note"', ' =1+1', -2, null],
    ]);
    expect(bytes.take(3), [239, 187, 191]);
    expect(
      utf8.decode(bytes.sublist(3)),
      '"Algèbre, II","Une ""note""","\' =1+1","-2",""\r\n',
    );
  });
}
