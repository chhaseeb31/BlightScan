import 'package:blightscan/core/localization/app_text.dart';
import 'package:material_ui/material_ui.dart';

import '../services/farm_location_service.dart';

class FarmLocationField extends StatefulWidget {
  const FarmLocationField({
    super.key,
    required this.controller,
    this.autoLocate = false,
  });
  final TextEditingController controller;
  final bool autoLocate;
  @override
  State<FarmLocationField> createState() => _FarmLocationFieldState();
}

class _FarmLocationFieldState extends State<FarmLocationField> {
  bool busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.autoLocate && widget.controller.text.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) locate();
      });
    }
  }

  Future<void> locate() async {
    final previous = widget.controller.text;
    setState(() => busy = true);
    try {
      final location = await FarmLocationService().locate();
      if (mounted && widget.controller.text == previous) {
        widget.controller.text = location;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: AppText(
              'Location unavailable. Please enter your farm location manually.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextFormField(
        controller: widget.controller,
        maxLines: 2,
        minLines: 1,
        decoration: InputDecoration(
          labelText: tr(context, 'Farm Location'),
          hintText: tr(context, 'Village, city or farm address'),
          prefixIcon: const Icon(Icons.location_on_outlined),
        ),
        validator: (value) => value == null || value.trim().isEmpty
            ? tr(context, 'Enter your farm location')
            : null,
      ),
      TextButton.icon(
        onPressed: busy ? null : locate,
        icon: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location, size: 18),
        label: AppText(
          busy ? 'Finding your location...' : 'Use my current location',
        ),
      ),
      const AppText(
        'Check the detected address. You can edit it before saving.',
      ),
    ],
  );
}
