import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saber/data/file_manager/trash_service.dart';
import 'package:saber/data/routes.dart';

class TrashButton extends StatelessWidget {
  const TrashButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TrashService.instance,
      builder: (context, _) {
        final count = TrashService.instance.count;
        return IconButton(
          tooltip: count > 0 ? 'Papelera ($count)' : 'Papelera',
          onPressed: () => context.push(RoutePaths.trash),
          icon: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            child: const Icon(Icons.delete_outline_rounded),
          ),
        );
      },
    );
  }
}
