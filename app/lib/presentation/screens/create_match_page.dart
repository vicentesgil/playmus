import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/session.dart';
import 'package:playmus/services/storage_service.dart';

class CreateMatchPage extends StatefulWidget {
  const CreateMatchPage({super.key});

  @override
  State<CreateMatchPage> createState() => _CreateMatchPageState();
}

class _CreateMatchPageState extends State<CreateMatchPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _placeName = TextEditingController();
  final _accessCode = TextEditingController();
  DateTime _dateTime = DateTime.now().add(const Duration(hours: 2));
  String _placeType = 'bar';
  String _matchType = 'amistosa';
  bool _isPrivate = false;
  bool _loading = false;
  bool _uploadingPhoto = false;
  String? _photoUrl;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void dispose() {
    _title.dispose();
    _placeName.dispose();
    _accessCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear partida')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Información básica',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(
                          labelText: 'Título de la partida',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Introduce un título para la partida';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        value: _placeType,
                        items: const [
                          DropdownMenuItem(value: 'bar', child: Text('Bar')),
                          DropdownMenuItem(value: 'club', child: Text('Club')),
                          DropdownMenuItem(
                              value: 'privada', child: Text('Privada')),
                          DropdownMenuItem(
                              value: 'otros', child: Text('Otros')),
                        ],
                        onChanged: (v) =>
                            setState(() => _placeType = v ?? 'bar'),
                        decoration: const InputDecoration(
                          labelText: 'Tipo de lugar',
                          prefixIcon: Icon(Icons.place_outlined),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _placeName,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del lugar',
                          prefixIcon: Icon(Icons.store_rounded),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Indica el nombre del lugar';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildPhotoPicker(),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fecha y tipo',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.md),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _pickDateTime,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(AppIcons.calendar,
                                  color: AppColors.primary),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text('Fecha y hora',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                    Text(
                                      _formatDateTime(_dateTime),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.edit_rounded,
                                  size: 18, color: AppColors.grayMedium),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        value: _matchType,
                        items: const [
                          DropdownMenuItem(
                              value: 'amistosa', child: Text('Amistosa')),
                          DropdownMenuItem(
                              value: 'puntuable', child: Text('Puntuable')),
                        ],
                        onChanged: (v) =>
                            setState(() => _matchType = v ?? 'amistosa'),
                        decoration: const InputDecoration(
                          labelText: 'Tipo de partida',
                          prefixIcon: Icon(Icons.sports_esports_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Partida privada',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                Text(
                                  'Requerirá un código para apuntarse.',
                                  style:
                                      Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: _isPrivate,
                            onChanged: (v) =>
                                setState(() => _isPrivate = v),
                          ),
                        ],
                      ),
                      if (_isPrivate) ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _accessCode,
                          decoration: const InputDecoration(
                            labelText: 'Código de acceso',
                            prefixIcon: Icon(AppIcons.lock),
                          ),
                          validator: (v) {
                            if (_isPrivate &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Introduce un código para la partida privada';
                            }
                            return null;
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.infoLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(AppIcons.info, size: 18, color: AppColors.info),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Cada partida admite un máximo de 4 jugadores.',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.info),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : FilledButton(
                      onPressed: _create,
                      style: FilledButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Crear partida'),
                    ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year a las $hour:$minute';
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: _dateTime,
    );
    if (d == null) return;
    if (!context.mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (t == null) return;
    setState(() =>
        _dateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Widget _buildPhotoPicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Imagen de la partida',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (_photoUrl != null && _photoUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _photoUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(AppIcons.imagePlaceholder,
                        size: 40, color: AppColors.grayMedium),
                  ),
                ),
              )
            else
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.surfaceVariant,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 36, color: AppColors.grayMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Aún no has seleccionado imagen',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _uploadingPhoto ? null : _pickFromGallery,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(AppIcons.photo, size: 18),
                        const SizedBox(width: 6),
                        const Text('Galería'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _uploadingPhoto ? null : _pickFromFiles,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(AppIcons.uploadFile, size: 18),
                        const SizedBox(width: 6),
                        const Text('Archivo'),
                      ],
                    ),
                  ),
                ),
                if (_photoUrl != null && _photoUrl!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: 'Quitar',
                    onPressed: _uploadingPhoto
                        ? null
                        : () => setState(() => _photoUrl = null),
                    icon: Icon(AppIcons.delete,
                        color: AppColors.danger, size: 20),
                  ),
                ],
              ],
            ),
            if (_uploadingPhoto)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromGallery() async {
    try {
      final image = await _imagePicker.pickImage(
          source: ImageSource.gallery, maxWidth: 1280);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      await _uploadPhoto(bytes, image.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cargar la imagen.')));
    }
  }

  Future<void> _pickFromFiles() async {
    try {
      final result = await FilePicker.platform
          .pickFiles(type: FileType.image, withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No fue posible leer el archivo.')),
        );
        return;
      }
      await _uploadPhoto(bytes, file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cargar la imagen.')));
    }
  }

  Future<void> _uploadPhoto(Uint8List data, String? filename) async {
    setState(() => _uploadingPhoto = true);
    try {
      final ext = _extensionFromName(filename);
      final url = await StorageService.instance
          .uploadMatchPhoto(data, fileExtension: ext);
      setState(() => _photoUrl = url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagen subida correctamente.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al subir la imagen.')));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  String? _extensionFromName(String? filename) {
    if (filename == null) return null;
    final dot = filename.lastIndexOf('.');
    if (dot == -1 || dot == filename.length - 1) return null;
    return filename.substring(dot + 1);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final api = context.read<Session>().api;
      await api.post('/api/matches', {
        'title': _title.text.trim(),
        'photoUrl': _photoUrl ?? '',
        'placeType': _placeType,
        'placeName': _placeName.text.trim(),
        'dateTime': _dateTime.toIso8601String(),
        'matchType': _matchType,
        'isPrivate': _isPrivate,
        'accessCode': _isPrivate ? _accessCode.text.trim() : null,
      });
      if (!mounted) return;
      Navigator.pop(context);
    } on ApiError catch (e) {
      if (!mounted) return;
      final message = switch (e.code) {
        'code_required' => 'Introduce un código para la partida privada.',
        'match_limit' =>
          'Solo puedes tener 6 partidas creadas simultáneamente.',
        _ => 'Error: ${e.code}',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
