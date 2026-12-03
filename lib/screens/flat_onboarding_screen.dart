import 'package:flutter/material.dart';
import 'package:flatmate/core/icons/iconly.dart';
import 'package:provider/provider.dart';

import '../controllers/flatmate_controller.dart';
import '../controllers/settings_controller.dart';
import '../core/l10n/app_strings.dart';
import '../core/l10n/formatters.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/minimal_app_bar.dart';
import '../core/widgets/minimal_components.dart';
import '../core/widgets/minimal_pill.dart';

class FlatOnboardingScreen extends StatefulWidget {
  final bool asModalPage;

  const FlatOnboardingScreen({
    super.key,
    this.asModalPage = false,
  });

  @override
  State<FlatOnboardingScreen> createState() => _FlatOnboardingScreenState();
}

class _FlatOnboardingScreenState extends State<FlatOnboardingScreen> {
  final _createFormKey = GlobalKey<FormState>();
  final _joinFormKey = GlobalKey<FormState>();

  final _flatNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  final _inviteCodeCtrl = TextEditingController();

  bool _joinMode = false;

  @override
  void dispose() {
    _flatNameCtrl.dispose();
    _addressCtrl.dispose();
    _rentCtrl.dispose();
    _inviteCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreate(FlatMateController ctrl, AppStrings s) async {
    if (!_createFormKey.currentState!.validate()) return;
    final rent = AppFormatters.parseAmount(_rentCtrl.text) ?? 0;
    try {
      await ctrl.createFlat(
        name: _flatNameCtrl.text,
        address: _addressCtrl.text,
        baseRent: rent,
      );
      if (mounted && widget.asModalPage) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errOperationFailed)),
        );
      }
    }
  }

  Future<void> _handleJoin(FlatMateController ctrl, AppStrings s) async {
    if (!_joinFormKey.currentState!.validate()) return;
    try {
      final ok = await ctrl.joinFlatByCode(_inviteCodeCtrl.text);
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errFlatNotFound)),
        );
      } else if (widget.asModalPage) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.errOperationFailed)),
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
      appBar: MinimalAppBar(
        title: s.setupFlatTitle,
        isBangla: s.isBangla,
        showNotificationBell: false,
        showBackButton: widget.asModalPage,
        trailingCustomAction: !widget.asModalPage
            ? Padding(
                padding: const EdgeInsets.only(right: 14),
                child: IconButton(
                  onPressed: ctrl.signOut,
                  icon: Icon(
                    IconlyLight.logout,
                    size: 20,
                    color: palette.secondaryText,
                  ),
                ),
              )
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Single MinimalPill selector row
            Row(
              children: [
                MinimalPill(
                  label: s.createFlatTab,
                  leadingIcon: IconlyLight.home,
                  selected: !_joinMode,
                  onTap: () => setState(() => _joinMode = false),
                ),
                const SizedBox(width: 8),
                MinimalPill(
                  label: s.joinFlatTab,
                  leadingIcon: IconlyLight.ticket,
                  selected: _joinMode,
                  onTap: () => setState(() => _joinMode = true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!_joinMode)
              BentoCard.hero(
                child: Form(
                  key: _createFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MinimalSectionHeader(title: s.flatNameLabel),
                      TextFormField(
                        controller: _flatNameCtrl,
                        decoration: InputDecoration(hintText: s.flatNameHint),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? s.errRequiredTitle
                            : null,
                      ),
                      const SizedBox(height: 16),
                      MinimalSectionHeader(title: s.flatAddressLabel),
                      TextFormField(
                        controller: _addressCtrl,
                        decoration: InputDecoration(hintText: s.flatAddressHint),
                      ),
                      const SizedBox(height: 16),
                      MinimalSectionHeader(title: s.monthlyRentLabel),
                      TextFormField(
                        controller: _rentCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(hintText: s.monthlyRentHint),
                        validator: (v) {
                          final amt = AppFormatters.parseAmount(v ?? '');
                          if (amt == null || amt < 0) return s.errInvalidAmount;
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      PrimaryInkButton(
                        label: s.createFlatAction,
                        icon: IconlyLight.plus,
                        isLoading: ctrl.isBusy,
                        onPressed: () => _handleCreate(ctrl, s),
                      ),
                    ],
                  ),
                ),
              )
            else
              BentoCard.hero(
                child: Form(
                  key: _joinFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.inviteCodeHelper,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 18),
                      MinimalSectionHeader(title: s.inviteCodeLabel),
                      TextFormField(
                        controller: _inviteCodeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              letterSpacing: 2,
                            ),
                        decoration: InputDecoration(hintText: s.inviteCodeHint),
                        validator: (v) {
                          final cleaned = (v ?? '').trim();
                          if (cleaned.length < 4) return s.errInvalidCode;
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      PrimaryInkButton(
                        label: s.joinFlatAction,
                        icon: IconlyLight.login,
                        isLoading: ctrl.isBusy,
                        onPressed: () => _handleJoin(ctrl, s),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
