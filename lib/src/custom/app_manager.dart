/*
 * Copyright 2022 SIB Visions GmbH
 *
 * Licensed under the Apache License, Version 2.0 (the "License"); you may not
 * use this file except in compliance with the License. You may obtain a copy of
 * the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
 * WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
 * License for the specific language governing permissions and limitations under
 * the License.
 */

import 'dart:collection';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:universal_io/io.dart';

import '../components/list/fl_list_entry.dart';
import '../mask/menu/menu.dart';
import '../model/api_interaction.dart';
import '../model/command/base_command.dart';
import '../model/component/fl_component_model.dart';
import '../model/config/application_parameters.dart';
import '../model/menu/menu_model.dart';
import '../model/request/api_request.dart';
import 'custom_component.dart';
import 'custom_menu_item.dart';
import 'custom_screen.dart';

typedef ResendRequestFunction = Future<Response> Function({Map<String, String>? headers, Map<String, Cookie>? cookies});

abstract class AppManager {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Map of all registered customs screens.
  final LinkedHashMap<String, CustomScreen> _customScreens = LinkedHashMap();

  /// Access to the map of registered custom screens.
  LinkedHashMap<String, CustomScreen> get customScreens => LinkedHashMap.of(_customScreens);

  /// Custom components that will replace original components.
  final Map<String, CustomComponent> _replaceComponents = {};

  /// Access to the map of replace components
  Map<String, CustomComponent> get replaceComponents => Map.unmodifiableOf(_replaceComponents);

  /// The menu item, which is the way to access the registered screens.
  ///
  /// If there is no menu item for a custom screen, we will either:
  /// * Use the original menu item (if this screen replaces an existing screen).
  /// * Create a menu item on best-effort basis using properties of the screen.
  final Map<String, CustomMenuItem> _customMenuItems = {};

  /// Access to the map of custom menu items.
  Map<String, CustomMenuItem> get customMenuItems => Map.unmodifiableOf(_customMenuItems);

  /// Map of all custom list entry builder.
  final Map<String, ListEntryBuilder> _customListEntryBuilder = {};

  /// Access to the map of custom list entry builder.
  Map<String, ListEntryBuilder> get customListEntryBuilder => Map.unmodifiableOf(_customListEntryBuilder);

  /// Map of all device button actions.
  final Map<String, DeviceButtonAction> _deviceButtonActions = {};

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  AppManager();

  /// Called after [FlutterUI] finished initializing.
  ///
  /// Can be used to initialize the manager using async methods.
  Future<void> init() async {}

  /// Called when [FlutterUI] is being disposed.
  ///
  /// Can be used to dispose this manager.
  void dispose() {}

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // User-defined methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Registers a custom screen which either replaces an existing screen or adds a new one.
  ///
  /// Although it is recommended to provide your own menu item via [menuItem],
  /// especially when creating a new screen or replacing a screen in offline mode.
  /// there are ways to evade a missing menu item:
  /// * In case of a replacing screen and the screen is only shown online,
  /// the menu item provided by the original screen is being used.
  /// * Otherwise, a menu item is constructed using values from [customScreen].
  ///
  /// A [menuItem] is required when registering an offline screen ([CustomScreen.offline]).
  void registerScreen(
    CustomScreen customScreen, {
    CustomMenuItem? menuItem,
  }) {
    assert(
      !customScreen.showOffline || customScreen.showOnline || menuItem != null,
      "Custom offline screens require a menu entry.",
    );

    if (menuItem != null) {
      _customMenuItems[customScreen.key] = menuItem;
    }

    _customScreens[customScreen.key] = customScreen;
  }

  /// Defines a custom component which is a replacement for an existing component
  void replaceComponent(CustomComponent customComponent) {
    _replaceComponents[customComponent.componentName] = customComponent;
  }

  /// Registers a custom list entry builder for the given [componentName]
  void registerListEntryBuilder(String componentName, ListEntryBuilder builder) {
    _customListEntryBuilder[componentName] = builder;
  }

  /// Gets called on menu mode selection. Default implementation returns original [currentMode]
  MenuMode onMenuMode(MenuMode currentMode) => currentMode;

  /// Gets called on menu model selection.
  void modifyMenuModel(MenuModel menuModel) {}

  /// This lets you modify the list of actions shown in the app bar.
  List<Widget> getAdditionalActions() => [];

  /// Can be used to modify the headers for each request
  void modifyHeaders(ApiRequest? request, Map<String, dynamic> headers) {}

  /// Can be used to modify the cookie list for each request
  void modifyCookies(ApiRequest? request, List<Cookie> cookies) {}

  /// Can be used to modify the application parameters before they get updated via [IUiService.updateApplicationParameters]
  void modifyApplicationParameters(ApplicationParameters applicationParameters) {}

  /// Can be used to modify a command which is to be executed. Default implementation returns original [sentCommand]
  /// This method can be used to modify command properties, return a different command or even return null to cancel the command.
  ///
  /// Be warned! This method gets executed on every possible command.
  /// Significant performance issues can arise in the whole application the more this function takes to compute.
  /// This method can be called multiple times within a second.
  BaseCommand? interceptCommand(BaseCommand sentCommand) => sentCommand;

  /// Can be used to modify the commands which follow on a recently executed command.
  /// This method can be used to modify command properties, return different commands or remove commands to cancel them.
  ///
  /// Be warned! This method gets executed on every possible command.
  /// Significant performance issues can arise in the whole application the more this function takes to compute.
  /// This method can be called multiple times within a second.
  void modifyFollowUpCommands(BaseCommand parentCommand, List<BaseCommand> followUpCommands) {}

  /// Can be used to modify the responses list after each request
  void modifyResponses(ApiInteraction interaction) {}

  /// Can be used to change the request or log request uri
  void beforeRequest(ApiRequest request, Uri uri) {}

  /// Is called when a response is returned, use the [resendRequest] function to resend the original request.
  /// Useful for 2FA or retry.
  ///
  /// Currently [Response.data] is always going to be a [Uint8List] to provide maximum flexibility.
  Future<Response> handleResponse(
    ApiRequest request,
    Response originalResponse,
    ResendRequestFunction resendRequest,
  ) =>
      Future.value(originalResponse);

  /// Shows a document and returns [true] if processing should stop (consumed) or [false] if
  /// processing should continue (not consumed)
  bool showDocument(ApiRequest? request, String url) {
    return false;
  }

  /// Is called if a new startup is initiated.
  Future<void> onInitStartup() async {}

  /// Is called if a new startup is successfully finished.
  void onSuccessfulStartup() {}

  /// Is called when going to the menu.
  ///
  /// This happens either directly after the startup (in case of an auto-login) or after the login.
  void onMenuPage() {}

  /// Is called when going to a workscreen.
  void onScreenPage(String screenName) {}

  /// Is called when going to the settings.
  void onSettingPage() {}

  /// Is called when going to the login.
  void onLoginPage() {}

  /// Gets a custom handler for server-side push messages
  PushMessageHandler? getPushMessageHandler() => null;

  /// Registers a device button action by name
  void registerDeviceButtonAction(String name, DeviceButtonAction? action) {
    if (action == null) {
      _deviceButtonActions.remove(name);
    }
    else {
      _deviceButtonActions[name] = action;
    }
  }

  /// Gets a specific device button action
  DeviceButtonAction? getDeviceButtonAction(String name) {
    return _deviceButtonActions[name];
  }
}

abstract class PushMessageHandler {

  /// Handles given message and returns [true] if message shouldn't be handled by default
  /// handler. If [false] the message will be handled by default implementation.
  bool handleMessage(dynamic data);
}

typedef DeviceButtonAction = void Function(FlButtonModel model);
