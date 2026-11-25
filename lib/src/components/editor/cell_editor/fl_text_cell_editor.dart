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

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:html_editor_enhanced/html_editor.dart';

import '../../../model/component/editor/cell_editor/cell_editor_model.dart';
import '../../../model/component/fl_component_model.dart';
import '../../../util/parse_util.dart';
import '../../base_wrapper/base_comp_wrapper_widget.dart';
import '../password_field/fl_password_field_widget.dart';
import '../text_area/fl_text_area_widget.dart';
import '../text_field/fl_html_text_field_widget.dart';
import '../text_field/fl_text_field_widget.dart';
import 'i_cell_editor.dart';

class FlTextCellEditor extends IFocusableCellEditor<FlTextFieldModel, ICellEditorModel, String> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Constants
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Content type for using a single line editor.
  static const String TEXT_PLAIN_SINGLELINE = "text/plain;singleline";

  /// Content type for using a multi line line editor.
  static const String TEXT_PLAIN_MULTILINE = "text/plain;multiline";

  /// Content type for using a multi line line editor.
  static const String TEXT_PLAIN_WRAPPEDMULTILINE = "text/plain;wrappedmultiline";

  /// Content type for using a single line password editor.
  static const String TEXT_PLAIN_PASSWORD = "text/plain;password";

  /// Content type for using a multi line html editor.
  static const String TEXT_HTML = "text/html";

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// The [HtmlEditorController] of the [HtmlEditor] widget.
  final HtmlEditorController htmlController = HtmlEditorController();

  // /// The [HtmlEditorController] of the [QuillHtmlEditor] widget.
  // final QuillEditorController htmlController = QuillEditorController();

  /// The [TextEditingController] of the [TextField] widget.
  final TextEditingController textController = TextEditingController();

  /// If the [HtmlEditor] has been initialized.
  bool htmlInitialized = false;

  /// The last created Widget.
  FlTextFieldModel? lastWidgetModel;

  /// If the cell editor is an html editor.
  bool get isHtml => model.contentType == TEXT_HTML;

  /// If the cell editor is initialized.
  bool get isInitialized => !isHtml || htmlInitialized;

  /// The last value.
  dynamic lastReceivedValue;

  /// The last sent value;
  dynamic lastSentValue;

  // Whether setValue was called
  bool hasValue = false;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  FlTextCellEditor({
    required super.cellEditorJson,
    required super.dataProvider,
    required super.columnName,
    required super.columnDefinition,
    super.isInTable,
    required super.onValueChange,
    required super.onEndEditing,
    super.onFocusChanged,
  }) : super(
          model: ICellEditorModel(),
        );

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Interface implementation
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  void setValue(dynamic value) {
    lastReceivedValue = value;

    _setValueIntern(value);
  }

  @override
  Widget createWidget(Map<String, dynamic>? json, {WidgetWrapper? wrapper, BuildContext? context}) {
    FlTextFieldModel widgetModel = createWidgetModel();

    applyEditorJson(widgetModel, json);

    lastWidgetModel = widgetModel;

    var textLimitFormatter =
        LengthLimitingTextInputFormatter(columnDefinition?.length, maxLengthEnforcement: MaxLengthEnforcement.enforced);

    _fixEditorEnableStatus();

    switch (model.contentType) {
      case (TEXT_PLAIN_WRAPPEDMULTILINE):
      case (TEXT_PLAIN_MULTILINE):
        return FlTextAreaWidget(
          model: widgetModel as FlTextAreaModel,
          valueChanged: (value, changeType) => onValueChange(value, changeType),
          endEditing: (value, [action]) => onEndEditing(value, action),
          focusNode: focusNode,
          textController: textController,
          isMandatory: columnDefinition?.nullable == false,
          inputFormatters: [textLimitFormatter],
          hideClearIcon: model.hideClearIcon,
          showCopy: model.showCopy,
          autoWrap: model.contentType == TEXT_PLAIN_WRAPPEDMULTILINE
        );
      case (TEXT_HTML):
        return FlHtmlTextFieldWidget(
          model: widgetModel,
          valueChanged: (value, changeType) => onValueChange(value, changeType),
          endEditing: (value, [action]) => onEndEditing(value, action),
          htmlController: htmlController,
          onFocusChanged: focusChanged,
          onInit: () {
            htmlInitialized = true;
            setValue(lastReceivedValue);
            _fixEditorEnableStatus();
          },
        );
      // return FlQuillHtmlTextFieldWidget(
      //   model: widgetModel,
      //   valueChanged: onValueChange,
      //   endEditing: onEndEditing,
      //   htmlController: htmlController,
      //   focusNode: focusNode,
      //   onInit: () {
      //     htmlInitialized = true;
      //     setValue(lastReceivedValue);
      //   },
      // );
      case (TEXT_PLAIN_PASSWORD):
        return FlPasswordWidget(
          model: widgetModel as FlPasswordFieldModel,
          valueChanged: (value, changeType) => onValueChange(value, changeType),
          endEditing: (value, [action]) => onEndEditing(value, action),
          focusNode: focusNode,
          textController: textController,
          isMandatory: columnDefinition?.nullable == false,
          inputFormatters: [textLimitFormatter],
          hideClearIcon: model.hideClearIcon,
          showPlainText: model.showPlainText,
          showCopy: model.showCopy,
          showPasswordStrength: model.showPasswordStrength,
          hidePasswordStrengthLabel: !hasValue && textController.text.isEmpty
        );
      case (TEXT_PLAIN_SINGLELINE):
      default:
        return FlTextFieldWidget(
          model: widgetModel,
          valueChanged: (value, changeType) => onValueChange(value, changeType),
          endEditing: (value, [action]) => onEndEditing(value, action),
          focusNode: focusNode,
          textController: textController,
          isMandatory: columnDefinition?.nullable == false,
          inputFormatters: [textLimitFormatter],
          hideClearIcon: model.hideClearIcon,
          showCopy: model.showCopy,
        );
    }
  }

  @override
  createWidgetModel() {
    switch (model.contentType) {
      case (TEXT_PLAIN_WRAPPEDMULTILINE):
      case (TEXT_PLAIN_MULTILINE):
        return FlTextAreaModel();
      case (TEXT_PLAIN_PASSWORD):
        return FlPasswordFieldModel();
      case (TEXT_HTML):
      case (TEXT_PLAIN_SINGLELINE):
      default:
        return FlTextFieldModel();
    }
  }

  @override
  void dispose() {
    textController.dispose();

    super.dispose();
  }

  @override
  Future<String?> getValue() async {
    if (isInitialized) {
      if (isHtml) {
        var html = await htmlController.getText();

        if (html.isNotEmpty) {
          if (!html.startsWith("<html>")) {
            html = "<html>$html";
          }

          if (!html.endsWith("</html>")) {
            html = "$html</html>";
          }
        }

        return html;
      } else {
        return textController.text;
      }
    }

    return null;
  }

  @override
  String formatValue(dynamic value) {
    if (value is Uint8List) {
      return utf8.decode(value);
    }
    else if (value is! String) {
      return value?.toString() ?? "";
    }

    return value;
  }

  @override
  double getEditorHeight(Map<String, dynamic>? json) {
    switch (model.contentType) {
      case (TEXT_HTML):
        return 250;
      case (TEXT_PLAIN_WRAPPEDMULTILINE):
      case (TEXT_PLAIN_MULTILINE):
        FlTextAreaModel widgetModel = FlTextAreaModel();
        applyEditorJson(widgetModel, json);
        return FlTextAreaWidget.calculateTextAreaHeight(widgetModel);
      case (TEXT_PLAIN_PASSWORD):
        return FlTextFieldWidget.TEXT_FIELD_HEIGHT + (model.showPasswordStrength ? FlPasswordWidget.PASSWORD_STRENGTH_HEIGHT : 0);
      case (TEXT_PLAIN_SINGLELINE):
      default:
        return FlTextFieldWidget.TEXT_FIELD_HEIGHT;
    }
  }

  @override
  double getEditorWidth(Map<String, dynamic>? json) {
    if (isHtml) {
      return 250;
    }

    FlTextFieldModel widgetModel = createWidgetModel();

    applyEditorJson(widgetModel, json);

    return (ParseUtil.getTextWidth(text: "w", style: widgetModel.createTextStyle()) * widgetModel.columns);
  }

  @override
  double getContentPadding(Map<String, dynamic>? json) {
    if (isHtml) {
      return 0;
    } else {
      return (createWidget(json) as FlTextFieldWidget).extraWidthPaddings();
    }
  }

  @override
  bool firesFocusCallback() {
    if (lastWidgetModel == null) {
      return false;
    }

    return lastWidgetModel!.isFocusable;
  }

  @override
  void handleFocusChanged(bool hasFocus) {
    if (lastWidgetModel == null || !isInitialized) {
      return;
    }

    var widgetModel = lastWidgetModel!;

    if (!widgetModel.isReadOnly) {
      if (!hasFocus) {
        _onEndEditingByUnfocus();
      }
    }

    super.handleFocusChanged(hasFocus);
  }

  /// Calls onEndEditing async, triggered by unfocus
  Future<void> _onEndEditingByUnfocus() async {
    lastSentValue = await getValue();
    onEndEditing(lastSentValue, FlTextFieldModel.FOCUS_LOST);
  }

  ///Sets value async because getValue is an async method and we can't access old value without
  ///async handling
  Future<void> _setValueIntern(dynamic value) async {
    if (isInitialized && await getValue() != value) {
      hasValue = true && value != null;

      if (disposed) {
        return;
      }

      if (value == null) {
        if (isHtml) {
          htmlController.clear();
        } else {
          textController.clear();
        }
      } else {
        if (value is Uint8List) {
          //try to show a text instead of bytes
          value = utf8.decode(value);
        }
        else if (value is! String) {
          value = value.toString();
        }

        if (isHtml) {
          htmlController.setText(value);
        } else {
          textController.value = TextEditingValue(
            text: value,
            selection: TextSelection.collapsed(
              offset: value.runes.length,
            ),
          );
        }
      }
    }
  }

  /// The [HtmlEditor] does not update its status of enable/disable on its own through the constructor.
  ///
  /// Instead, it must be handled by the controller but only after having been initialized.
  void _fixEditorEnableStatus() {
    if (isInitialized && isHtml && lastWidgetModel != null) {
      if (lastWidgetModel!.isReadOnly || !lastWidgetModel!.isEditable || !lastWidgetModel!.isEnabled) {
        htmlController.disable();
      } else {
        htmlController.enable();
      }
    }
  }
}
