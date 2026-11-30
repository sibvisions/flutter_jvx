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

import '../../service/api/shared/api_object_property.dart';
import 'application_request.dart';

class ApiInsertRecordRequest extends ApplicationRequest {
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Class members
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  /// Data provider where row should be inserted
  final String dataProvider;

  /// List of columns, order of which corresponds to order of values list
  final List<String>? columnNames;

  /// List of values, order of which corresponds to order of columnsName list
  final List<dynamic>? values;

  /// After which row number the new record will be inserted
  final int? rowNumber;

  /// Insert before or after selected record
  final bool? before;

  /// Whether to save immediate
  final bool? save;

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Initialization
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  ApiInsertRecordRequest({
    required this.dataProvider,
    this.rowNumber,
    this.before,
    this.columnNames,
    this.values,
    this.save
  });

  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // Interface implementation
  //~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    ApiObjectProperty.dataProvider: dataProvider,
    if (rowNumber != null) ApiObjectProperty.rowNumber: rowNumber,
    if (before != null) ApiObjectProperty.before: before,
    if (columnNames != null) ApiObjectProperty.columnNames: columnNames,
    if (values != null )ApiObjectProperty.values: values,
    if (save != null) ApiObjectProperty.save: save
  };
}
