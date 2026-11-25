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

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../flutter_ui.dart';
import '../../../model/component/fl_component_model.dart';
import '../../../model/layout/alignments.dart';
import '../../base_wrapper/fl_stateless_data_widget.dart';
import '../text_field/fl_text_field_widget.dart';
import 'text_area.dart';
import 'fl_text_area_dialog.dart';

class FlTextAreaWidget<T extends FlTextAreaModel> extends FlTextFieldWidget<T> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  final bool canShowDialog;

  final bool autoWrap;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  const FlTextAreaWidget({
    super.key,
    required super.model,
    required super.valueChanged,
    required super.endEditing,
    required super.focusNode,
    required super.textController,
    super.inputFormatters,
    super.isMandatory,
    this.autoWrap = true,
    this.canShowDialog = true,
    super.hidePrefixIcons,
    super.hideSuffixIcons,
    super.hideClearIcon,
    super.showCopy
  }) : super(
          keyboardType: TextInputType.multiline,
        );

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden widget defaults
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  int? get minLines => null;

  @override
  int? get maxLines => null;

  @override
  CrossAxisAlignment get iconCrossAxisAlignment {
    if (model.verticalAlignment == VerticalAlignment.TOP) {
      return CrossAxisAlignment.start;
    } else if (model.verticalAlignment == VerticalAlignment.BOTTOM) {
      return CrossAxisAlignment.end;
    }

    return CrossAxisAlignment.center;
  }

  @override
  bool get isExpanded => true;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  Widget build(BuildContext context) {
    bool showEdit = model.isEnabled && canShowDialog;

    ({TextField field, Widget? suffixIcon, int prefixCount, int suffixCount}) textField = createTextField(
      context,
      noDecoration: !autoWrap,
      withSuffixArea: showEdit && textController.text.length > 200
    );

    bool hasSuffixIcons = textField.suffixCount > 0;

    Widget w = textField.field;

    if (!autoWrap) {

      ({InputDecoration decoration, Widget? suffixIcon, int prefixCount, int suffixCount}) inputDecoration = createInputDecoration(
        context,
        filled: true,
        showSuffixIcons: false,
        fillWithCenter: true
      );

      hasSuffixIcons = inputDecoration.suffixCount > 0;

      if (showEdit) {
        inputDecoration = (
          decoration: inputDecoration.decoration,
          suffixIcon: inputDecoration.suffixIcon,
          prefixCount: inputDecoration.prefixCount,
          suffixCount: max(1, inputDecoration.suffixCount)
        );
      }

      w = TextArea(
        focusNode: focusNode,
        inputDecoration: inputDecoration,
        contentPadding: contentPadding,
        child: w
      );
    }



    if (showEdit) {
      //Stack instead of full GestureDetector, to avoid delay between tap and double tap
      return Stack(
        children: [
          w,
          Visibility(visible: textController.text.length > 200,
              child:
          Positioned(
            top: hasSuffixIcons ? 40 : FlTextFieldWidget.iconAreaSize - 16,
            right: 4,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: _openDialogEditor,
                child: Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(
                      Icons.manage_search,
                      size: 16,
                      color: !model.isReadOnly && model.isEnabled && model.isEditable ? getEmbeddableIconColor(context) : 
                      Theme.of(context).textTheme.labelMedium?.color?.withAlpha(140)
                    )
                ),
              )
            )
          ))
        ]
      );
    }
    else {
      return w;
    }
  }

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // User-defined methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  void _openDialogEditor() {
    bool hadFocus = focusNode.hasPrimaryFocus;
    showDialog(
      context: FlutterUI.getCurrentContext()!,
      builder: (context) {
        return FlTextAreaDialog(
          model: model,
          value: textController.value,
          inputFormatters: inputFormatters,
          isMandatory: isMandatory,
          autoWrap: autoWrap
        );
      },
    ).then((value) {
      if (value == null) {
        return;
      }

      if (value != textController.text) {
        if (hadFocus) {
          focusNode.requestFocus();
          textController.text = value;
          valueChanged(value, ValueChangeType.UserInput);
        } else {
          endEditing(value);
          focusNode.requestFocus();
        }
      }
    });
  }

  static double calculateTextAreaHeight(FlTextFieldModel model) {
    double height = FlTextFieldWidget.TEXT_FIELD_HEIGHT;

    if (model.rows > 1) {
      EdgeInsets paddings = FlTextFieldWidget.TEXT_FIELD_PADDING(model.createTextStyle());
      height -= paddings.vertical;
      height *= model.rows;
      height += paddings.vertical;
    }

    return height;
  }
}
