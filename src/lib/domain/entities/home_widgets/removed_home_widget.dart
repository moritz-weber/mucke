import 'home_widget.dart';

/// A home widget removed from the list, including its original position.
class RemovedHomeWidget {
  const RemovedHomeWidget({required this.homeWidget, required this.position});

  final HomeWidget homeWidget;
  final int position;
}
