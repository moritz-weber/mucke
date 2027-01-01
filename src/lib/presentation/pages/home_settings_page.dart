import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';
import 'package:mucke/l10n/localizations.dart';
import 'package:reorderables/reorderables.dart';

import '../../domain/entities/home_widgets/home_widget.dart';
import '../home_widgets/album_of_day_repr.dart';
import '../home_widgets/artist_of_day_repr.dart';
import '../home_widgets/history_repr.dart';
import '../home_widgets/home_widget_repr.dart';
import '../home_widgets/playlists_repr.dart';
import '../home_widgets/shuffle_all_repr.dart';
import '../home_widgets/whats_new_repr.dart';
import '../state/home_page_store.dart';
import '../state/navigation_store.dart';
import '../state/settings_store.dart';
import '../theming.dart';
import '../widgets/custom_modal_bottom_sheet.dart';
import '../widgets/removal_snackbar.dart';
import '../widgets/swipe_to_remove.dart';

class HomeSettingsPage extends StatelessWidget {
  const HomeSettingsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final homeStore = GetIt.I<HomePageStore>();
    final navStore = GetIt.I<NavigationStore>();
    final settingsStore = GetIt.I<SettingsStore>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          L10n.of(context)!.homeCustomization,
          style: TEXT_HEADER,
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => navStore.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _onTapAdd(context),
          ),
        ],
      ),
      body: Observer(
        builder: (context) {
          final widgetReprs = homeStore.homeWidgetsStream.value ?? <HomeWidgetRepr>[];
          final restoredWidgets = homeStore.restoredWidgets;

          return Scrollbar(
            child: CustomScrollView(
              slivers: [
                ReorderableSliverList(
                  delegate: ReorderableSliverChildBuilderDelegate(
                    (context, int index) {
                      final widgetRepr = widgetReprs[index];
                      return SwipeToRemove(
                        key: ValueKey('${widgetRepr.homeWidgetEntity.type}-$index'),
                        isRestored:
                            restoredWidgets[index] == widgetRepr.homeWidgetEntity.type.toString(),
                        threshold: settingsStore.swipeThreshold,
                        child: ListTile(
                          title: Text(
                            widgetRepr.title(context),
                            style: widgetRepr.isVisible
                                ? null
                                : TextStyle(color: TEXT_SMALL_SUBTITLE.color),
                          ),
                          leading: Icon(widgetRepr.icon),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widgetRepr.hasParameters)
                                IconButton(
                                  onPressed: () {
                                    navStore.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => widgetRepr.formPage()!,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit_rounded),
                                ),
                            ],
                          ),
                          contentPadding: const EdgeInsets.fromLTRB(
                            HORIZONTAL_PADDING,
                            8.0,
                            0.0,
                            8.0,
                          ),
                        ),
                        icon: Icons.delete_forever_rounded,
                        onRemove: () => unawaited(_removeHomeWidget(context, widgetRepr)),
                      );
                    },
                    childCount: widgetReprs.length,
                  ),
                  onReorder: (oldIndex, newIndex) {
                    homeStore.moveHomeWidget(oldIndex, newIndex);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _removeHomeWidget(
    BuildContext context,
    HomeWidgetRepr widgetRepr,
  ) async {
    final homeStore = GetIt.I<HomePageStore>();
    try {
      await homeStore.removeHomeWidget(widgetRepr.homeWidgetEntity);
      showRemovalSnackBar(
        context,
        message: L10n.of(context)!.homeWidgetRemoved(widgetRepr.title(context)),
        onUndo: homeStore.undoRemoval,
      );
    } catch (_) {
      // removal failed — no snackbar with Undo
    }
  }

  Future<void> _onTapAdd(BuildContext context) async {
    final homeStore = GetIt.I<HomePageStore>();
    final homeWidgets = homeStore.homeWidgetsStream.value ?? <HomeWidgetRepr>[];
    // The "What's new" widget is a singleton: it stays in the list after being
    // dismissed, so it must not be offered for adding again.
    final hasWhatsNew = homeWidgets.any(
      (homeWidgetRepr) => homeWidgetRepr.homeWidgetEntity.type == HomeWidgetType.whats_new,
    );

    final homeWidgetReprs = [
      ShuffleAllRepr.fromPosition(homeWidgets.length),
      AlbumOfDayRepr.fromPosition(homeWidgets.length),
      ArtistOfDayRepr.fromPosition(homeWidgets.length),
      HistoryRepr.fromPosition(homeWidgets.length),
      PlaylistsRepr.fromPosition(homeWidgets.length),
      if (!hasWhatsNew) WhatsNewRepr.fromPosition(homeWidgets.length),
    ];

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Observer(builder: (context) {
        return MyBottomSheet(
          widgets: [
            ListTile(
              title: Text(
                L10n.of(context)!.addWidgetToHome,
                style: TEXT_HEADER_S,
              ),
              tileColor: DARK2,
            ),
            for (final homeWidgetRepr in homeWidgetReprs)
              ListTile(
                title: Text(homeWidgetRepr.title(context)),
                leading: Icon(homeWidgetRepr.icon),
                onTap: () {
                  homeStore.addHomeWidget(homeWidgetRepr.homeWidgetEntity);
                  Navigator.of(context).pop();
                },
              ),
          ],
        );
      }),
    );
  }
}
