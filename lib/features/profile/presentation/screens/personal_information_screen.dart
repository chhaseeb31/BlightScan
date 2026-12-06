import 'package:blightscan/core/localization/app_text.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/input_validators.dart';

import 'package:provider/provider.dart';

import '../../../../core/services/auth_session_service.dart';
import '../../../../core/widgets/farm_location_field.dart';
import '../../../../core/widgets/gs_app_bar.dart';
import '../widgets/profile_photo_avatar.dart';

class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({super.key});
  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final location = TextEditingController();
  bool loading = true, saving = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final session = context.read<AuthSessionService>();
      try {
        await session.loadProfileDetails();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: AppText(
                'Could not refresh profile. Check your connection.',
              ),
            ),
          );
        }
      }
      if (!mounted) return;
      name.text = session.displayName;
      phone.text = session.phone;
      location.text = session.farmLocation;
      setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    location.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await context.read<AuthSessionService>().saveProfileDetails(
        name: name.text,
        phone: phone.text,
        farmLocation: location.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: AppText('Profile updated.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText('Could not save profile. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const GSAppBar(title: 'Personal Information'),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Center(child: ProfilePhotoAvatar(radius: 48)),
                const SizedBox(height: 28),
                TextFormField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Full Name'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) => v == null || v.trim().length < 2
                      ? tr(context, 'Enter your full name')
                      : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  initialValue: context.read<AuthSessionService>().displayEmail,
                  readOnly: true,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontFamily: 'DMSans'),
                  decoration: InputDecoration(
                    labelText: tr(context, 'Email'),
                    prefixIcon: const Icon(Icons.email_outlined),
                    suffixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Phone Number'),
                    hintText: tr(context, '+92 300 1234567'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  validator: (value) {
                    final error = InputValidators.phone(value);
                    return error == null ? null : tr(context, error);
                  },
                ),
                const SizedBox(height: 20),
                FarmLocationField(controller: location),
                const SizedBox(height: 20),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.eco_outlined),
                  title: AppText('Primary Crop'),
                  subtitle: AppText('Tomato'),
                  trailing: Icon(Icons.lock_outline),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: saving ? null : save,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: AppText(saving ? 'Saving...' : 'Save Changes'),
                  ),
                ),
              ],
            ),
          ),
  );
}
