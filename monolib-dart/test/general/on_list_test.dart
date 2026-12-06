import 'package:monolib_dart/src/general/on_list.dart';
import 'package:test/test.dart';

void main() {
  group('toMappedList', () {
    test('maps full list by default', () {
      expect([1, 2, 3].toMappedList((e) => e * 2), [2, 4, 6]);
    });

    test('maps empty list', () {
      expect(<int>[].toMappedList((e) => e * 2), isEmpty);
    });

    test('maps slice with start and end', () {
      final list = ['a', 'b', 'c', 'd', 'e'];
      expect(list.toMappedList((e) => e.toUpperCase(), start: 1), [
        'B',
        'C',
        'D',
        'E',
      ]);
      expect(list.toMappedList((e) => e.toUpperCase(), end: 3), [
        'A',
        'B',
        'C',
      ]);
      expect(list.toMappedList((e) => e.toUpperCase(), start: 1, end: 4), [
        'B',
        'C',
        'D',
      ]);
      expect(
          list.toMappedList((e) => e.toUpperCase(), start: 2, end: 2), isEmpty);
    });

    test('respects growable parameter', () {
      final growable = [1, 2, 3].toMappedList((e) => e);
      growable.add(4);
      expect(growable, [1, 2, 3, 4]);

      final fixed = [1, 2, 3].toMappedList((e) => e, end: 2, growable: false);
      expect(fixed, [1, 2]);
      expect(() => fixed.add(3), throwsUnsupportedError);
    });

    test('throws RangeError on invalid range', () {
      expect(
          () => [1, 2, 3].toMappedList((e) => e, start: -1), throwsRangeError);
      expect(() => [1, 2, 3].toMappedList((e) => e, end: 4), throwsRangeError);
      expect(
        () => [1, 2, 3].toMappedList((e) => e, start: 2, end: 1),
        throwsRangeError,
      );
    });
  });

  group('toIndexedMappedList', () {
    test('maps full list with indices by default', () {
      expect(
        ['a', 'b', 'c'].toIndexedMappedList((e, i) => '$i:$e'),
        ['0:a', '1:b', '2:c'],
      );
    });

    test('maps empty list', () {
      expect(<String>[].toIndexedMappedList((e, i) => '$i:$e'), isEmpty);
    });

    test('maps slice passing original indices', () {
      final list = ['a', 'b', 'c', 'd'];
      expect(
        list.toIndexedMappedList((e, i) => '$i:$e', start: 1, end: 3),
        ['1:b', '2:c'],
      );
      expect(
        list.toIndexedMappedList((e, i) => '$i:$e', start: 2),
        ['2:c', '3:d'],
      );
      expect(
        list.toIndexedMappedList((e, i) => '$i:$e', end: 2),
        ['0:a', '1:b'],
      );
      expect(
        list.toIndexedMappedList((e, i) => '$i:$e', start: 2, end: 2),
        isEmpty,
      );
    });

    test('respects growable parameter', () {
      final fixed = ['a', 'b', 'c'].toIndexedMappedList(
        (e, i) => '$i:$e',
        start: 1,
        growable: false,
      );
      expect(fixed, ['1:b', '2:c']);
      expect(() => fixed.add('x'), throwsUnsupportedError);
    });

    test('throws RangeError on invalid range', () {
      expect(
        () => [1, 2].toIndexedMappedList((e, i) => i, start: -1),
        throwsRangeError,
      );
      expect(
        () => [1, 2].toIndexedMappedList((e, i) => i, end: 3),
        throwsRangeError,
      );
      expect(
        () => [1, 2].toIndexedMappedList((e, i) => i, start: 2, end: 1),
        throwsRangeError,
      );
    });
  });

  group('joinWith', () {
    test('default behavior - includes prefix and suffix', () {
      expect(<int>[].joinWith(prefix: '[', suffix: ']'), '[]');
    });

    test('ifEmpty provided - returns custom value', () {
      expect(<int>[].joinWith(prefix: '[', suffix: ']', ifEmpty: () => ''), '');
    });

    test('with items', () {
      expect(
        [
          1,
          2,
          3,
        ].joinWith(prefix: '[', delimiter: ',', suffix: ']', map: (e) => '$e'),
        '[1,2,3]',
      );
    });
  });
}
