/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:typed_data';

import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flauncher/widgets/settings/live_wallpaper_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../../mocks.mocks.dart';

const _lanterns = "org.androidworks.livewallpaperwater/.LiveWallpaper";
const _leaves = "com.doctorkettlers.pro.autumn/com.doctorkettlers.autumn.Wallpaper";

final _wallpapers = [
  LiveWallpaper(component: _leaves, packageName: "com.doctorkettlers.pro.autumn", label: "Autumn Leaves XL", icon: Uint8List(0)),
  LiveWallpaper(component: _lanterns, packageName: "org.androidworks.livewallpaperwater", label: "Lantern Festival 3D", icon: Uint8List(0)),
];

void main() {
  setUpAll(() async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.window.physicalSizeTestValue = Size(1280, 720);
    binding.window.devicePixelRatioTestValue = 1.0;
    binding.platformDispatcher.textScaleFactorTestValue = 0.8;
  });

  testWidgets("lists installed live wallpapers", (tester) async {
    final settingsService = MockSettingsService();
    final wallpaperService = MockWallpaperService();

    await _pump(tester, settingsService, wallpaperService);

    expect(find.text("Autumn Leaves XL"), findsOneWidget);
    expect(find.text("Lantern Festival 3D"), findsOneWidget);
    expect(find.text("Turn off live wallpaper"), findsNothing);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets("says so when none is installed", (tester) async {
    final settingsService = MockSettingsService();
    final wallpaperService = MockWallpaperService();

    await _pump(tester, settingsService, wallpaperService, wallpapers: []);

    expect(find.text("No live wallpaper apps are installed."), findsOneWidget);
  });

  testWidgets("picking one hands it to the wallpaper service", (tester) async {
    final settingsService = MockSettingsService();
    final wallpaperService = MockWallpaperService();
    when(wallpaperService.setLiveWallpaper(any)).thenAnswer((_) async => true);

    await _pump(tester, settingsService, wallpaperService);
    await tester.tap(find.text("Lantern Festival 3D"));
    await tester.pumpAndSettle();

    final picked = verify(wallpaperService.setLiveWallpaper(captureAny)).captured.single as LiveWallpaper;
    expect(picked.component, _lanterns);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets("shows a snack bar when the device can't set it", (tester) async {
    final settingsService = MockSettingsService();
    final wallpaperService = MockWallpaperService();
    when(wallpaperService.setLiveWallpaper(any)).thenAnswer((_) async => false);

    await _pump(tester, settingsService, wallpaperService);
    await tester.tap(find.text("Autumn Leaves XL"));
    await tester.pumpAndSettle();

    expect(find.text("This device can't set live wallpapers."), findsOneWidget);
  });

  testWidgets("when on, marks the current one and offers to turn it off", (tester) async {
    final settingsService = MockSettingsService();
    final wallpaperService = MockWallpaperService();
    when(wallpaperService.disableLiveWallpaper()).thenAnswer((_) async {});

    await _pump(tester, settingsService, wallpaperService, enabled: true, current: _leaves);

    expect(
      find.descendant(of: find.byKey(const Key("live_wallpaper_$_leaves")), matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    await tester.tap(find.text("Turn off live wallpaper"));
    await tester.pumpAndSettle();
    verify(wallpaperService.disableLiveWallpaper());
  });
}

Future<void> _pump(
  WidgetTester tester,
  SettingsService settingsService,
  WallpaperService wallpaperService, {
  List<LiveWallpaper>? wallpapers,
  bool enabled = false,
  String? current,
}) async {
  when(settingsService.liveWallpaperEnabled).thenReturn(enabled);
  when(wallpaperService.getLiveWallpapers()).thenAnswer((_) async => wallpapers ?? _wallpapers);
  when(wallpaperService.getCurrentLiveWallpaper()).thenAnswer((_) async => current);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsService>.value(value: settingsService),
        ChangeNotifierProvider<WallpaperService>.value(value: wallpaperService),
      ],
      builder: (_, __) => MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: LiveWallpaperPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
