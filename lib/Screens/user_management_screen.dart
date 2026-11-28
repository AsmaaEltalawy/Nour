import 'package:flutter/material.dart';
import 'package:nour/repositories/profile_repository.dart';
import 'package:nour/widgets/nour_confirmation_dialog.dart';
import 'user_management_user_card.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  static const Color _teal = Color(0xFF055F67);
  static const Color _sage = Color(0xFF67917D);
  static const Color _background = Color(0xFFFCFCF9);
  static const List<String> _roles = ['admin', 'staff'];

  final TextEditingController _searchController = TextEditingController();
  final ProfileRepository _profileRepository = ProfileRepository();
  List<Map<String, dynamic>> _users = const [];
  bool _isLoading = true;
  bool _isAdmin = false;
  String? _error;

  List<Map<String, dynamic>> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _users;

    return _users.where((user) {
      final name = (user['name'] as String? ?? '').toLowerCase();
      final email = (user['email'] as String? ?? '').toLowerCase();
      final role = (user['role'] as String? ?? '').toLowerCase();
      return name.contains(query) ||
          email.contains(query) ||
          role.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final currentProfile = await _profileRepository.getCurrentProfile();
      if (currentProfile == null) {
        if (!mounted) return;
        setState(() {
          _isAdmin = false;
          _isLoading = false;
        });
        return;
      }
      if (currentProfile['role'] != 'admin') {
        if (!mounted) return;
        setState(() {
          _isAdmin = false;
          _isLoading = false;
        });
        return;
      }

      final response = await _profileRepository.listProfiles();

      if (!mounted) return;
      setState(() {
        _isAdmin = true;
        _users = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load users. $error';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _teal,
        title: const Text(
          'User Management',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_isAdmin)
            IconButton(
              tooltip: 'Add staff',
              onPressed: _showAddStaffDialog,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _teal));
    }

    if (_error != null) {
      return _buildMessage(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load users',
        message: _error!,
        actionLabel: 'Try again',
        onAction: _loadUsers,
      );
    }

    if (!_isAdmin) {
      return _buildMessage(
        icon: Icons.admin_panel_settings_outlined,
        title: 'Admin access required',
        message: 'Only administrators can view the user directory.',
      );
    }

    final users = _filteredUsers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Manage your Nour account directory',
          style: TextStyle(color: Colors.black54, fontSize: 14),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(
            color: _teal,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          cursorColor: _teal,
          decoration: InputDecoration(
            hintText: 'Search by name, email, or role',
            prefixIcon: const Icon(Icons.search_rounded, color: _sage),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _sage.withValues(alpha: 0.25)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _sage.withValues(alpha: 0.25)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _teal),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              '${users.length} ${users.length == 1 ? 'user' : 'users'}',
              style: const TextStyle(
                color: _teal,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Refresh users',
              onPressed: _loadUsers,
              icon: const Icon(Icons.refresh_rounded, color: _teal),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: RefreshIndicator(
            color: _teal,
            onRefresh: _loadUsers,
            child: users.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 90),
                      Icon(
                        _users.isEmpty
                            ? Icons.people_outline_rounded
                            : Icons.search_off_rounded,
                        color: _sage,
                        size: 46,
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          _users.isEmpty
                              ? 'No users found.'
                              : 'No users match your search.',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _buildUserCard(users[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return UserManagementUserCard(
      user: user,
      onEdit: _showEditUserDialog,
      onDelete: _confirmDeleteUser,
    );
  }

  Future<void> _showAddStaffDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add staff'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    style: const TextStyle(color: _teal),
                    cursorColor: _teal,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name'
                        : null,
                  ),
                  TextFormField(
                    controller: emailController,
                    style: const TextStyle(color: _teal),
                    cursorColor: _teal,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: passwordController,
                    style: const TextStyle(color: _teal),
                    cursorColor: _teal,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Temporary password',
                    ),
                    validator: (value) => (value?.length ?? 0) < 8
                        ? 'Use at least 8 characters'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        await _profileRepository.createStaff(
                          name: nameController.text.trim(),
                          email: emailController.text.trim(),
                          password: passwordController.text,
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        _showSnackBar('Staff account created.');
                        await _loadUsers();
                      } catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => isSaving = false);
                        _showSnackBar('Could not create staff account: $error');
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: _teal),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
  }

  Future<void> _showEditUserDialog(Map<String, dynamic> user) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(
      text: (user['name'] as String? ?? '').trim(),
    );
    final emailController = TextEditingController(
      text: (user['email'] as String? ?? '').trim(),
    );
    final userId = user['id']?.toString();
    final storedRole = (user['role'] as String? ?? '').toLowerCase();
    final currentRole = _roles.contains(storedRole) ? storedRole : 'staff';
    var selectedRole = currentRole;
    var isSaving = false;

    if (userId == null || userId.isEmpty) {
      _showSnackBar('This profile does not have a valid user ID.');
      nameController.dispose();
      emailController.dispose();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit user'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  style: const TextStyle(color: _teal),
                  cursorColor: _teal,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                TextFormField(
                  controller: emailController,
                  style: const TextStyle(color: _teal),
                  cursorColor: _teal,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  style: const TextStyle(color: _teal),
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: _roles
                      .map(
                        (role) => DropdownMenuItem(
                          value: role,
                          child: Text(
                            role[0].toUpperCase() + role.substring(1),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (role) {
                          if (role != null) {
                            setDialogState(() => selectedRole = role);
                          }
                        },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      try {
                        final name = nameController.text.trim();
                        final email = emailController.text.trim();
                        await _profileRepository.updateUser(
                          userId: userId,
                          name: name,
                          email: email,
                          role: selectedRole,
                        );

                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        await _loadUsers();
                        _showSnackBar('User updated.');
                      } catch (error) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => isSaving = false);
                        _showSnackBar('Could not update user: $error');
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: _teal),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    emailController.dispose();
  }

  Future<void> _confirmDeleteUser(Map<String, dynamic> user) async {
    final userId = user['id']?.toString();
    if (userId == null || userId.isEmpty) {
      _showSnackBar('This profile does not have a valid user ID.');
      return;
    }

    if (userId == _profileRepository.currentUserId) {
      _showSnackBar('You cannot delete your own account here.');
      return;
    }

    final name = (user['name'] as String? ?? '').trim();
    final email = (user['email'] as String? ?? '').trim();
    final confirmed = await showNourConfirmationDialog(
      context,
      title: 'Delete user?',
      message:
          'This permanently deletes ${name.isEmpty ? email : name} '
          'from Authentication and their profile. This cannot be undone.',
    );

    if (confirmed != true || !mounted) return;

    try {
      await _profileRepository.deleteUser(userId);
      _showSnackBar('User deleted.');
      await _loadUsers();
    } catch (error) {
      _showSnackBar('Could not delete user: $error');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _sage, size: 48),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _teal,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(backgroundColor: _teal),
                child: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
