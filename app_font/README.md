# 寻迹 Flutter App

当前版本是 GPS + BLE 信标地图首页的首个可运行骨架，地图底图使用 Google Maps。

品牌图标源文件位于 `assets/branding/logo.svg`；`tools/generate_logo.ps1` 会生成 Flutter/Android/iOS 使用的 PNG 图标。

## 本机启动

1. 在 Google Cloud 项目启用 Maps SDK for Android 和 Maps SDK for iOS，并创建受应用限制的 API Key。
2. Android：在 `android/local.properties` 中加入 `MAPS_API_KEY=你的密钥`。该文件已加入 Git 忽略规则。
3. iOS：复制 `ios/Flutter/Secrets.xcconfig.example` 为 `ios/Flutter/Secrets.xcconfig`，设置 `MAPS_API_KEY=你的密钥`。密钥文件已加入 Git 忽略规则。
4. 运行 `flutter pub get`，连接手机后运行 `flutter run`。

Google Maps 的 key 需要按 Android 包名/SHA 证书指纹和 iOS Bundle ID 限制；不要提交真实密钥。

## 配置 BLE 信标

编辑 `assets/beacons.json`，每个条目示例：

```json
[
  {
    "id": "设备平台 ID（advertisedName 未填写时使用）",
    "name": "大厅东侧信标",
    "advertisedName": "Beacon-East-01",
    "latitude": 31.23041,
    "longitude": 121.47371,
    "txPower": -59
  }
]
```

优先为每枚信标设置唯一且稳定的 `advertisedName`；未配置时会按 BLE 平台设备 ID 匹配。坐标须是该信标实测/登记的地图坐标，`txPower` 是信标约 1 米处的参考 RSSI。至少三枚信标同时被发现后才显示室内估算；样例估算用于首版联调，现场部署后仍需采样校准。

## 当前实现

- Google Maps 首页、当前位置标记、精度圈、坐标/精度/更新时间卡片和回到当前位置按钮。
- GPS 权限与定位流，蓝牙状态与已登记信标扫描。
- 三枚及以上在线信标时做 RSSI 加权坐标估算，并展示来源、在线数和估算可信度。
- Android 与 iOS 前台定位/蓝牙权限说明已加入平台配置。

## 技术依赖

- `google_maps_flutter`：地图展示。
- `geolocator`：系统定位。
- `flutter_reactive_ble`：BLE 扫描（BSD-3-Clause）。

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
