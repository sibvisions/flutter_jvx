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


import 'package:material_ui/material_ui.dart';

import '../../model/component/fl_component_model.dart';
import '../../model/layout/alignments.dart';
import '../../service/api/shared/fl_component_classname.dart';
import '../../util/haptic_util.dart';
import '../../util/icon_util.dart';
import '../../util/image/image_loader.dart';
import '../../util/jvx_colors.dart';
import '../base_wrapper/fl_stateless_widget.dart';
import '../label/fl_label_widget.dart';
import '../../util/widgets/elevated_progress_button.dart';

/// The widget representing a button.
class FlButtonWidget<T extends FlButtonModel> extends FlStatelessWidget<T> {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Constants
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  static const String OFFLINE_BUTTON = "OfflineButton";
  static const String OFFLINE_ITEM = "OfflineMenuItem";
  static const String SCANNER_BUTTON = "ScannerButton";
  static const String SCANNER_ITEM = "ScannerMenuItem";
  static const String QR_SCANNER_BUTTON = "QRScannerButton";
  static const String QR_SCANNER_ITEM = "QRScannerMenuItem";
  static const String CALL_BUTTON = "CallButton";
  static const String CALL_ITEM = "CallMenuItem";
  static const String GEO_LOCATION_BUTTON = "GeoLocationButton";
  static const String GEO_LOCATION_ITEM = "GeoLocationMenuItem";
  static const String DEVICE_ACTION_BUTTON = "DeviceActionButton";
  static const String DEVICE_ACTION_ITEM = "DeviceActionMenuItem";
  static const String EXPORT_ON_DEVICE_BUTTON = "ExportOnDeviceButton";
  static const String EXPORT_ON_DEVICE_ITEM = "ExportOnDeviceMenuItem";

  // ignore: non_constant_identifier_names
  static VoidCallback EMPTY_CALLBACK = () {};

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// The function to call on the press of the button.
  final VoidCallback? onPress;

  /// The function if the button gained focus.
  final VoidCallback? onFocusGained;

  /// The function if the button lost focus.
  final VoidCallback? onFocusLost;

  /// The function if the mouse was pressed down.
  final Function(DragDownDetails)? onPressDown;

  /// The function if the mouse click is released.
  final Function(DragEndDetails)? onPressUp;

  /// The focus node of the button.
  final FocusNode focusNode;

  /// The tap target size
  final MaterialTapTargetSize? tapTargetSize;

  /// Whether to use minimal size for widget and remove paddings and reduce tap target size
  final bool? shrinkSize;

  /// Whether button is in loading state
  final bool loading;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overrideable widget defaults
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  bool get isButtonFocusable => model.isFocusable;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Initializes a [FlButtonWidget]
  const FlButtonWidget({
    super.key,
    required super.model,
    required this.focusNode,
    this.shrinkSize,
    this.tapTargetSize,
    this.loading = false,
    this.onPress,
    this.onFocusGained,
    this.onFocusLost,
    this.onPressDown,
    this.onPressUp,
  });

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Overridden methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  Widget build(BuildContext context) {
    Function()? pressEvent = getOnPressed(context);

    if (pressEvent != null && pressEvent != EMPTY_CALLBACK) {
      Function() pressEventOld = pressEvent;

      pressEvent = () {
        if (model.isHapticLight) {
          HapticUtil.light();
        } else if (model.isHapticMedium) {
          HapticUtil.medium();
        } else if (model.isHapticHeavy) {
          HapticUtil.heavy();
        } else if (model.isHapticClick) {
          HapticUtil.selection();
        } else if (model.isHaptic) {
          HapticUtil.vibrate();
        }

        pressEventOld.call();
      };
    }

    focusNode.canRequestFocus = isButtonFocusable;

    if (model.classNameEventSourceRef == FlButtonWidget.EXPORT_ON_DEVICE_BUTTON ||
        model.classNameEventSourceRef == FlButtonWidget.DEVICE_ACTION_BUTTON ||
        loading) {
      return ElevatedProgressButton(
        focusNode: focusNode,
        onFocusChange: _onFocusChange,
        onPressed: pressEvent,
        style: createButtonStyle(context),
        loading: loading,
        child: createDirectButtonChild(context),
      );
    }
    else {
      if (model.isTextButton) {
        return TextButton(
          focusNode: focusNode,
          onFocusChange: _onFocusChange,
          onPressed: pressEvent,
          style: createButtonStyle(context),
          child: createDirectButtonChild(context),
        );
      }

      return ElevatedButton(
        focusNode: focusNode,
        onFocusChange: _onFocusChange,
        onPressed: pressEvent,
        style: createButtonStyle(context),
        child: createDirectButtonChild(context),
      );
    }
  }

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // User-defined methods
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  static Widget? createChildWidget(BuildContext context, FlButtonModel model, [Widget? image]) {
    if (model.labelModel.text.isNotEmpty && image != null) {
      if (model.labelModel.verticalAlignment != VerticalAlignment.CENTER &&
          model.labelModel.horizontalAlignment == HorizontalAlignment.CENTER) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          textBaseline: TextBaseline.alphabetic,
          textDirection: // If the text is aligned to the left, the text comes before the icon
          model.labelModel.verticalAlignment == VerticalAlignment.TOP ? TextDirection.rtl : TextDirection.ltr,
          children: [
            image,
            SizedBox(height: model.imageTextGap.toDouble()),
            Flexible(child: _createChildTextWidget(context, model)),
          ],
        );
      } else {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: _getCrossAxisAlignment(model.labelModel.verticalAlignment),
          textBaseline: TextBaseline.alphabetic,
          textDirection: // If the text is aligned to the left, the text comes before the icon
          model.labelModel.horizontalAlignment == HorizontalAlignment.LEFT ? TextDirection.rtl : TextDirection.ltr,
          children: [
            image,
            SizedBox(width: model.imageTextGap.toDouble()),
            Flexible(child: _createChildTextWidget(context, model)),
          ],
        );
      }
    } else if (model.labelModel.text.isNotEmpty) {
      return _createChildTextWidget(context, model);
    } else if (image != null) {
      return image;
    } else {
      return null;
    }
  }

  static Widget _createChildTextWidget(BuildContext context, FlButtonModel model) {
    TextStyle textStyle = model.labelModel.createTextStyle();

    if (!model.isEnabled) {
      textStyle = textStyle.copyWith(color: JVxColors.COMPONENT_DISABLED);
    } else if (model.labelModel.foreground == null && model.isHyperLink) {
      textStyle = textStyle.copyWith(color: Colors.blue);
    } else if (!model.borderPainted || model.borderOnMouseEntered) {
      textStyle = textStyle.copyWith(
        color: JVxColors.isLightTheme(context) ? JVxColors.LIGHTER_BLACK : JVxColors.DARKER_WHITE,
      );
    }

    return FlLabelWidget.createTextWidget(
      model.labelModel,
      textStyle: textStyle,
    );
  }

  Widget? getButtonImage(BuildContext context, T model) {
    return getImage(context, model);
  }

  static Widget? getImage(BuildContext context, FlButtonModel model) {
    String? imageDefinition = model.className != FlCellEditorClassname.CHECK_BOX_CELL_EDITOR
        ? model.image
        : ((model as FlCheckBoxModel).imageName != null && model.imageName!.isNotEmpty)
        ? model.imageName
        : null;

    if (imageDefinition != null) {
      Color? color;

      if (IconUtil.isFontIcon(imageDefinition)) {
        if (model.isEnabled) {
          if (!model.borderPainted || model.borderOnMouseEntered) {
            color = JVxColors.LIGHTER_BLACK;
          } else {
            color = model
                .createTextStyle()
                .color;
          }
        }
        else {
          color = Theme.of(context).disabledColor;
        }
      }

      return ImageLoader.loadImage(
        imageDefinition, color: color,
      );
    }

    return null;
  }

  /// Returns the icon and/or the text of the button.
  Widget? createButtonChild(BuildContext context) {
    return createChildWidget(context, model, getButtonImage(context, model));
  }

  Widget createDirectButtonChild(BuildContext context) {
    return Align(
      alignment: FLUTTER_ALIGNMENT[model.horizontalAlignment.index][model.verticalAlignment.index],
      child: createButtonChild(context),
    );
  }

  /// Converts [VerticalAlignment] into a usable [CrossAxisAlignment] for [Row]
  static CrossAxisAlignment _getCrossAxisAlignment(VerticalAlignment alignment) {
    if (alignment == VerticalAlignment.TOP) {
      return CrossAxisAlignment.start;
    } else if (alignment == VerticalAlignment.BOTTOM) {
      return CrossAxisAlignment.end;
    }

    return CrossAxisAlignment.center;
  }

  /// Gets the text widget of the button with the label model.
/*
  Widget createTextWidget(BuildContext context) {
    return createChildTextWidget(context, model);
  }
*/
  /// Gets the button style.
  ButtonStyle createButtonStyle(BuildContext context) {
    Color? backgroundColor;

    if (!model.borderPainted || model.borderOnMouseEntered) {
      backgroundColor = Colors.transparent;
    } else if (!model.isEnabled) {
      backgroundColor = JVxColors.COMPONENT_DISABLED_LIGHTER;
    } else if (model.isHyperLink) {
      backgroundColor = Colors.transparent;
    } else {
      backgroundColor = model.background;
    }

    bool hasElevation = model.borderPainted && !model.borderOnMouseEntered && model.isEnabled;
    hasElevation &= backgroundColor != Colors.transparent;
    hasElevation &= !model.isTextButton;

    return ButtonStyle(
      textStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        if (model.isHyperLink && states.contains(WidgetState.pressed)) {
          return TextStyle(decoration: TextDecoration.underline);
        }
        return TextStyle(decoration: TextDecoration.none);
      }),
      minimumSize: WidgetStateProperty.all(Size.zero),
      elevation: WidgetStateProperty.all(hasElevation ? 2 : 0),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return null;
        }

        return model.foreground ?? (model.isTextLabelButton ? Theme.of(context).textTheme.labelMedium?.color : null);
      }),
      backgroundColor: backgroundColor != null ? WidgetStateProperty.all(backgroundColor) : null,
      //always EdgeInsets.zero paddings just looks wrong with border painted
      padding: WidgetStateProperty.all(shrinkSize == true ?
        (model.borderPainted ? const EdgeInsets.all(2) : EdgeInsets.zero)
        :
        model.paddings
      ),
      tapTargetSize: shrinkSize == true || model.isSmallStyle ? MaterialTapTargetSize.shrinkWrap : tapTargetSize,
      splashFactory: !model.borderPainted && !model.isHyperLink ? NoSplash.splashFactory : null,
      overlayColor: !model.borderPainted && !model.isHyperLink
          ? WidgetStateProperty.all(Colors.transparent)
          : model.borderOnMouseEntered
              ? WidgetStateProperty.all(JVxColors.COMPONENT_DISABLED_LIGHTER)
              : null,
    );
  }

  Function()? getOnPressed(BuildContext context) {
    if (model.isEnabled) {
      return onPress;
    }
    return null;
  }

  void _onFocusChange(bool focus) {
    if (focus) {
      onFocusGained?.call();
    } else {
      onFocusLost?.call();
    }
  }
}
