import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/presentation/state/removal_undo_controller.dart';

void main() {
  test('dispose cancels the restored-song highlight timer', () async {
    var clearCount = 0;
    final controller = RemovalUndoController<int>(
      restore: (_) async => true,
      getHighlightKeys: (value) => {value: '$value'},
      onHighlight: (_) {},
      onClearHighlight: () => clearCount++,
      highlightDuration: const Duration(milliseconds: 20),
    );

    await controller.trackRemoval(Future.value(1));
    expect(await controller.undo(), isTrue);

    controller.dispose();
    await Future.delayed(const Duration(milliseconds: 40));

    expect(clearCount, 1);
  });
}
