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

import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'extensions/string_extensions.dart';

class DeviceInfo {
  static DeviceInfo? _instance;

  static const _storageKey = 'device_info_id_v1';

  static const _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      migrateOnAlgorithmChange: true,
      migrateWithBackup: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final String? appVersion;
  final String technology;
  final String? osName;
  final String? osVersion;
  final String? deviceType;
  final String? deviceTypeModel;
  final String? deviceId;
  final bool isTablet;
  final bool isPhone;
  final bool isTV;

  const DeviceInfo({
    this.appVersion,
    this.technology = 'FlutterMobile',
    this.osName,
    this.osVersion,
    this.deviceType,
    this.deviceTypeModel,
    this.deviceId,
    this.isTablet = false,
    this.isPhone = false,
    this.isTV = false,
  });

  static Future<String> _getOrCreateId({
    required bool useSecureStorage,
  }) async {
    if (useSecureStorage) {
      final existing = await _secureStorage.read(key: _storageKey);
      if (existing != null && existing.isNotEmpty) {
        return existing;
      }

      final created = StringExtension.uuid();

      await _secureStorage.write(key: _storageKey, value: created);

      return created;
    }

    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_storageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final created = StringExtension.uuid();

    await prefs.setString(_storageKey, created);

    return created;
  }

  static Future<DeviceInfo> fromPlatform({bool forceRefresh = false}) async {
    if (!forceRefresh && _instance != null) {
      return _instance!;
    }

    final results = await Future.wait([
      PackageInfo.fromPlatform(),
      _buildPlatformInfo(),
    ]);

    final packageInfo = results[0] as PackageInfo;
    final partial = results[1] as DeviceInfo;

    _instance = DeviceInfo(
      appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
      technology: partial.technology,
      osName: partial.osName,
      osVersion: partial.osVersion,
      deviceType: partial.deviceType,
      deviceTypeModel: partial.deviceTypeModel,
      deviceId: partial.deviceId,
      isTablet: partial.isTablet,
      isPhone: partial.isPhone,
      isTV: partial.isTV,
    );

    return _instance!;
  }

  static Future<DeviceInfo> _buildPlatformInfo() async {
    final plugin = DeviceInfoPlugin();

    if (kIsWeb) {
      final web = await plugin.webBrowserInfo;
      return DeviceInfo(
        technology: 'FlutterWeb',
        osName: web.platform,
        deviceType: web.browserName.name,
        deviceTypeModel: web.userAgent,
        deviceId: await _getOrCreateId(useSecureStorage: false),
      );
    }

    if (Platform.isAndroid) {
      final android = await plugin.androidInfo;
      final features = android.systemFeatures;
      final hasTelephony = features.contains('android.hardware.telephony');
      final isTV = features.contains('android.software.leanback') ||
          features.contains('android.hardware.type.television');

      return DeviceInfo(
        technology: 'FlutterMobile',
        osName: 'Android ${android.version.release}',
        osVersion: android.version.sdkInt.toString(),
        deviceType: android.manufacturer,
        deviceTypeModel: android.model,
        deviceId: await _getOrCreateId(useSecureStorage: true),
        isTablet: !hasTelephony && !isTV,
        isPhone: hasTelephony,
        isTV: isTV,
      );
    }

    if (Platform.isIOS) {
      final ios = await plugin.iosInfo;
      final modelLower = ios.model.toLowerCase();
      final isTV = modelLower.contains('apple tv') || modelLower.contains('tv');
      final isTablet = modelLower.contains('ipad');
      final isPhone = modelLower.contains('iphone');

      return DeviceInfo(
        technology: 'FlutterMobile',
        osName: ios.systemName,
        osVersion: ios.systemVersion,
        deviceType: ios.model,
        deviceTypeModel: ios.name,
        deviceId: await _getOrCreateId(useSecureStorage: true),
        isTablet: isTablet,
        isPhone: isPhone,
        isTV: isTV,
      );
    }

    return const DeviceInfo();
  }
}
