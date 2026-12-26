import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/relative_time.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';

class ConnectionCard extends StatelessWidget {
  final DbConnection connection;
  final ConnectionViewModel tester;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onTest;
  final VoidCallback onDelete;

  const ConnectionCard({
    super.key,
    required this.connection,
    required this.tester,
    required this.expanded,
    required this.onToggle,
    required this.onEdit,
    required this.onTest,
    required this.onDelete,
  });

  Color get _environmentColor => switch (connection.environment) {
    Environment.production => AppColors.red,
    Environment.staging => AppColors.amber,
    Environment.development => AppColors.green,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
          child: ListenableBuilder(
            listenable: tester,
            builder: (context, _) => Column(
              children: [
                _buildHeader(),
                Padding(
                  padding: const EdgeInsets.only(left: 30, right: 8),
                  child: _buildDetails(),
                ),
                if (expanded) _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => Row(
    children: [
      Semantics(
        label: connection.environment.label,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: _environmentColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.dotRing, width: 4.5),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          connection.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
      ),
      IconButton(
        tooltip: 'Opciones',
        onPressed: onToggle,
        icon: const Icon(Icons.more_vert, size: 20, color: AppColors.muted),
      ),
    ],
  );

  Widget _buildDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '${connection.user}@${connection.host}:${connection.port}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontFamilyFallback: ['Menlo'],
          fontSize: 13,
          color: AppColors.muted,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          _buildSslBadge(),
          const SizedBox(width: 10),
          if (connection.lastConnectedAt != null)
            Text(
              relativeTime(connection.lastConnectedAt!),
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
        ],
      ),
      if (tester.isSuccess)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('¡Conexión Exitosa!', style: TextStyle(color: AppColors.green)),
        ),
      if (tester.errorMessage != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(tester.errorMessage!, style: const TextStyle(color: AppColors.red)),
        ),
    ],
  );

  Widget _buildSslBadge() {
    final color = connection.secure ? AppColors.green : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: connection.secure ? Colors.white : AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (connection.secure) ...[
            Icon(Icons.lock_outline, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            connection.secure ? 'SSL/TLS' : 'Sin SSL',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() => Padding(
    padding: const EdgeInsets.only(left: 4, right: 8, top: 12),
    child: Column(
      children: [
        const Divider(height: 1, color: AppColors.border),
        Row(
          children: [
            Expanded(
              child: Text(
                connection.environment.label,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
            IconButton(
              tooltip: 'Editar',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.muted),
            ),
            IconButton(
              tooltip: 'Probar conexión',
              onPressed: tester.isLoading ? null : onTest,
              icon: tester.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline, size: 20, color: AppColors.muted),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.muted),
            ),
          ],
        ),
      ],
    ),
  );
}
