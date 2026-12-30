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

import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../flutter_ui.dart';
import '../../model/command/api/set_values_command.dart';
import '../../model/command/base_command.dart';
import '../../model/component/fl_component_model.dart';
import '../../model/data/data_book.dart';
import '../../model/data/subscriptions/data_record.dart';
import '../../model/data/subscriptions/data_subscription.dart';
import '../../service/api/shared/api_object_property.dart';
import '../../service/api/shared/fl_component_classname.dart';
import '../../service/command/i_command_service.dart';
import '../../service/data/i_data_service.dart';
import '../../service/ui/i_ui_service.dart';
import '../../util/crypto_util.dart';
import '../../util/image/image_loader.dart';
import '../../util/jvx_logger.dart';
import '../base_wrapper/base_comp_wrapper_state.dart';
import '../base_wrapper/base_comp_wrapper_widget.dart';
import '../base_wrapper/fl_stateless_data_widget.dart';
import 'cell_editor/fl_check_box_cell_editor.dart';
import 'cell_editor/fl_dummy_cell_editor.dart';
import 'cell_editor/fl_image_cell_editor.dart';
import 'cell_editor/i_cell_editor.dart';
import 'cell_editor/linked/fl_linked_cell_editor.dart';
import 'crypto/fl_crypto_lock_widget.dart';

/// The [FlEditorWrapper] wraps various cell editors and makes them usable as single wrapped widgets.
/// It serves as the layout wrapper of various non layout widgets.
class FlEditorWrapper<T extends FlEditorModel> extends BaseCompWrapperWidget<T> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  const FlEditorWrapper({super.key, required super.model});

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  FlEditorWrapperState createState() => FlEditorWrapperState();
}

class FlEditorWrapperState<T extends FlEditorModel> extends BaseCompWrapperState<T> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// The currently used cell editor.
  ICellEditor cellEditor = FlDummyCellEditor();

  /// The value before clear
  dynamic _valueBeforeClear;

  /// Last value (not saved)
  dynamic _currentValueNotSaved;

  /// Last value
  dynamic _currentValue;

  /// Last values
  List<dynamic>? _currentValues;

  /// The onChangeTimer that is used to send the value to the server if saving [savingImmediate] is true.
  Timer? _onChangeTimer;

  DalMetaData? _metaData;

  /// The crypto-lock mode
  bool _cryptoLock = false;

  /// The crypto-loading mode
  bool? _cryptoLoading;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  FlEditorWrapperState() : super();

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  void initState() {
    // Exception where we have to do stuff before we init the sate.
    // The layout information about the widget this editor has, eg custom min size is not yet in the editor model.
    recreateCellEditor(false);
    model.applyComponentInformation(cellEditor.createWidgetModel());

    super.initState();

    //also retrieves data
    _subscribe();
  }

  @override
  void beforeModelUpdate(Set<String> changedProperties) {
    if (changedProperties.contains(ApiObjectProperty.cellEditor)) {
      _unsubscribe();
    }

    super.beforeModelUpdate(changedProperties);
  }

  @override
  modelUpdated() {
    // If a change of cell editors has occurred.
    if (model.changedCellEditor) {
      _replaceCellEditor();
    }

    super.modelUpdated();
  }

  @override
  Widget build(BuildContext context) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      postFrameCallback(context);
    });

    bool useOutlineBadge = cellEditor is! FlImageCellEditor && cellEditor is! FlCheckBoxCellEditor;

    WidgetWrapper? wrapper;

    if (!useOutlineBadge) {
      wrapper = (widget, padding) => wrapWithBadge(
          context,
          widget ?? ImageLoader.DEFAULT_IMAGE,
          expand: cellEditor is FlImageCellEditor,
          padding: padding
      );
    }

    Widget? editorWidget;

    if (_cryptoLock && _currentValue != null) {
      editorWidget = FlCryptoLockWidget(model: model, loading: _cryptoLoading, cellEditor: cellEditor);
    }

    editorWidget ??= cellEditor.createWidget(model.json, wrapper: wrapper, context: context);

    if (_valueBeforeClear != null) {
      editorWidget = GestureDetector(
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity;

          if (velocity != null && velocity < -200) {
            dynamic value = _valueBeforeClear;
            _valueBeforeClear = null;

            _onChangeTimer?.cancel();

            _onValueChanged(value);
          }
        },
        child: editorWidget,
      );
    }

    return wrapWidget(
      context,
      editorWidget,
      useOutlineBadge
    );
  }

  @override
  void dispose() {
    _unsubscribe();

    cellEditor.dispose();

    super.dispose();
  }

  @override
  double calculateRenderBoxWidth(BuildContext context, double height) {
    return cellEditor.getEditorWidth(model.json) ?? super.calculateRenderBoxWidth(context, height);
  }

  @override
  double calculateRenderBoxHeight(BuildContext context, double width) {
    return cellEditor.getEditorHeight(model.json) ?? super.calculateRenderBoxHeight(context, width);
  }

  @override
  Size calculateSize(BuildContext context) {
    double? sizeWidth = cellEditor.getEditorWidth(model.json);
    if (sizeWidth != null) {
      sizeWidth += cellEditor.getContentPadding(model.json);
    }

    double? sizeHeight = cellEditor.getEditorHeight(model.json);

    if (sizeWidth == null || sizeHeight == null) {
      Size calculatedSize = super.calculateSize(context);

      sizeWidth ??= calculatedSize.width;
      sizeHeight ??= calculatedSize.height;
    }

    return Size(sizeWidth, sizeHeight);
  }

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Method definitions
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Updates value before clear field before CLEAR operation
  void _updateValueBeforeClear() {
    if (isLinkedEditor()) {
      _valueBeforeClear = _currentValues;
    }
    else {
      if (_currentValue == null || _currentValue == "") {
        _valueBeforeClear = _currentValueNotSaved;
      }
      else {
        _valueBeforeClear = _currentValueNotSaved ?? _currentValue;
      }
    }
  }

  ///Replaces the cell editor with another instance but keep the value(s)
  Future<void> _replaceCellEditor([bool reSubscribe = true]) async {
    bool oldFocus = false;

    if (cellEditor is IFocusableCellEditor) {
      oldFocus = (cellEditor as IFocusableCellEditor).focusNode.hasFocus;
    }

    dynamic oldValue = await cellEditor.getValue();

    List<dynamic>? oldValues;

    //don't use isLinkedEditor because model might be newer than cellEditor instance
    if (cellEditor is FlLinkedCellEditor) {
      oldValues = (cellEditor as FlLinkedCellEditor).getValues();
    }

    if (reSubscribe) {
      _unsubscribe();
    }

    recreateCellEditor(reSubscribe);

    model.applyComponentInformation(cellEditor.createWidgetModel());

    if (isLinkedEditor()) {
      cellEditor.setValue((oldValue, oldValues ?? _currentValues));
    }
    else {
      cellEditor.setValue(oldValue);
    }

    if (oldFocus) {
      if (cellEditor is IFocusableCellEditor) {
        (cellEditor as IFocusableCellEditor).focusNode.requestFocus();
      }
    }
  }

  /// Subscribes to the service and registers the set value call back.
  void _subscribe([bool immediatelyRetrieveData = true]) {
    if (model.dataProvider.isNotEmpty) {
      IUiService().registerDataSubscription(
        dataSubscription: DataSubscription(
          subbedObj: this,
          dataProvider: model.dataProvider,
          onSelectedRecord: setValue,
          onMetaData: receiveMetaData,
          dataColumns: isLinkedEditor() ? null : [model.columnName],
        ),
        immediatelyRetrieveData: immediatelyRetrieveData
      );
    }
  }

  bool isLinkedEditor() {
    return cellEditor is! FlDummyCellEditor &&
           ((cellEditor is FlLinkedCellEditor) ||
            (model.json[ApiObjectProperty.cellEditor][ApiObjectProperty.className] == FlCellEditorClassname.LINKED_CELL_EDITOR));
  }

  /// Unsubscribes the callback of the cell editor from value changes.
  void _unsubscribe() {
    IUiService().disposeDataSubscription(subscriber: this, dataProvider: model.dataProvider);
  }

  /// Sets the state after value change to rebuild the widget and reflect the value change.
  void _onChange(dynamic value, ValueChangeType changeType) {
    _onChangeTimer?.cancel();

    if (changeType == ValueChangeType.ClearButton) {
      _updateValueBeforeClear();
    }
    else if (changeType == ValueChangeType.UserInput) {
      _currentValueNotSaved = value;
    }

    if (model.savingImmediate) {
      _onChangeTimer = Timer(const Duration(milliseconds: 300), () => _onValueChanged(value));
    }
    else if (changeType == ValueChangeType.ClearButton) {
      _onChangeTimer = Timer(const Duration(milliseconds: 1000), () => _onValueChanged(value));
    }

    setState(() {});
  }

  void _onValueChanged(dynamic value) {
    IUiService().saveAllEditors(
      id: model.id,
      reason: "Value of ${model.id} set to $value",
    ).then((result) {
      if (!result.success) {
        return result;
      }

      ICommandService().sendCommand(_createSetValuesCommand(value)).then((result) {
        _currentValueNotSaved = null;

        return result;
      });
    });

    setState(() {});
  }

  Future<void> setValue(DataRecord? dataRecord) async {
    dynamic oldValue = _currentValue;

    DataBook? book = IDataService().getDataBook(model.dataProvider);

    if (dataRecord != null && dataRecord.values.isNotEmpty && dataRecord.columnDefinitions.isNotEmpty) {
      _currentValue = dataRecord.values[dataRecord.columnDefinitions.indexByName(model.columnName)];
    } else {
      _currentValue = null;
    }

    _currentValueNotSaved = null;
    _currentValues = dataRecord?.values;

    Future<void> funcSetValue() async {
      if (book != null) {
        _currentValue = await book.updateAndDecryptValue(dataRecord?.index, model.columnName, _currentValue);
      }

      if (book != null && _currentValues != null) {
        //-1 to ignore status info
        for (int i = 0; i < _currentValues!.length - 1; i++) {
          _currentValues![i] = await book.updateAndDecryptValue(dataRecord?.index, dataRecord?.columnDefinitions[i].name, _currentValues![i]);
        }
      }

      bool? oldCryptoLoading = _cryptoLoading;

      if (_currentValue is DecryptedValue &&
          ((_currentValue as DecryptedValue).type == CryptoValueType.DecryptFailure ||
              (_currentValue as DecryptedValue).type == CryptoValueType.Encrypted)) {
        _cryptoLock = true;
      }
      else {
        _cryptoLock = dataRecord != null && (book?.hasCryptoLock(dataRecord.index, model.columnName) ?? false);
      }

      _cryptoLoading = null;

      if (isLinkedEditor()) {
        cellEditor.setValue((_currentValue, _currentValues));
        setState(() {});
      } else {

        dynamic editorValue = await cellEditor.getValue();

        if (!_isSameValue(oldValue) || !_isSameValue(editorValue)) {
          cellEditor.setValue(_currentValue);

          setState(() {});
        }
        else if (oldCryptoLoading == true) {
          setState(() {});
        }
      }
    }

    if (_currentValue is DecryptedValue && (_currentValue as DecryptedValue).type == CryptoValueType.Lazy) {
      _cryptoLock = true;
      _cryptoLoading = true;

      setState(() {});

      unawaited(funcSetValue());
    }
    else {
      await funcSetValue();
    }
  }

  void receiveMetaData(DalMetaData metaData) {
    _metaData = metaData;

    cellEditor.setColumnDefinition(_metaData!.columnDefinitions.byName(model.columnName));

    setState(() {});
  }

  /// Sets the state of the widget and sends a set value command.
  Future<void> _onEndEditing(dynamic value, [String? action]) async {
    _onChangeTimer?.cancel();

    if (action == FlTextFieldModel.CLEAR_KEY) {
      _updateValueBeforeClear();
    }

    if (_isSameValue(value) || !model.isEnabled) {
      if (cellEditor is IFocusableCellEditor) {
        (cellEditor as IFocusableCellEditor).unfocus();
      }

      setState(() {});
      return;
    }

    await IUiService().saveAllEditors(
      id: model.id,
      reason: "Value of ${model.id} set to $value",
    ).then((result) {
      if (!result.success) {
        return result;
      }

      List<BaseCommand> commands = [];
      commands.add(_createSetValuesCommand(value));

      if ((model.tabNavigationMode != FlEditorModel.NAVIGATION_NONE && action == FlTextFieldModel.TAB_KEY)
          || (model.enterNavigationMode != FlEditorModel.NAVIGATION_NONE && action == FlTextFieldModel.ENTER_KEY)) {
        //currently no commands available on server-side
      }

      return ICommandService().sendCommands(commands).then((result) {
        _currentValueNotSaved = null;

        if (action != FlTextFieldModel.CLEAR_KEY) {
          if (cellEditor is IFocusableCellEditor) {
            //will hide keyboard
            (cellEditor as IFocusableCellEditor).unfocus();
          }
        }
      });
    });

    setState(() {});
  }

  SetValuesCommand _createSetValuesCommand(dynamic value) {
    if (value is HashMap<String, dynamic>) {
      if (FlutterUI.logUI.cl(Lvl.d)) {
        FlutterUI.logUI.d("Values of ${model.id} set to $value");
      }

      return SetValuesCommand(
        editorColumnName: model.columnName,
        dataProvider: model.dataProvider,
        columnNames: value.keys.toList(),
        values: value.values.toList(),
        reason: "Value of ${model.id} set to $value",
      );
    } else {
      if (FlutterUI.logUI.cl(Lvl.d)) {
        FlutterUI.logUI.d("Value of ${model.id} set to $value");
      }

      return SetValuesCommand(
        editorColumnName: model.columnName,
        dataProvider: model.dataProvider,
        columnNames: [model.columnName],
        values: [value],
        reason: "Value of ${model.id} set to $value",
      );
    }
  }

  void _recalculateSize([bool recalculate = true]) {
    if (recalculate) {
      sentLayoutData = false;
    }

    setState(() {});
  }

  /// Recreates the cell editor.
  void recreateCellEditor([bool subscribe = true]) {
    cellEditor.dispose();

    Map<String, dynamic>? ced = model.json[ApiObjectProperty.cellEditor];

    if (ced != null) {
      Map<String, dynamic> jsonCellEditor = Map.of(ced);

      cellEditor = ICellEditor.getCellEditor(
        name: model.name,
        cellEditorJson: jsonCellEditor,
        columnName: model.columnName,
        dataProvider: model.dataProvider,
        //try to use columnDefinition if available
        columnDefinition: IDataService()
            .getDataBook(model.dataProvider)
            ?.metaData
            ?.columnDefinitions
            .byName(model.columnName),
        onChange: _onChange,
        onEndEditing: _onEndEditing,
        onFocusChanged: _onFocusChange,
        recalculateCallback: _recalculateSize,
        isInTable: false,
      );

      if (cellEditor is IFocusableCellEditor) {
        (cellEditor as IFocusableCellEditor).focusNode.addListener(() {
          //enables cell editor to handle focus changes
          setState(() {});
        });
      }

    }
    else {
      cellEditor = FlDummyCellEditor();
    }

    cellEditor.model.styles.addAll(model.styles);

    if (subscribe) {
      _subscribe();
    }
  }

  @override
  Future<BaseCommand?> createSaveCommand(String reason) async {
    if (!model.isEnabled || _metaData == null || !_metaData!.updateEnabled) {
      return null;
    }

    dynamic value = await cellEditor.getValue();
    // cellEditor.formatValue(alue)
    if (_isSameValue(value)) {
      return null;
    }

    return SetValuesCommand(
      dataProvider: model.dataProvider,
      editorColumnName: model.columnName,
      columnNames: [model.columnName],
      values: [value],
      reason: "$reason; Value of ${model.id} set to $value",
    );
  }

  bool _isSameValue(dynamic value) {
    if (_cryptoLoading == true || _cryptoLock) {
      return true;
    }

    if (value is DecryptedValue) {
      if (value.type == CryptoValueType.Decrypted ||
          value.type == CryptoValueType.PlainText ||
          value.type == CryptoValueType.Encrypted) {
        value = value.value;
      }
      else if (value.type == CryptoValueType.DecryptFailure) {
        return true;
      }
    }

    dynamic curValue = _currentValue;

    if (curValue is DecryptedValue) {
      if (curValue.type == CryptoValueType.Decrypted ||
          curValue.type == CryptoValueType.PlainText ||
          curValue.type == CryptoValueType.Encrypted) {
        curValue = curValue.value;
      }
      else if (curValue.type == CryptoValueType.DecryptFailure) {
        return true;
      }
    }

    return cellEditor.formatValue(value) == cellEditor.formatValue(curValue);
  }

  void _onFocusChange(bool hasFocus) {
    if (mounted) {
      if (hasFocus) {
        focus();
      } else {
        unfocus();
      }
    }
  }

}
