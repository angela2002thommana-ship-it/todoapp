import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  static const Color _background = Color(0xFF080604);
  static const Color _surface = Color(0xFF15100C);
  static const Color _surfaceLight = Color(0xFF21170F);
  static const Color _orange = Color(0xFFFF6B24);
  static const Color _gold = Color(0xFFFFC36A);
  static const Color _muted = Color(0xFFB5A99D);

  static const String _photoKey = 'profile_photo_base64';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _profilePhotoBytes;

  bool _isSaving = false;
  bool _isSendingVerification = false;
  bool _isSendingReset = false;
  bool _isChangingPassword = false;
  bool _isRefreshing = false;
  bool _isLoadingPhoto = true;
  bool _isUpdatingPhoto = false;

  User? get _user => _auth.currentUser;

  String get _displayName {
    final name = _user?.displayName?.trim() ?? '';
    return name.isNotEmpty ? name : 'Add your name';
  }

  String get _email => _user?.email ?? 'No email available';

  String get _initials {
    final name = _user?.displayName?.trim() ?? '';

    if (name.isEmpty) {
      return _email.isNotEmpty ? _email[0].toUpperCase() : '?';
    }

    final parts = name.split(RegExp(r'\s+'));

    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }

    return name.substring(0, 1).toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProfilePhoto();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUser(showMessage: false);
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade800 : const Color(0xFF286B43),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _loadProfilePhoto() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encodedPhoto = preferences.getString(_photoKey);

      if (encodedPhoto != null && encodedPhoto.isNotEmpty) {
        final bytes = base64Decode(encodedPhoto);

        if (mounted) {
          setState(() {
            _profilePhotoBytes = bytes;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to load your profile photo.', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingPhoto = false);
      }
    }
  }

  Future<void> _showPhotoOptions() async {
    if (_isUpdatingPhoto) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 25),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _muted.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Profile photo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _photoOption(
                  icon: Icons.photo_library_outlined,
                  title: 'Choose from gallery',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickProfilePhoto(ImageSource.gallery);
                  },
                ),
                _photoOption(
                  icon: Icons.camera_alt_outlined,
                  title: 'Take a photo',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickProfilePhoto(ImageSource.camera);
                  },
                ),
                if (_profilePhotoBytes != null)
                  _photoOption(
                    icon: Icons.delete_outline_rounded,
                    title: 'Remove profile photo',
                    color: Colors.redAccent,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _removeProfilePhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _photoOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = _gold,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 5),
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(
          color: color == _gold ? Colors.white : color,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  Future<void> _pickProfilePhoto(ImageSource source) async {
    if (_isUpdatingPhoto) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 700,
        maxHeight: 700,
      );

      if (image == null || !mounted) return;

      setState(() => _isUpdatingPhoto = true);

      final bytes = await image.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('The selected image is empty.');
      }

      final encodedPhoto = base64Encode(bytes);
      final preferences = await SharedPreferences.getInstance();

      final saved = await preferences.setString(_photoKey, encodedPhoto);

      if (!saved) {
        throw Exception('Unable to save the selected image.');
      }

      if (!mounted) return;

      setState(() {
        _profilePhotoBytes = bytes;
      });

      _showMessage('Profile photo updated successfully!');
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Unable to update your photo. Please try again.',
          error: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingPhoto = false);
      }
    }
  }

  Future<void> _removeProfilePhoto() async {
    if (_isUpdatingPhoto) return;

    setState(() => _isUpdatingPhoto = true);

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_photoKey);

      if (!mounted) return;

      setState(() {
        _profilePhotoBytes = null;
      });

      _showMessage('Profile photo removed.');
    } catch (_) {
      _showMessage('Unable to remove your profile photo.', error: true);
    } finally {
      if (mounted) {
        setState(() => _isUpdatingPhoto = false);
      }
    }
  }

  Future<void> _refreshUser({bool showMessage = true}) async {
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);

    try {
      final user = _auth.currentUser;

      if (user == null) return;

      await user.reload();
      await _auth.currentUser?.getIdToken(true);

      if (!mounted) return;

      final refreshedUser = _auth.currentUser;

      setState(() {});

      if (showMessage) {
        if (refreshedUser?.emailVerified == true) {
          _showMessage('Your email has been successfully verified!');
        } else {
          _showMessage(
            'Email is still not verified. Please check your email.',
            error: true,
          );
        }
      }
    } on FirebaseAuthException catch (error) {
      if (showMessage) {
        _showMessage(
          error.message ?? 'Unable to refresh your profile.',
          error: true,
        );
      }
    } catch (_) {
      if (showMessage) {
        _showMessage('Unable to refresh your profile.', error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _editName() async {
    final newName = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _EditNameDialog(initialName: _auth.currentUser?.displayName ?? ''),
    );

    if (newName == null || !mounted) return;

    await _saveName(newName);
  }

  Future<void> _saveName(String name) async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final user = _auth.currentUser;

      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Your account could not be found.',
        );
      }

      await user.updateDisplayName(name);
      await user.reload();

      if (!mounted) return;

      setState(() {});
      _showMessage('Profile name updated successfully!');
    } on FirebaseAuthException catch (error) {
      _showMessage(error.message ?? 'Unable to update your name.', error: true);
    } catch (_) {
      _showMessage('Something went wrong. Please try again.', error: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _sendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null || user.email == null) {
      _showMessage('Unable to find your email address.', error: true);
      return;
    }

    if (_isSendingVerification) return;

    setState(() => _isSendingVerification = true);

    try {
      await user.sendEmailVerification();

      _showMessage(
        'Verification email sent to ${user.email}. Check your inbox.',
      );
    } on FirebaseAuthException catch (error) {
      _showMessage(
        error.message ?? 'Unable to send verification email.',
        error: true,
      );
    } catch (_) {
      _showMessage('Something went wrong.', error: true);
    } finally {
      if (mounted) {
        setState(() => _isSendingVerification = false);
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _auth.currentUser?.email;

    if (email == null || email.isEmpty) {
      _showMessage('No registered email address found.', error: true);
      return;
    }

    if (_isSendingReset) return;

    setState(() => _isSendingReset = true);

    try {
      await _auth.sendPasswordResetEmail(email: email);

      _showMessage('Password reset link sent to $email.');
    } on FirebaseAuthException catch (error) {
      _showMessage(
        error.message ?? 'Unable to send password reset email.',
        error: true,
      );
    } catch (_) {
      _showMessage('Something went wrong.', error: true);
    } finally {
      if (mounted) {
        setState(() => _isSendingReset = false);
      }
    }
  }

  Future<void> _changePassword() async {
    final passwords = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePasswordDialog(),
    );

    if (passwords == null || !mounted) return;

    await _updatePassword(
      currentPassword: passwords['current']!,
      newPassword: passwords['new']!,
    );
  }

  Future<void> _updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;

    if (user == null || email == null) {
      _showMessage('Unable to load your account.', error: true);
      return;
    }

    if (_isChangingPassword) return;

    setState(() => _isChangingPassword = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      _showMessage('Your password has been changed successfully.');
    } on FirebaseAuthException catch (error) {
      String message;

      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Your current password is incorrect.';
          break;
        case 'weak-password':
          message = 'Please choose a stronger password.';
          break;
        case 'requires-recent-login':
          message = 'Please sign in again before changing your password.';
          break;
        case 'user-not-found':
          message = 'Your account could not be found.';
          break;
        default:
          message = error.message ?? 'Unable to change your password.';
      }

      _showMessage(message, error: true);
    } catch (_) {
      _showMessage('Something went wrong.', error: true);
    } finally {
      if (mounted) {
        setState(() => _isChangingPassword = false);
      }
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: _gold,
          fontSize: 11,
          letterSpacing: 2,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
    Color valueColor = Colors.white,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _gold, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: _orange.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _gold, size: 21),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ),
        trailing: loading
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(strokeWidth: 2, color: _gold),
              )
            : const Icon(
                Icons.arrow_forward_ios_rounded,
                color: _gold,
                size: 15,
              ),
        onTap: loading ? null : onTap,
      ),
    );
  }

  Widget _profileAvatar() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 108,
          height: 108,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [_orange, _gold],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _orange.withValues(alpha: 0.25),
                blurRadius: 25,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(4),
          child: ClipOval(
            child: _isLoadingPhoto
                ? const ColoredBox(
                    color: _surfaceLight,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: _gold,
                        strokeWidth: 2,
                      ),
                    ),
                  )
                : _profilePhotoBytes != null
                ? Image.memory(
                    _profilePhotoBytes!,
                    fit: BoxFit.cover,
                    width: 108,
                    height: 108,
                    errorBuilder: (_, _, _) => _defaultAvatar(),
                  )
                : _defaultAvatar(),
          ),
        ),
        Positioned(
          right: -2,
          bottom: 1,
          child: Material(
            color: _orange,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _isUpdatingPhoto ? null : _showPhotoOptions,
              child: SizedBox(
                width: 35,
                height: 35,
                child: _isUpdatingPhoto
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _defaultAvatar() {
    return Container(
      color: _surfaceLight,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: const TextStyle(
          color: _gold,
          fontSize: 34,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final isVerified = user?.emailVerified ?? false;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: _isRefreshing ? null : _refreshUser,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _gold,
                    ),
                  )
                : const Icon(Icons.refresh_rounded, color: _gold),
          ),
        ],
      ),
      body: user == null
          ? const Center(
              child: Text(
                'Unable to load your profile.',
                style: TextStyle(color: Colors.white),
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF32180C),
                            _surface,
                            Color(0xFF1C120B),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: _orange.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Column(
                        children: [
                          _profileAvatar(),
                          const SizedBox(height: 18),
                          Text(
                            _displayName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            _email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted, fontSize: 13),
                          ),
                          const SizedBox(height: 20),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _editName,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _gold,
                                    ),
                                  )
                                : const Icon(Icons.edit_outlined, size: 17),
                            label: Text(
                              _isSaving ? 'Saving...' : 'Edit Profile',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _gold,
                              side: BorderSide(
                                color: _gold.withValues(alpha: 0.55),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    _sectionTitle('Account information'),
                    _infoTile(
                      icon: Icons.person_outline,
                      title: 'Full name',
                      value: user.displayName?.isNotEmpty == true
                          ? user.displayName!
                          : 'Not added yet',
                    ),
                    _infoTile(
                      icon: Icons.email_outlined,
                      title: 'Email address',
                      value: _email,
                    ),
                    _infoTile(
                      icon: isVerified
                          ? Icons.verified_user_rounded
                          : Icons.warning_amber_rounded,
                      title: 'Email verification',
                      value: isVerified ? 'Verified' : 'Not verified',
                      valueColor: isVerified ? const Color(0xFF70D69A) : _gold,
                      trailing: Icon(
                        isVerified ? Icons.check_circle : Icons.info_outline,
                        color: isVerified ? const Color(0xFF70D69A) : _gold,
                      ),
                    ),
                    if (!isVerified) ...[
                      const SizedBox(height: 5),
                      _actionTile(
                        icon: Icons.mark_email_unread_outlined,
                        title: 'Verify email address',
                        subtitle: 'Send a verification link to your inbox',
                        loading: _isSendingVerification,
                        onTap: _sendVerificationEmail,
                      ),
                    ],
                    const SizedBox(height: 20),
                    _sectionTitle('Security settings'),
                    _actionTile(
                      icon: Icons.lock_reset_rounded,
                      title: 'Change password',
                      subtitle: 'Update your account password securely',
                      loading: _isChangingPassword,
                      onTap: _changePassword,
                    ),
                    _actionTile(
                      icon: Icons.mark_email_read_outlined,
                      title: 'Forgot password?',
                      subtitle: 'Receive a password reset link by email',
                      loading: _isSendingReset,
                      onTap: _sendPasswordReset,
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: _gold.withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.security_outlined, color: _gold, size: 22),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your account is protected',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Your profile and authentication details are managed securely through Firebase Authentication.',
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initialName;

  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  static const Color _background = Color(0xFF080604);
  static const Color _surfaceLight = Color(0xFF21170F);
  static const Color _orange = Color(0xFFFF6B24);
  static const Color _gold = Color(0xFFFFC36A);
  static const Color _muted = Color(0xFFB5A99D);

  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();

    if (name.length < 2) {
      setState(() => _error = 'Please enter at least 2 characters.');
      return;
    }

    if (name.length > 40) {
      setState(() => _error = 'Name cannot exceed 40 characters.');
      return;
    }

    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: _orange.withValues(alpha: 0.3)),
      ),
      title: const Text(
        'Edit your name',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        style: const TextStyle(color: Colors.white),
        onChanged: (_) {
          if (_error != null) {
            setState(() => _error = null);
          }
        },
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: 'Enter your full name',
          hintStyle: const TextStyle(color: _muted),
          counterStyle: const TextStyle(color: _muted),
          errorText: _error,
          prefixIcon: const Icon(Icons.person_outline, color: _gold),
          filled: true,
          fillColor: _background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _orange),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: _muted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  static const Color _background = Color(0xFF080604);
  static const Color _surfaceLight = Color(0xFF21170F);
  static const Color _orange = Color(0xFFFF6B24);
  static const Color _gold = Color(0xFFFFC36A);
  static const Color _muted = Color(0xFFB5A99D);

  final TextEditingController _currentController = TextEditingController();
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  String? _currentError;
  String? _newError;
  String? _confirmError;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool _validate() {
    final current = _currentController.text;
    final newPassword = _newController.text;
    final confirm = _confirmController.text;

    setState(() {
      _currentError = current.isEmpty ? 'Enter your current password.' : null;
      _newError = newPassword.length < 6 ? 'Use at least 6 characters.' : null;

      if (newPassword.isNotEmpty && newPassword == current) {
        _newError = 'Choose a different password.';
      }

      _confirmError = confirm != newPassword ? 'Passwords do not match.' : null;
    });

    return _currentError == null && _newError == null && _confirmError == null;
  }

  void _submit() {
    if (!_validate()) return;

    Navigator.of(context)
        .pop({'current': _currentController.text, 'new': _newController.text});
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    required String? error,
    TextInputAction? textInputAction,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      textInputAction: textInputAction,
      style: const TextStyle(color: Colors.white),
      onChanged: (_) {
        if (error != null) {
          setState(() {
            _currentError = null;
            _newError = null;
            _confirmError = null;
          });
        }
      },
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        errorText: error,
        prefixIcon: const Icon(Icons.lock_outline, color: _gold),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            obscure ? Icons.visibility_off : Icons.visibility,
            color: _muted,
          ),
        ),
        filled: true,
        fillColor: _background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _orange),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: _orange.withValues(alpha: 0.3)),
      ),
      title: const Text(
        'Change password',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _passwordField(
              controller: _currentController,
              label: 'Current password',
              obscure: _obscureCurrent,
              error: _currentError,
              textInputAction: TextInputAction.next,
              onToggle: () {
                setState(() => _obscureCurrent = !_obscureCurrent);
              },
            ),
            const SizedBox(height: 14),
            _passwordField(
              controller: _newController,
              label: 'New password',
              obscure: _obscureNew,
              error: _newError,
              textInputAction: TextInputAction.next,
              onToggle: () {
                setState(() => _obscureNew = !_obscureNew);
              },
            ),
            const SizedBox(height: 14),
            _passwordField(
              controller: _confirmController,
              label: 'Confirm new password',
              obscure: _obscureConfirm,
              error: _confirmError,
              textInputAction: TextInputAction.done,
              onToggle: () {
                setState(() => _obscureConfirm = !_obscureConfirm);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: _muted)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: _submit,
          child: const Text('Update password'),
        ),
      ],
    );
  }
}
