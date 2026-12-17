/*
 * Copyright 2025 SIB Visions GmbH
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

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rfw/rfw.dart';

import '../../flutter_ui.dart';
import '../../model/component/fl_component_model.dart';
import '../../model/data/column_definition.dart';
import '../../model/data/subscriptions/data_record.dart';
import '../../model/layout/alignments.dart';
import '../../model/response/record_format.dart';
import '../../service/api/shared/fl_component_classname.dart';
import '../../util/column_list.dart';
import '../../util/image/image_loader.dart';
import '../base_wrapper/fl_stateless_widget.dart';
import '../editor/cell_editor/fl_check_box_cell_editor.dart';
import '../editor/cell_editor/fl_text_cell_editor.dart';
import '../editor/cell_editor/i_cell_editor.dart';
import '../table/fl_table_cell.dart';
import '../util/data_context.dart';
import 'fl_list_widget.dart';
import 'localwidgets/list_cell.dart';
import 'localwidgets/list_image.dart';

typedef DismissedCallback = void Function(int index);

typedef ListEntryBuilder = Widget? Function(BuildContext context, FlListEntry widget);

class FlListEntry extends FlStatelessWidget<FlTableModel> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// The callback if a value has ended being changed in the list.
  final ListValueChangedCallback? onEndEditing;

  // Runtime for rfw
  final Runtime? runtime;

  /// The colum definitions to build
  final ColumnList columnDefinitions;

  /// The value of the cell
  final List<dynamic> values;

  /// The index of the row this column is in
  final int index;

  /// If this row is selected
  final bool isSelected;

  /// If vertical centered
  final MainAxisAlignment mainAxisAlignment;

  /// The record formats
  final RecordFormat? recordFormat;

  /// the column separators
  final List<String>? columnSeparator;

  /// column count per row, from [columnDefinitions]
  final Map<int, int>? columnsPerRow;

  /// the cell editors
  final Map<String, ICellEditor> cellEditors;

  /// the entry builder
  final ListEntryBuilder? _entryBuilder;

  /// the background color
  final Color? background;

  // the image size
  final double? imageSize;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  const FlListEntry({
    super.key,
    required super.model,
    this.runtime,
    required this.columnDefinitions,
    required this.cellEditors,
    required this.values,
    required this.index,
    required this.isSelected,
    this.recordFormat,
    this.columnsPerRow,
    this.columnSeparator,
    this.background,
    this.imageSize,
    this.onEndEditing,
    mainAxisAlignment,
    ListEntryBuilder? entryBuilder
  })
    : mainAxisAlignment = mainAxisAlignment ?? MainAxisAlignment.center,
      // ignore: prefer_initializing_formals
      _entryBuilder = entryBuilder;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  Widget build(BuildContext context) {
    if (_entryBuilder != null) {
      Widget? w = _entryBuilder(context, this);

      if (w != null) {
        return w;
      }
    } else {
      if (runtime != null) {
        return _fromTemplate(context);
      }
    }

    return _defaultEntry(context);
  }

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // User-defined methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Creates a list entry from given ui template
  Widget _fromTemplate(BuildContext context) {
    //We use DataContext for access to the current entry (this)
    return DataContext(
        data: this,
        child: RemoteWidget(
          runtime: runtime!,
          data: DynamicContent(),
          widget: const FullyQualifiedWidgetName(FlListWidget.mainName, 'listEntry'),
        ));
  }

  /// Creates a default entry if no template is available
  Widget _defaultEntry(BuildContext context) {
    String? imageColumn;
    List<String> valueColumns = [];
    List<String> checkBoxColumns = [];
    List<String> leadingCheckBoxColumns = [];

    //search image column and collect all "text" columns
    for (int i = 0; i < model.columnNames.length; i++) {
      int columnIndex = columnDefinitions.indexByName(model.columnNames[i]);

      if (columnIndex >= 0) {
        ColumnDefinition colDef = columnDefinitions[columnIndex];

        if (!model.columnNames[i].startsWith('\$')) {
          if (FlCellEditorClassname.IMAGE_VIEWER == colDef.cellEditorClassName) {
            //fifo
            imageColumn ??= model.columnNames[i];
          } else if (FlCellEditorClassname.CHOICE_CELL_EDITOR != colDef.cellEditorClassName && FlCellEditorClassname.CHECK_BOX_CELL_EDITOR != colDef.cellEditorClassName) {
            valueColumns.add(model.columnNames[i]);
          } else if (FlCellEditorClassname.CHECK_BOX_CELL_EDITOR == colDef.cellEditorClassName || FlCellEditorClassname.CHOICE_CELL_EDITOR == colDef.cellEditorClassName) {
            checkBoxColumns.add(model.columnNames[i]);
          }
        }
        else if (FlCellEditorClassname.CHECK_BOX_CELL_EDITOR == colDef.cellEditorClassName || FlCellEditorClassname.CHOICE_CELL_EDITOR == colDef.cellEditorClassName) {
          leadingCheckBoxColumns.add(model.columnNames[i]);
        }
      }
    }

    int maxColumns = valueColumns.length;
    int colPos = 0;
    int cols;

    List<Widget> liRows = [];

    Widget? row;

    Widget? valueAsText;

    CellFormat? cellFormat;

    String colName;
    int colIndex;
    int sepIndex = 0;

    //we show per default max. 3 Rows, but it's possible to show more than 1 column per row
    //also if more rows are defined per columns, it's possible to have more than 3 rows
    for (int i = 0; i < math.max(3, columnsPerRow?.length ?? 0) && colPos < maxColumns; i++) {
      row = null;

      if (columnsPerRow?[i] != null) {
        //if we have columns per row, "join" text in one row
        cols = columnsPerRow![i]!;

        if (cols == 0) {
          //0 per definition is special (means: empty row)
          row = const Row(children: [Text("")]);
        } else {
          List<Widget> liColumns = [];

          for (int j = 0; j < cols && colPos < maxColumns; j++) {
            colName = valueColumns[colPos++];
            colIndex = columnDefinitions.indexByName(colName);
            cellFormat = recordFormat?.getCellFormat(index, colIndex);

            valueAsText = _createTextWidget(cellEditors[colName], values[colIndex], cellFormat);
            valueAsText = _applyCellProfileImageOrIndent(valueAsText, cellFormat, null, null);

            String? separator;

            if (j > 0) {
              if (columnSeparator != null && sepIndex < columnSeparator!.length) {
                separator = columnSeparator![sepIndex++];
              } else {
                separator = " ";
              }
            }

            if (valueAsText != null) {
              if (liColumns.isNotEmpty) {
                liColumns.add(Text(separator ?? " "));
              }

              liColumns.add(valueAsText);
            }
          }

          if (liColumns.isNotEmpty) {
            if (liColumns.length == 1) {
              //no wrapping needed to avoid overflow
              row = Row(children: [Flexible(child: liColumns[0])]);
            } else {
              //wrap to avoid overflow
              row = Wrap(children: liColumns);
            }
          }
        }
      } else {
        colName = valueColumns[colPos++];
        colIndex = columnDefinitions.indexByName(colName);
        cellFormat = recordFormat?.getCellFormat(index, colIndex);

        valueAsText = _createTextWidget(cellEditors[colName], values[colIndex], cellFormat);
        valueAsText = _applyCellProfileImageOrIndent(valueAsText, cellFormat, null, null);

        if (valueAsText != null) {
          //avoid overflow
          row = Row(children: [Flexible(child: valueAsText)]);
        }
      }

      //if we don't have an image column -> show empty rows, otherwise list entries will have different height
      if (row == null && imageColumn == null) {
        row = const Row(children: [Text("")]);
      }

      if (row != null) {
        liRows.add(row);

        //add gap to text rows
        if (liRows.length > 1) {
          //Color((math.Random().nextDouble() * 0xFFFFFF).toInt()).withOpacity(1.0)
          liRows[liRows.length - 1] = Padding(padding: const EdgeInsets.only(top: 5), child: liRows[liRows.length - 1]);
        }
      }
    }

    List<Widget> liCheckBoxes = [];

    String? separator;

    for (int i = 0; i < checkBoxColumns.length; i++) {
      if (i > 0) {
        if (columnSeparator != null && sepIndex < columnSeparator!.length) {
          separator = columnSeparator![sepIndex++];
        } else {
          separator = " ";
        }
      }

      if (liCheckBoxes.isNotEmpty) {
        liCheckBoxes.add(Text(separator ?? " "));
      }

      liCheckBoxes.addAll(_getCheckBoxWidget(context, checkBoxColumns[i]));
    }

    if (liCheckBoxes.isNotEmpty) {
      liRows.add(Padding(padding: const EdgeInsets.only(top: 15), child: Row(mainAxisAlignment: MainAxisAlignment.start, children: liCheckBoxes)));
    }

    //No rows, show an info text
    if (liRows.isEmpty) {
      RecordStatus status = RecordStatus.parseRecordStatus(values, columnDefinitions);

      Widget text;
      Color? color;

      if (status == RecordStatus.INSERTED) {
        //a new record shouldn't look like an error
        text = Text(FlutterUI.translate("New record"));
      }
      else {
        text = Text(FlutterUI.translate("No columns"));
        color = Colors.red.shade300;
      }

      return Container(
        height: 40,
        color: color,
        child: Row(
          children: [
            Padding(
              padding: EdgeInsets.only(left: 8),
              child: text
            )
          ]
        )
      );
    }

    Widget? widget;

    if (imageColumn != null) {
      CellFormat? format = recordFormat?.getCellFormat(index, columnDefinitions.indexByName(imageColumn));

      widget = Stack(
        children: [
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            child: Container(
              color: format?.background ?? background ?? Colors.grey.shade200,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: ListImage.predefined(
                    imageDefinition: values[columnDefinitions.indexByName(imageColumn)],
                    iconColor: format?.foreground,
                    size: imageSize,
                  ),
                ),
              ),
            ),
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: 0,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: ListImage.predefined(
                    imageDefinition: values[columnDefinitions.indexByName(imageColumn)],
                    iconColor: format?.foreground,
                    size: imageSize,
                  ),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 5, top: 5, bottom: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: mainAxisAlignment,
                    children: liRows,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    } else {
      widget = Padding(
        padding: const EdgeInsets.only(left: 5, top: 5, bottom: 5),
        child: Column(
          mainAxisAlignment: mainAxisAlignment,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: liRows,
        ),
      );
    }

    if (leadingCheckBoxColumns.isNotEmpty) {
      List<Widget> boxes = [];

      for (int i = 0; i < leadingCheckBoxColumns.length; i++) {
        boxes.add(_createCheckBoxCellEditor(context, leadingCheckBoxColumns[i]));
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          ...boxes,
          Flexible(child: widget)
        ]
      );
    }

    return widget;
  }

  /// Creates a normal text widget for the cell.
  Text? _createTextWidget(ICellEditor? cellEditor, dynamic value, CellFormat? format) {
    //similar code available in [FlTableCell]
    if (cellEditor != null) {
      String cellText = cellEditor.formatValue(value);
      TextStyle style = model.createTextStyle();

      style = style.copyWith(
        backgroundColor: format?.background,
        color: format?.foreground,
        fontWeight: format?.font?.isBold == true ? FontWeight.bold : null,
        fontStyle: format?.font?.isItalic == true ? FontStyle.italic : null,
        fontFamily: format?.font?.fontName,
        fontSize: format?.font?.fontSize.toDouble(),
      );

      TextAlign textAlign;
      if (cellEditor.model.horizontalAlignment == HorizontalAlignment.RIGHT) {
        textAlign = TextAlign.right;
      } else {
        textAlign = TextAlign.left;
      }

      if (cellEditor.model.className == FlCellEditorClassname.TEXT_CELL_EDITOR && cellEditor.model.contentType == FlTextCellEditor.TEXT_PLAIN_PASSWORD) {
        cellText = "•" * cellText.length;
      }

      if (cellText.isNotEmpty) {
        return Text(
          cellText,
          style: style,
          overflow: TextOverflow.ellipsis,
          maxLines: model.wordWrapEnabled ? null : 1,
          textAlign: textAlign,
        );
      } else {
        return null;
      }
    } else {
      return null;
    }
  }

  /// Applies cell format image or indent to given text widget
  Widget? _applyCellProfileImageOrIndent(Widget? text, CellFormat? cellFormat, String? prefix, String? postfix) {
    //similar code available in [FlTableCell]
    List<Widget> widgets;

    double indent = cellFormat?.leftIndent?.toDouble() ?? 0;

    if (cellFormat?.imageString == null || cellFormat?.imageString?.isEmpty == true) {
      if (indent > 0) {
        widgets = [Padding(padding: EdgeInsets.only(left: indent))];
      } else {
        widgets = [];
      }
    } else {
      Widget? cellImage = ImageLoader.loadImage(
        cellFormat!.imageString!,
        color: cellFormat.foreground,
      );

      if (text != null) {
        widgets = [Padding(padding: EdgeInsets.only(right: FlTableCell.formatImageGap, left: indent), child: cellImage)];
      } else {
        widgets = [cellImage];
      }
    }

    //No indent or image -> use text as it is
    if (widgets.isEmpty && postfix == null && prefix == null) {
      return text;
    }

    if (text != null && prefix != null) {
      widgets.insert(0, Text(prefix));
    }

    //for the height!
    widgets.add(text ?? const Text(""));

    if (text != null && postfix != null) {
      widgets.add(Text(postfix));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: widgets,
    );
  }

  Widget _createCheckBoxCellEditor(BuildContext context, String columnName) {
    ICellEditor ced = cellEditors[columnName]!;

    ICellEditor cedEdit = ICellEditor.getCellEditor(
      cellEditorJson: ced.cellEditorJson,
      name: model.name,
      dataProvider: ced.dataProvider,
      columnName: ced.columnName,
      isInTable: ced.isInTable,
      onEndEditing: onEndEditing != null && model.isEnabled && (model.editable || columnDefinitions.byName(columnName)!.forcedStateless)
        ? (value, [action]) => onEndEditing!.call(value, index, ced.columnName)
        :
        null
    );

    cedEdit.setValue(values[columnDefinitions.indexByName(columnName)]);

    return cedEdit.createWidget(model.json, context: context);
  }

  /// Gets a checkbox widget (choice or checkbox - with different styles). The widget may contain
  /// a label
  List<Widget> _getCheckBoxWidget(BuildContext context, String columnName, {String? prefix, String? postfix}) {
    ICellEditor ced = cellEditors[columnName]!;

    ced.setValue(values[columnDefinitions.indexByName(columnName)]);

    List<Widget> widgets = [];

    Widget w = ced.createWidget(model.json, context: context);

    //no changes possible
    w = AbsorbPointer(absorbing: true, child: w);

    if (prefix != null) {
      widgets.add(Text(prefix));
    }

    widgets.add(w);

    //check if label is necessary
    ColumnDefinition? colDef = columnDefinitions.byName(columnName);

    if (colDef?.label.isNotEmpty == true) {
      if (ced is FlCheckBoxCellEditor) {
        if (ced.model.styles.none((style) => style == FlCheckBoxModel.STYLE_SWITCH || style == FlCheckBoxModel.STYLE_UI_SWITCH || style == FlCheckBoxModel.STYLE_UI_BUTTON || style == FlCheckBoxModel.STYLE_UI_TOGGLEBUTTON || style == FlCheckBoxModel.STYLE_UI_HYPERLINK)) {
          widgets.add(Text(" ${colDef!.label}"));
        }
      }
    }

    if (postfix != null) {
      widgets.add(Text(postfix));
    }

    return widgets;
  }

  dynamic getValue(String? columnName) {
    if (columnName != null) {
      return values[columnDefinitions.indexByName(columnName)];
    }

    return null;
  }

  bool hasValue(List<String>? columnNames) {
    bool hasValues;

    if (columnNames != null && columnNames.isNotEmpty) {
      hasValues = true;

      for (int i = 0; i < columnNames.length; i++) {
        int columnIndex = columnDefinitions.indexByName(columnNames[i]);

        hasValues &= values[columnIndex] != null && values[columnIndex].toString().isNotEmpty;
      }

      return hasValues;
    } else {
      return false;
    }
  }

  Widget? formatListCell(BuildContext context, ListCell cell) {
    if (cell.columnName != null) {
      int columnIndex = columnDefinitions.indexByName(cell.columnName!);

      Widget? w;

      if (columnIndex > 0) {
        ColumnDefinition colDef = columnDefinitions.byName(cell.columnName!)!;

        if (FlCellEditorClassname.CHECK_BOX_CELL_EDITOR == colDef.cellEditorClassName || FlCellEditorClassname.CHOICE_CELL_EDITOR == colDef.cellEditorClassName) {
//          w = IntrinsicWidth(child: Row(mainAxisAlignment: MainAxisAlignment.start, children: _getCheckBoxWidget(context, cell.columnName!, cell.prefix, cell.postfix)));

          w = Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            children: _getCheckBoxWidget(context, cell.columnName!, prefix: cell.prefix, postfix: cell.postfix),
          );
        }
      }

      if (w == null) {
        w = _createTextWidget(cellEditors[cell.columnName], values[columnIndex], recordFormat?.getCellFormat(index, columnIndex));

        if (cell.useFormat) {
          w = _applyCellProfileImageOrIndent(w, recordFormat?.getCellFormat(index, columnIndex), cell.prefix, cell.postfix);
        } else if (w != null) {
          if (cell.postfix != null || cell.prefix != null) {
            List<Widget> widgets = [];

            if (cell.prefix != null) {
              widgets.add(Text(cell.prefix!));
            }

            widgets.add(w);

            if (cell.postfix != null) {
              widgets.add(Text(cell.postfix!));
            }

            return IntrinsicWidth(
                child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: widgets,
            ));
          }
        }
      }

      return w;
    }

    return const Text("");
  }

  CellFormat? getCellFormat(String? columnName) {
    if (columnName != null) {
      return recordFormat?.getCellFormat(index, columnDefinitions.indexByName(columnName));
    }

    return null;
  }

  Color? backgroundColor(String? columnName, Color? defaultColor) {
    if (columnName != null) {
      return recordFormat?.getCellFormat(index, columnDefinitions.indexByName(columnName))?.background ?? defaultColor;
    }

    return null;
  }

  Color? foregroundColor(String? columnName, Color? defaultColor) {
    if (columnName != null) {
      return recordFormat?.getCellFormat(index, columnDefinitions.indexByName(columnName))?.foreground ?? defaultColor;
    }

    return null;
  }
}
