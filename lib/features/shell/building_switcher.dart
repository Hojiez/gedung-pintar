import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/result.dart';
import '../../core/router/app_routes.dart';
import '../../core/session/session_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/building_repository.dart';
import '../../models/building.dart';

/// Sidebar menu for a building admin: shows the active building and lets them
/// switch to another one they manage, or open the Gedung page.
class BuildingSwitcher extends StatefulWidget {
  const BuildingSwitcher({super.key});

  @override
  State<BuildingSwitcher> createState() => _BuildingSwitcherState();
}

class _BuildingSwitcherState extends State<BuildingSwitcher> {
  static const _manage = '_manage';

  List<Building> _buildings = const [];
  Object? _loadedFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = context.watch<SessionController>();
    // Reload when the active building changes or a building was edited/added.
    final key = (session.currentUser?.buildingId, session.buildingsVersion);
    if (key == _loadedFor) return;
    _loadedFor = key;
    _load(session);
  }

  Future<void> _load(SessionController session) async {
    final user = session.currentUser;
    if (user == null) return;
    final result = await context.read<BuildingRepository>().listMyBuildings(
      user,
    );
    if (!mounted) return;
    if (result case Ok<List<Building>>(:final value)) {
      setState(() => _buildings = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final onHero = context.palette.onHero;
    final activeId = session.currentUser?.buildingId;
    final active = _buildings.where((b) => b.id == activeId).firstOrNull;
    return PopupMenuButton<String>(
      tooltip: 'Ganti gedung',
      position: PopupMenuPosition.under,
      onSelected: (value) async {
        if (value == _manage) {
          context.go(AppRoutes.adminBuildings);
          return;
        }
        final messenger = ScaffoldMessenger.of(context);
        final result = await session.switchBuilding(value);
        if (result case Err<void>(:final failure)) {
          messenger.showSnackBar(SnackBar(content: Text(failure.message)));
        }
      },
      itemBuilder: (context) => [
        for (final b in _buildings)
          CheckedPopupMenuItem(
            value: b.id,
            checked: b.id == activeId,
            child: Text(b.name),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: _manage,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.settings_outlined),
            title: Text('Kelola gedung'),
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: onHero.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.domain, size: 18, color: onHero),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                active?.name ?? '…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: onHero, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.unfold_more, size: 18, color: onHero),
          ],
        ),
      ),
    );
  }
}
