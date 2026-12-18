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

import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/wallpaper_service.dart';
import 'package:flauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Lists the installed live wallpaper apps (Android WallpaperService
/// components). Picking one hands it to the system to set.
class LiveWallpaperPage extends StatefulWidget {
  static const String routeName = "live_wallpaper_panel";

  const LiveWallpaperPage({super.key});

  @override
  State<LiveWallpaperPage> createState() => _LiveWallpaperPageState();
}

class _LiveWallpaperPageState extends State<LiveWallpaperPage> {
  late final Future<({List<LiveWallpaper> wallpapers, String? current})> _load;

  @override
  void initState() {
    super.initState();
    final wallpaperService = context.read<WallpaperService>();
    _load = () async {
      final results = await Future.wait([
        wallpaperService.getLiveWallpapers(),
        wallpaperService.getCurrentLiveWallpaper(),
      ]);
      return (wallpapers: results[0] as List<LiveWallpaper>, current: results[1] as String?);
    }();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final enabled = context.select<SettingsService, bool>((s) => s.liveWallpaperEnabled);

    return Column(
      children: [
        Text(localizations.liveWallpaper, style: Theme.of(context).textTheme.titleLarge),
        const Divider(),
        Expanded(
          child: FutureBuilder<({List<LiveWallpaper> wallpapers, String? current})>(
            future: _load,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final wallpapers = snapshot.data?.wallpapers ?? const [];
              final current = enabled ? snapshot.data?.current : null;

              return ListView(
                children: [
                  if (enabled)
                    FocusableSettingsTile(
                      key: const Key("live_wallpaper_off"),
                      autofocus: true,
                      leading: const Icon(Icons.wallpaper),
                      title: Text(localizations.turnOffLiveWallpaper),
                      onPressed: () => context.read<WallpaperService>().disableLiveWallpaper(),
                    ),
                  if (wallpapers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(localizations.noLiveWallpapers, textAlign: TextAlign.center),
                    ),
                  for (final (index, wallpaper) in wallpapers.indexed)
                    FocusableSettingsTile(
                      key: Key("live_wallpaper_${wallpaper.component}"),
                      autofocus: !enabled && index == 0,
                      leading: _icon(wallpaper),
                      title: Text(wallpaper.label, overflow: TextOverflow.ellipsis),
                      trailing: wallpaper.component == current ? const Icon(Icons.check) : null,
                      onPressed: () => _pick(context, wallpaper, localizations),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _icon(LiveWallpaper wallpaper) => wallpaper.icon.isEmpty
      ? const Icon(Icons.wallpaper)
      : Image.memory(wallpaper.icon, width: 32, height: 32, gaplessPlayback: true);

  Future<void> _pick(BuildContext context, LiveWallpaper wallpaper, AppLocalizations localizations) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await context.read<WallpaperService>().setLiveWallpaper(wallpaper)) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(child: Text(localizations.liveWallpaperUnsupported)),
          ],
        ),
      ),
    );
  }
}
