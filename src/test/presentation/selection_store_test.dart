import 'package:flutter_test/flutter_test.dart';

import 'package:mucke/presentation/state/selection_store.dart';

void main() {
  test('should reset the selection when the number of items changes', () {
    final sut = SelectionStore()..setItemCount(3);
    sut.toggleMultiSelect();
    sut.setSelected(true, 2);

    sut.setItemCount(3);
    expect(sut.isSelected, [false, false, true]);

    // e.g. an entry was restored
    sut.setItemCount(4);
    expect(sut.isSelected, [false, false, false, false]);
    expect(sut.isMultiSelectEnabled, true);
  });
}
