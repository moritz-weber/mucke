import 'package:flutter_test/flutter_test.dart';
import 'package:mucke/domain/entities/home_widgets/album_of_day.dart';
import 'package:mucke/domain/entities/home_widgets/history.dart';
import 'package:mucke/domain/entities/home_widgets/home_widget.dart';
import 'package:mucke/domain/entities/home_widgets/removed_home_widget.dart';
import 'package:mucke/domain/repositories/home_widget_repository.dart';
import 'package:mucke/presentation/state/home_page_store.dart';

class FakeHomeWidgetRepository extends Fake implements HomeWidgetRepository {
  final List<RemovedHomeWidget> restored = [];

  @override
  Future<RemovedHomeWidget> removeHomeWidget(HomeWidget homeWidget) async =>
      RemovedHomeWidget(homeWidget: homeWidget, position: homeWidget.position);

  @override
  Future<bool> restoreHomeWidget(RemovedHomeWidget removed) async {
    restored.add(removed);
    return true;
  }
}

void main() {
  test('HomePageStore should undo the latest removal once', () async {
    final repository = FakeHomeWidgetRepository();
    final sut = HomePageStore(homeWidgetRepository: repository);
    final first = HomeAlbumOfDay(position: 0);
    final second = HomeHistory(position: 1);

    expect(await sut.undoRemoval(), isFalse);
    await sut.removeHomeWidget(first);
    sut.removeHomeWidget(second);

    expect(await sut.undoRemoval(), isTrue);
    expect(repository.restored, hasLength(1));
    expect(repository.restored.single.homeWidget, second);
    expect(sut.restoredWidgets, {1: 'HomeWidgetType.history'});
    expect(await sut.undoRemoval(), isFalse);
  });
}
