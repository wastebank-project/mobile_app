import 'package:flutter/material.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/waste_type_form.dart';

/// "Ubah Jenis Sampah": pops with the updated waste map when saved.
class EditWaste extends StatelessWidget {
  const EditWaste({
    super.key,
    required this.sampah,
    this.existingNames = const [],
  });

  final Map<String, dynamic> sampah;

  /// Names already in use, used to warn about duplicates.
  final List<String> existingNames;

  @override
  Widget build(BuildContext context) =>
      WasteTypeForm(sampah: sampah, existingNames: existingNames);
}
