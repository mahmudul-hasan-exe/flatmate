import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/app_strings.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';
import '../services/firebase_repository.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isCreateMode = false;
  bool _obscurePass = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String _authErrorMessage(Object error, AppStrings s) {
    if (error is FlatAuthException) {
      switch (error.code) {
        case 'invalid-phone':
          return s.errInvalidPhone;
        case 'phone-already-in-use':
          return s.errPhoneAlreadyRegistered;
        case 'user-not-found':
          return s.errUserNotFound;
        case 'wrong-password':
          return s.errWrongPassword;
      }
    }
    return s.errAuthGeneric;
  }

  Future<void> _submit(FlatMateController ctrl, AppStrings s) async {
    if (!_formKey.currentState!.validate()) return;
    try {
      if (_isCreateMode) {
        await ctrl.register(
          name: _nameCtrl.text,
          phone: _phoneCtrl.text,
          password: _passCtrl.text,
        );
      } else {
        await ctrl.signIn(
          phone: _phoneCtrl.text,
          password: _passCtrl.text,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_authErrorMessage(e, s))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final ctrl = context.watch<FlatMateController>();
    final s = settings.strings;
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.scaffold,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.primaryText,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  IconlyBold.home,
                  size: 22,
                  color: palette.onPrimaryInk,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                s.appName,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 6),
              Text(
                s.appTagline,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.secondaryText,
                    ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  MinimalPill(
                    label: s.signIn,
                    selected: !_isCreateMode,
                    onTap: () => setState(() => _isCreateMode = false),
                  ),
                  const SizedBox(width: 8),
                  MinimalPill(
                    label: s.createAccount,
                    selected: _isCreateMode,
                    onTap: () => setState(() => _isCreateMode = true),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              BentoCard.hero(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.authSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      if (_isCreateMode) ...[
                        MinimalSectionHeader(title: s.fullNameLabel),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(hintText: s.fullNameHint),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? s.errRequiredName
                              : null,
                        ),
                        const SizedBox(height: 14),
                      ],
                      MinimalSectionHeader(title: s.phoneLabel),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(hintText: s.phoneHint),
                        validator: (v) {
                          final normalized =
                              AppFormatters.normalizePhone(v ?? '');
                          if (normalized.length < 6) {
                            return s.errInvalidPhone;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      MinimalSectionHeader(title: s.passwordLabel),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscurePass,
                        decoration: InputDecoration(
                          hintText: s.passwordHint,
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscurePass = !_obscurePass),
                            icon: Icon(
                              _obscurePass ? IconlyLight.show : IconlyLight.hide,
                              size: 19,
                              color: palette.secondaryText,
                            ),
                          ),
                        ),
                        validator: (v) => (v ?? '').length < 6
                            ? s.errShortPassword
                            : null,
                      ),
                      const SizedBox(height: 22),
                      PrimaryInkButton(
                        label: _isCreateMode ? s.createAccount : s.signIn,
                        icon: IconlyLight.login,
                        isLoading: ctrl.isBusy,
                        onPressed: () => _submit(ctrl, s),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
