import 'package:flutter/material.dart';
import 'package:flutter_no_internet_widget/src/offline/offline_widget_type.dart';

/// If the FullScreen selected, please enter all the values for this class
class BottomSheetWidget extends OfflineWidgetType implements IWidgetAction {
  ///Fullscreen Widget Constructor
  BottomSheetWidget(
    this.context, {
    this.child,
    this.height,
    this.backgroundColor,
  });

  ///Provide a full screen widget
  final Widget? child;

  ///Bottom Sheet's height
  final double? height;

  ///Provide the current Context
  final BuildContext context;

  ///Provide the current Context
  final Color? backgroundColor;

  @override
  ///Hide Default BottomSheet widget
  void hide(BuildContext context) {
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) navigator.pop();
  }

  @override
  ///Display Default BottomSheet widget
  Future<void> display(BuildContext context) async {
    final mediaQuery = MediaQuery.of(context);
    final sheetHeight = height ?? mediaQuery.size.height * 0.9;
    final sheetElevation = mediaQuery.size.height * 0.1;
    final sheetRadius = mediaQuery.size.height * 0.1;

    await showModalBottomSheet<Widget>(
      isDismissible: false,
      isScrollControlled: true,
      elevation: sheetElevation,
      enableDrag: false,
      backgroundColor: backgroundColor ?? Colors.white,
      context: context,
      builder: (builder) {
        return Container(
          height: sheetHeight,
          color: Colors.transparent,
          child:
              child ??
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(sheetRadius),
                    topRight: Radius.circular(sheetRadius),
                  ),
                ),
                child: const Center(child: Text('This is a modal sheet')),
              ),
        );
      },
    );
  }
}
