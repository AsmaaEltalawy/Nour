import 'package:flutter/material.dart';

class UserManagementUserCard extends StatelessWidget {
  const UserManagementUserCard({
    super.key,
    required this.user,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> user;
  final ValueChanged<Map<String, dynamic>> onEdit;
  final ValueChanged<Map<String, dynamic>> onDelete;

  static const _teal = Color(0xFF055F67);
  static const _sage = Color(0xFF67917D);

  @override
  Widget build(BuildContext context) {
    final name = (user['name'] as String? ?? '').trim();
    final email = (user['email'] as String? ?? '').trim();
    final role = (user['role'] as String? ?? 'user').trim();
    final displayName = name.isEmpty ? 'Unnamed user' : name;
    final initial = displayName.characters.first.toUpperCase();
    final isAdmin = role.toLowerCase() == 'admin';

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _sage.withValues(alpha: 0.18)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _sage.withValues(alpha: 0.18),
          child: Text(
            initial,
            style: const TextStyle(color: _teal, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          displayName,
          style: const TextStyle(color: _teal, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          email.isEmpty ? 'No email available' : email,
          style: const TextStyle(color: Colors.black54),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isAdmin
                    ? _teal.withValues(alpha: 0.10)
                    : _sage.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                role.isEmpty
                    ? 'User'
                    : role[0].toUpperCase() + role.substring(1),
                style: TextStyle(
                  color: isAdmin ? _teal : _sage,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Manage user',
              onSelected: (action) {
                if (action == 'edit') {
                  onEdit(user);
                } else if (action == 'delete') {
                  onDelete(user);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit name and role'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: Colors.red),
                    title: Text('Delete user'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
