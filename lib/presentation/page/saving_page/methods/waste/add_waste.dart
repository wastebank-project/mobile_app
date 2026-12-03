import 'package:flutter/material.dart';
import 'package:waste_app/presentation/page/saving_page/methods/waste/waste_type_form.dart';

/// "Tambah Jenis Sampah": creates a waste type, then shows a success screen.
class AddWaste extends StatelessWidget {
  const AddWaste({super.key, this.existingNames = const []});

  /// Names already in use, used to warn about duplicates.
  final List<String> existingNames;

  @override
  Widget build(BuildContext context) =>
      WasteTypeForm(existingNames: existingNames);
}
