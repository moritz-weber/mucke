import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get_it/get_it.dart';

import '../state/navigation_store.dart';
import '../theming.dart';

class CoverSliverAppBar extends StatefulWidget {
  const CoverSliverAppBar({
    Key? key,
    required this.title,
    this.subtitle,
    this.subtitle2,
    required this.actions,
    required this.cover,
    required this.backgroundColor,
    this.button,
    this.onTapSubtitle,
    this.onTapCover,
    this.titleAlignment = Alignment.center,
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final String? subtitle2;
  final List<Widget> actions;
  final Widget cover;
  final Color backgroundColor;
  final Widget? button;
  final AsyncCallback? onTapSubtitle;
  final VoidCallback? onTapCover;
  final Alignment titleAlignment;

  @override
  State<CoverSliverAppBar> createState() => _CoverSliverAppBarState();
}

class _CoverSliverAppBarState extends State<CoverSliverAppBar> {
  double _actionsWidth = 0.0;

  double get maxHeight => 220 + MediaQuery.of(context).padding.top;
  double get minHeight => kToolbarHeight + MediaQuery.of(context).padding.top;

  @override
  Widget build(BuildContext context) {
    final navStore = GetIt.I<NavigationStore>();

    return SliverAppBar(
      pinned: true,
      expandedHeight: maxHeight - MediaQuery.of(context).padding.top,
      backgroundColor: Colors.transparent,
      elevation: 0.0,
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      flexibleSpace: Header(
        minHeight: minHeight,
        maxHeight: maxHeight,
        backgroundColor: widget.backgroundColor,
        cover: widget.cover,
        title: widget.title,
        subtitle: widget.subtitle,
        subtitle2: widget.subtitle2,
        button: widget.button,
        onTapSubtitle: widget.onTapSubtitle,
        onTapCover: widget.onTapCover,
        titleAlignment: widget.titleAlignment,
        actionsWidth: _actionsWidth,
      ),
      leading: IconButton(
        icon: const Icon(Icons.chevron_left_rounded),
        onPressed: () => navStore.pop(context),
      ),
      actions: [
        _MeasureSize(
          onSizeChanged: (size) {
            if (!mounted) return;
            if ((size.width - _actionsWidth).abs() > 0.5) {
              setState(() => _actionsWidth = size.width);
            }
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: widget.actions,
          ),
        ),
      ],
      snap: true,
      floating: true,
    );
  }
}

class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onSizeChanged, required Widget child})
      : super(child: child);

  final ValueChanged<Size> onSizeChanged;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureSize(onSizeChanged);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasureSize renderObject) {
    renderObject.onSizeChanged = onSizeChanged;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onSizeChanged);

  ValueChanged<Size> onSizeChanged;
  Size? _lastSize;

  @override
  void performLayout() {
    super.performLayout();
    final size = this.size;
    if (_lastSize != size) {
      _lastSize = size;
      WidgetsBinding.instance.addPostFrameCallback((_) => onSizeChanged(size));
    }
  }
}

class Header extends StatelessWidget {
  const Header({
    Key? key,
    required this.maxHeight,
    required this.minHeight,
    required this.title,
    this.subtitle,
    this.subtitle2,
    required this.cover,
    required this.backgroundColor,
    this.button,
    this.onTapSubtitle,
    this.onTapCover,
    this.titleAlignment = Alignment.center,
    this.actionsWidth = 0.0,
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final String? subtitle2;
  final Widget cover;
  final Color backgroundColor;
  final double maxHeight;
  final double minHeight;
  final Widget? button;
  final AsyncCallback? onTapSubtitle;
  final VoidCallback? onTapCover;
  final Alignment titleAlignment;
  final double actionsWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final expandRatio = _calculateExpandRatio(constraints);
        final expandRatio2 = _calculateExpandRatio2(constraints);
        final animation = AlwaysStoppedAnimation(expandRatio);
        final animation2 = AlwaysStoppedAnimation(expandRatio2);

        return Stack(
          fit: StackFit.expand,
          children: [
            _buildGradient(animation, context),
            _buildImage(animation, context),
            if (button != null) _buildButton(animation, context),
            _buildTitle(
              animation,
              animation2,
              context,
              title: title,
              subtitle: subtitle,
              subtitle2: subtitle2,
              onTapSubtitle: onTapSubtitle,
              titleAlignment: titleAlignment,
              actionsWidth: actionsWidth,
            ),
          ],
        );
      },
    );
  }

  double _calculateExpandRatio(BoxConstraints constraints) {
    var expandRatio =
        (constraints.maxHeight - minHeight) / (maxHeight - minHeight);
    if (expandRatio > 1.0) expandRatio = 1.0;
    if (expandRatio < 0.0) expandRatio = 0.0;
    return expandRatio;
  }

  double _calculateExpandRatio2(BoxConstraints constraints) {
    var expandRatio =
        (constraints.maxHeight - minHeight) / (maxHeight - minHeight);
    if (expandRatio > 1.0)
      expandRatio = 1.0;
    else if (expandRatio < 0.8)
      expandRatio = 0.0;
    else
      expandRatio = (expandRatio - 0.8) * 5;
    return expandRatio;
  }

  Align _buildTitle(
    Animation<double> animation,
    Animation<double> animation2,
    BuildContext context, {
    required String title,
    String? subtitle,
    String? subtitle2,
    AsyncCallback? onTapSubtitle,
    required Alignment titleAlignment,
    required double actionsWidth,
  }) {
    final rightMargin = math.max(56.0, actionsWidth + 8.0);
    return Align(
      alignment: AlignmentTween(
        begin: titleAlignment,
        end: Alignment.topLeft,
      ).evaluate(animation),
      child: Container(
        margin: EdgeInsets.only(
          top: Tween<double>(
            begin: MediaQuery.of(context).padding.top,
            end: kToolbarHeight + MediaQuery.of(context).padding.top + 8,
          ).evaluate(animation),
          left: Tween<double>(begin: 56, end: 152).evaluate(animation),
          right: Tween<double>(begin: rightMargin, end: 16).evaluate(animation),
          bottom: Tween<double>(begin: 0, end: 16).evaluate(animation),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: Tween<double>(begin: 16, end: 24).evaluate(animation),
                color: Colors.white,
                fontWeight: FontWeight.lerp(
                  FontWeight.w400,
                  FontWeight.w600,
                  Tween<double>(begin: 0, end: 1).evaluate(animation),
                ),
                height: 1.1,
              ),
            ),
            Container(
              height: Tween<double>(begin: 0, end: 8).evaluate(animation),
              width: 10.0,
            ),
            if (subtitle != null)
              _buildSubtitle(
                context,
                subtitle,
                animation,
                animation2,
                onTapSubtitle,
              ),
            if (subtitle2 != null)
              Text(
                subtitle2,
                style: TextStyle(
                  fontSize:
                      Tween<double>(begin: 0, end: 13).evaluate(animation),
                  color: Colors.white.withValues(alpha: 
                    Tween<double>(begin: 0, end: 1).evaluate(animation2),
                  ),
                  fontWeight: FontWeight.w300,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtitle(
      BuildContext context,
      String subtitle,
      Animation<double> animation,
      Animation<double> animation2,
      AsyncCallback? onTapSubtitle) {
    if (onTapSubtitle == null)
      return Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        style: TextStyle(
          fontSize: Tween<double>(begin: 0, end: 16).evaluate(animation),
          color: Colors.white.withValues(alpha: 
              Tween<double>(begin: 0, end: 1).evaluate(animation2)),
          fontWeight: FontWeight.w500,
        ),
      );
    return GestureDetector(
        onTap: onTapSubtitle,
        child: Container(
          color: Colors.transparent,
          child: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              fontSize: Tween<double>(begin: 0, end: 16).evaluate(animation),
              color: Colors.white.withValues(alpha: 
                  Tween<double>(begin: 0, end: 1).evaluate(animation2)),
              fontWeight: FontWeight.w500,
            ).underlined(),
          ),
        ));
  }

  Widget _buildButton(Animation<double> animation, BuildContext context) {
    return Positioned(
      width: 96,
      height: 56,
      right: HORIZONTAL_PADDING,
      top: Tween<double>(
        begin: kToolbarHeight + MediaQuery.of(context).padding.top + 120,
        end: kToolbarHeight + MediaQuery.of(context).padding.top + 72 + 24,
      ).evaluate(animation),
      child: Align(child: button!, alignment: Alignment.bottomRight),
    );
  }

  Widget _buildImage(Animation<double> animation, BuildContext context) {
    final image = Container(
      clipBehavior: Clip.antiAlias,
      child: cover,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4.0),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );

    return Positioned(
      width: 120,
      height: 120,
      left: HORIZONTAL_PADDING,
      top: Tween<double>(
        begin: kToolbarHeight + MediaQuery.of(context).padding.top + 180,
        end: kToolbarHeight + MediaQuery.of(context).padding.top,
      ).evaluate(animation),
      child: onTapCover == null
          ? image
          : GestureDetector(
              onTap: onTapCover,
              child: image,
            ),
    );
  }

  Container _buildGradient(Animation<double> animation, BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            backgroundColor,
            ColorTween(
                  begin: backgroundColor,
                  end: Theme.of(context).scaffoldBackgroundColor,
                ).evaluate(animation) ??
                Colors.transparent,
          ],
          stops: const [0, 1],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }
}
