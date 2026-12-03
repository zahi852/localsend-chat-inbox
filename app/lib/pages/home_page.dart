import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/init.dart';
import 'package:localsend_app/pages/tabs/receive_tab.dart';
import 'package:localsend_app/pages/tabs/send_tab.dart';
import 'package:localsend_app/pages/tabs/settings_tab.dart';
import 'package:localsend_app/provider/selection/chat_attachments_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/provider/ui/home_tab_provider.dart';
import 'package:localsend_app/theme.dart';
import 'package:localsend_app/util/native/cross_file_converters.dart';
import 'package:localsend_app/util/native/windows_file_drag.dart';
import 'package:localsend_app/util/window_drop_guard.dart';
import 'package:localsend_app/widget/responsive_builder.dart';
import 'package:localsend_app/widget/windows_chrome.dart';
import 'package:localsend_app/windows_palette.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:window_manager/window_manager.dart';

enum HomeTab {
  receive(Icons.wifi),
  send(Icons.send),
  settings(Icons.settings);

  const HomeTab(this.icon);

  final IconData icon;

  String get label {
    switch (this) {
      case HomeTab.receive:
        return t.receiveTab.title;
      case HomeTab.send:
        return t.sendTab.title;
      case HomeTab.settings:
        return t.settingsTab.title;
    }
  }
}

class HomePage extends StatefulWidget {
  final HomeTab initialTab;

  /// It is important for the initializing step
  /// because the first init clears the cache
  final bool appStart;

  const HomePage({
    required this.initialTab,
    required this.appStart,
    super.key,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with Refena {
  late PageController _pageController;
  HomeTab _currentTab = HomeTab.receive;

  bool _dragAndDropIndicator = false;
  final _dropGuard = WindowDropGuard();

  @override
  void initState() {
    super.initState();

    _pageController = PageController(initialPage: widget.initialTab.index);
    _currentTab = widget.initialTab;

    ensureRef((ref) async {
      ref.redux(homeTabProvider).dispatch(SetHomeTabAction(widget.initialTab));
      await postInit(context, ref, widget.appStart, _goToPage);
    });
  }

  void _goToPage(int index) {
    final tab = HomeTab.values[index];
    ref.redux(homeTabProvider).dispatch(SetHomeTabAction(tab));
    setState(() {
      _currentTab = tab;
      _pageController.jumpToPage(_currentTab.index);
    });
  }

  Widget _windowsSidebar(BuildContext context, {required bool compact}) {
    final palette = WindowsPalette.of(context);
    final brand = Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
      child: Align(
        alignment: compact ? Alignment.center : Alignment.centerLeft,
        child: Text(compact ? 'LS' : 'LocalSend', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: palette.text)),
      ),
    );
    return Container(
      width: compact ? 56 : 188,
      decoration: BoxDecoration(color: palette.sidebar, border: Border(right: BorderSide(color: palette.line))),
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 52, child: windowsCustomTitleBar ? DragToMoveArea(child: brand) : brand),
          const SizedBox(height: 4),
          for (final tab in HomeTab.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Tooltip(
                message: compact ? tab.label : '',
                child: Semantics(
                  label: compact ? tab.label : null,
                  selected: tab == _currentTab,
                  child: TextButton(
                    onPressed: () => _goToPage(tab.index),
                    style: TextButton.styleFrom(
                      foregroundColor: tab == _currentTab ? palette.text : palette.muted,
                      backgroundColor: tab == _currentTab ? palette.sidebarSelected : Colors.transparent,
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Row(
                      mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
                      children: [
                        Icon(
                          switch (tab) {
                            HomeTab.receive => Icons.inbox_outlined,
                            HomeTab.send => Icons.send_outlined,
                            HomeTab.settings => Icons.settings_outlined,
                          },
                          size: 18,
                          color: tab == _currentTab ? palette.blue : palette.muted,
                        ),
                        if (!compact) ...[const SizedBox(width: 9), Expanded(child: Text(tab.label, overflow: TextOverflow.ellipsis))],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Translations.of(context); // rebuild on locale change
    return DropTarget(
      onDragEntered: (_) {
        final accept = _dropGuard.enter(exporting: isDraggingWindowsFiles);
        setState(() {
          _dragAndDropIndicator = accept;
        });
      },
      onDragExited: (_) {
        setState(() {
          _dragAndDropIndicator = false;
        });
      },
      onDragDone: (event) async {
        final accept = _dropGuard.finish(exporting: isDraggingWindowsFiles);
        setState(() => _dragAndDropIndicator = false);
        if (!accept) return;
        if (Platform.isWindows && _currentTab == HomeTab.receive) {
          final unavailable = await addChatPaths(ref, event.files.map((file) => file.path));
          if (mounted && unavailable > 0) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$unavailable 项无法添加')));
          }
          return;
        }
        if (event.files.length == 1 && Directory(event.files.first.path).existsSync()) {
          // user dropped a directory
          await ref.redux(selectedSendingFilesProvider).dispatchAsync(AddDirectoryAction(event.files.first.path));
        } else {
          // user dropped one or more files
          await ref.redux(selectedSendingFilesProvider).dispatchAsync(AddFilesAction(
                files: event.files,
                converter: CrossFileConverters.convertXFile,
              ));
        }
        _goToPage(HomeTab.send.index);
      },
      child: ResponsiveBuilder(
        builder: (sizingInformation) {
          return Scaffold(
            body: Row(
              children: [
                if (Platform.isWindows)
                  _windowsSidebar(context, compact: sizingInformation.isMobile)
                else if (!sizingInformation.isMobile)
                  NavigationRail(
                    selectedIndex: _currentTab.index,
                    onDestinationSelected: _goToPage,
                    extended: sizingInformation.isDesktop,
                    backgroundColor: Theme.of(context).cardColorWithElevation,
                    leading: sizingInformation.isDesktop
                        ? const Column(
                            children: [
                              SizedBox(height: 20),
                              Text(
                                'LocalSend',
                                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 20),
                            ],
                          )
                        : null,
                    destinations: HomeTab.values.map((tab) {
                      return NavigationRailDestination(
                        icon: Icon(tab.icon),
                        label: Text(tab.label),
                      );
                    }).toList(),
                  ),
                Expanded(
                  child: SafeArea(
                    left: sizingInformation.isMobile,
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            if (windowsCustomTitleBar && _currentTab != HomeTab.receive)
                              SizedBox(
                                height: 40,
                                child: Row(
                                  children: [
                                    Expanded(child: DragToMoveArea(child: Container())),
                                    const WindowsTitleControls(),
                                    const SizedBox(width: 7),
                                  ],
                                ),
                              ),
                            Expanded(
                              child: PageView(
                                controller: _pageController,
                                physics: const NeverScrollableScrollPhysics(),
                                children: const [ReceiveTab(), SendTab(), SettingsTab()],
                              ),
                            ),
                          ],
                        ),
                        if (_dragAndDropIndicator)
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.file_download, size: 128),
                                const SizedBox(height: 30),
                                Text(t.sendTab.placeItems, style: Theme.of(context).textTheme.titleLarge),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: !Platform.isWindows && sizingInformation.isMobile
                ? NavigationBar(
                    selectedIndex: _currentTab.index,
                    onDestinationSelected: _goToPage,
                    destinations: HomeTab.values.map((tab) {
                      return NavigationDestination(icon: Icon(tab.icon), label: tab.label);
                    }).toList(),
                  )
                : null,
          );
        },
      ),
    );
  }
}
