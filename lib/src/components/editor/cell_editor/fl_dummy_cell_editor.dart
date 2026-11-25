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

import 'package:flutter/widgets.dart';

import '../../../model/component/editor/cell_editor/cell_editor_model.dart';
import '../../../model/component/fl_component_model.dart';
import '../../base_wrapper/base_comp_wrapper_widget.dart';
import '../../base_wrapper/fl_stateless_data_widget.dart';
import '../../dummy/fl_dummy_widget.dart';
import '../text_field/fl_text_field_widget.dart';
import 'i_cell_editor.dart';

class FlDummyCellEditor extends ICellEditor<FlDummyModel, ICellEditorModel, dynamic> {
  dynamic _value;

  FlDummyCellEditor()
      : super(
          model: ICellEditorModel(),
          cellEditorJson: {},
          dataProvider: "",
          columnName: "",
          onValueChange: _noopValueChange,
          onEndEditing: _noopEndEditing,
        );

  @override
  void dispose() {}

  @override
  createWidget(Map<String, dynamic>? json, {WidgetWrapper? wrapper, BuildContext? context}) {
    return FlDummyWidget(model: createWidgetModel());
  }

  @override
  FlDummyModel createWidgetModel() => FlDummyModel();

  @override
  void setValue(value) {
    _value = value;
  }

  @override
  Future<dynamic> getValue() async {
    return _value;
  }

  @override
  String formatValue(dynamic value) {
    return value?.toString() ?? "";
  }

  @override
  double? getEditorWidth(Map<String, dynamic>? json) {
    return null;
  }

  @override
  double? getEditorHeight(Map<String, dynamic>? json) {
    return FlTextFieldWidget.TEXT_FIELD_HEIGHT;
  }

  static void _noopValueChange(dynamic ignore, ValueChangeType changeType) {}
  static void _noopEndEditing(dynamic ignore, [String? action]) {}
}
