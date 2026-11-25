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

part of 'package:flutter_jvx/src/model/component/fl_component_model.dart';

class FlEditorModel extends FlComponentModel {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// No navigation
  static const int NAVIGATION_NONE = 0;
  /// Jump from cell to cell without changing row
  static const int NAVIGATION_CELL_AND_FOCUS = 1;
  /// Jump from cell to cell with changing row
  static const int NAVIGATION_CELL_AND_ROW_AND_FOCUS = 2;
  /// Jump from row to row
  static const int NAVIGATION_ROW_AND_FOCUS = 3;

  /// If the last change to this model changed the editor.
  bool changedCellEditor = false;

  /// The data provider of the editor.
  String dataProvider = "";

  /// The column name of the editor.
  String columnName = "";

  /// The json of the editor.
  Map<String, dynamic> json = {};

  /// If the editor should save immediately.
  bool savingImmediate = false;

  /// The tab navigation mode
  int tabNavigationMode = NAVIGATION_NONE;

  /// The enter navigation mode
  int enterNavigationMode = NAVIGATION_NONE;

  /// If this editor should have a clear icon.
  bool get hideClearIcon => styles.contains(FlComponentModel.STYLE_NO_CLEAR_ICON);

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  FlEditorModel();

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  FlEditorModel get defaultModel => FlEditorModel();

  @override
  void applyFromJson(Map<String, dynamic> newJson) {
    // We have to give the editor wrapper all the necessary information for the layout.
    super.applyFromJson(newJson);

    ParseUtil.applyJsonToJson(newJson, json);

    columnName = getPropertyValue(
      json: newJson,
      key: ApiObjectProperty.columnName,
      defaultValue: defaultModel.columnName,
      currentValue: columnName,
    );

    dataProvider = getPropertyValue(
      json: newJson,
      key: ApiObjectProperty.dataRow,
      defaultValue: defaultModel.dataProvider,
      currentValue: dataProvider,
    );

    savingImmediate = getPropertyValue(
      json: newJson,
      key: ApiObjectProperty.savingImmediate,
      defaultValue: defaultModel.savingImmediate,
      currentValue: savingImmediate,
    );

    tabNavigationMode = getPropertyValue(
      json: newJson,
      key: ApiObjectProperty.tabNavigationMode,
      defaultValue: defaultModel.tabNavigationMode,
      currentValue: tabNavigationMode,
    );

    enterNavigationMode = getPropertyValue(
      json: newJson,
      key: ApiObjectProperty.enterNavigationMode,
      defaultValue: defaultModel.enterNavigationMode,
      currentValue: enterNavigationMode,
    );

    changedCellEditor = newJson.keys.contains(ApiObjectProperty.cellEditor);
  }

  /// Applies component specific layout size information
  void applyComponentInformation(FlComponentModel componentModel) {
    preferredSize ??= componentModel.preferredSize;
    minimumSize ??= componentModel.minimumSize;
    maximumSize ??= componentModel.maximumSize;
  }
}
