import 'package:flutter/material.dart';
import 'package:myclientdb/model/db_connection.dart';
import 'package:myclientdb/view/app_colors.dart';
import 'package:myclientdb/view/relative_time.dart';
import 'package:myclientdb/viewmodel/connection_viewmodel.dart';

class ConnectionCard extends StatelessWidget {
  final DbConnection connection;
  final ConnectionViewModel tester;
  final bool expanded;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onTest;
  final VoidCallback onDelete;

  const ConnectionCard({
    super.key,
    required this.connection,
    required this.tester,
    required this.expanded,
    required this.onOpen,
    required this.onToggle,
    required this.onEdit,
    required this.onTest,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
          child: ListenableBuilder(
            listenable: tester,
            builder: (context, _) => Column(
              children: [
                _buildHeader(colors),
                Padding(
                  padding: const EdgeInsets.only(left: 30, right: 8),
                  child: _buildDetails(colors),
                ),
                if (expanded) _buildActions(colors),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors colors) => Row(
    children: [
      Semantics(
        label: connection.environment.label,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: connection.environment.colorIn(colors),
            shape: BoxShape.circle,
            border: Border.all(color: colors.dotRing, width: 4.5),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          connection.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: colors.text,
          ),
        ),
      ),
      IconButton(
        tooltip: 'Opciones',
        onPressed: onToggle,
        icon: Icon(Icons.more_vert, size: 20, color: colors.muted),
      ),
    ],
  );

  Widget _buildDetails(AppColors colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '${connection.user}@${connection.host}:${connection.port}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'monospace',
          fontFamilyFallback: ['Menlo'],
          fontSize: 13,
          color: colors.muted,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          _buildSslBadge(colors),
          const SizedBox(width: 10),
          if (connection.lastConnectedAt != null)
            Text(
              relativeTime(connection.lastConnectedAt!),
              style: TextStyle(fontSize: 13, color: colors.muted),
            ),
        ],
      ),
      if (tester.isSuccess)
        Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('¡Conexión Exitosa!', style: TextStyle(color: colors.green)),
        ),
      if (tester.errorMessage != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(tester.errorMessage!, style: TextStyle(color: colors.red)),
        ),
    ],
  );

  Widget _buildSslBadge(AppColors colors) {
    final color = connection.secure ? colors.green : colors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: connection.secure ? colors.surface : colors.background,
        border: Border.all(color: colors.border),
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

  Widget _buildActions(AppColors colors) => Padding(
    padding: const EdgeInsets.only(left: 4, right: 8, top: 12),
    child: Column(
      children: [
        Divider(height: 1, color: colors.border),
        Row(
          children: [
            Expanded(
              child: Text(
                connection.environment.label,
                style: TextStyle(fontSize: 13, color: colors.muted),
              ),
            ),
            IconButton(
              tooltip: 'Editar',
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, size: 20, color: colors.muted),
            ),
            IconButton(
              tooltip: 'Probar conexión',
              onPressed: tester.isLoading ? null : onTest,
              icon: tester.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.check_circle_outline, size: 20, color: colors.muted),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline, size: 20, color: colors.muted),
            ),
          ],
        ),
      ],
    ),
  );
}
