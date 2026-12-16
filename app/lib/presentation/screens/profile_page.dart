import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/location_repository.dart';
import 'package:playmus/services/session.dart';
import 'package:playmus/services/storage_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _loading = false;
  bool _profileComplete = false;
  bool _nickLocked = false;
  bool _uploadingPhoto = false;
  bool _changingPassword = false;

  final _nick = TextEditingController();
  final _nombre = TextEditingController();
  final _ciudad = TextEditingController();
  final _telefono = TextEditingController();
  final _status = TextEditingController();

  final TextEditingController _locationCtrl = TextEditingController();
  final FocusNode _locationFocus = FocusNode();
  Timer? _locationSearchDebounce;

  final ImagePicker _imagePicker = ImagePicker();
  final List<_SocialLink> _socials = [];

  List<LocationOption> _locations = [];
  LocationOption? _selectedLocation;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _socials.add(_SocialLink(platform: _SocialLink.supportedPlatforms.first));
    _load();
  }

  @override
  void dispose() {
    _nick.dispose();
    _nombre.dispose();
    _ciudad.dispose();
    _telefono.dispose();
    _status.dispose();
    _locationCtrl.dispose();
    _locationFocus.dispose();
    _locationSearchDebounce?.cancel();
    for (final social in _socials) {
      social.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final locationRepo = LocationRepository.instance;
      final suggestions = await locationRepo.load(limit: 20);
      final session = context.read<Session>();
      final res = await session.api.get('/api/users/me');
      final profile = Map<String, dynamic>.from(res['profile'] as Map? ?? {});

      _nick.text = (res['user']?['nick'] ?? '').toString();
      _nombre.text = profile['nombre']?.toString() ?? '';
      _ciudad.text = profile['ciudad']?.toString() ?? '';
      _telefono.text = profile['telefono']?.toString() ?? '';
      _status.text = profile['status']?.toString() ?? '';
      _photoUrl = profile['photo_url']?.toString();

      final locationMap = profile['home_location'] as Map<String, dynamic>?;
      final postalCode = profile['postal_code']?.toString();
      var selectedLocation =
          _resolveLocation(suggestions, locationMap, postalCode);
      var baseSuggestions = suggestions;
      final currentSelected = selectedLocation;
      if (currentSelected != null &&
          !suggestions.any((loc) => loc.code == currentSelected.code)) {
        final extra = await locationRepo.suggestions(
          currentSelected.code,
          limit: 1,
        );
        if (extra.isNotEmpty) {
          selectedLocation = extra.first;
          baseSuggestions = [...suggestions, ...extra];
        }
      }
      final availableLocations =
          _mergeSuggestions(baseSuggestions, selectedLocation);

      for (final social in _socials) {
        social.dispose();
      }
      _socials
        ..clear()
        ..addAll(_parseSocials(profile['socials']));
      if (_socials.isEmpty) {
        _socials
            .add(_SocialLink(platform: _SocialLink.supportedPlatforms.first));
      }

      _profileComplete = res['profileComplete'] == true;
      _nickLocked = _nick.text.trim().isNotEmpty;

      if (mounted) {
        setState(() {
          _locations = availableLocations;
          _selectedLocation = selectedLocation;
          _locationCtrl.text = selectedLocation?.displayLabel ?? '';
        });
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: ${e.code}')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  LocationOption? _resolveLocation(
    List<LocationOption> available,
    Map<String, dynamic>? data,
    String? postalCode,
  ) {
    final code = (data?['code'] ?? postalCode ?? '').toString();
    final nameRaw = (data?['name'] ?? data?['label'] ?? '').toString();
    if (code.isEmpty) return null;
    final matching = available.where((loc) => loc.code == code);
    if (matching.isNotEmpty) return matching.first;
    final rawNames = List<String>.from(data?['names'] as List? ?? const []);
    final provinceRaw =
        (data?['province'] ?? data?['provincia'] ?? '').toString();
    final cleanNames = rawNames
        .where((element) => element.toString().trim().isNotEmpty)
        .toList();
    final name = nameRaw.isNotEmpty
        ? nameRaw
        : (cleanNames.isNotEmpty ? cleanNames.first : code);
    return LocationOption(
      code: code,
      name: name,
      names: cleanNames,
      province: provinceRaw.isEmpty ? null : provinceRaw,
    );
  }

  List<LocationOption> _mergeSuggestions(
    List<LocationOption> suggestions,
    LocationOption? selected,
  ) {
    if (selected == null) return List<LocationOption>.from(suggestions);
    final alreadyIncluded = suggestions.any((loc) => loc.code == selected.code);
    if (alreadyIncluded) return List<LocationOption>.from(suggestions);
    return [...suggestions, selected];
  }

  Future<void> _refreshLocationSuggestions(String query) async {
    final trimmedQuery = query.trim();
    final repo = LocationRepository.instance;
    final suggestions = await repo.suggestions(trimmedQuery, limit: 20);
    if (!mounted) return;
    final currentInput = _locationCtrl.text.trim();
    if (currentInput.toLowerCase() != trimmedQuery.toLowerCase()) return;
    setState(() {
      _locations = _mergeSuggestions(suggestions, _selectedLocation);
    });
  }

  void _scheduleLocationSuggestions(String query) {
    _locationSearchDebounce?.cancel();
    _locationSearchDebounce = Timer(const Duration(milliseconds: 250), () {
      _refreshLocationSuggestions(query);
    });
  }

  List<_SocialLink> _parseSocials(dynamic value) {
    if (value is! List) return [];
    return value.whereType<Map>().map((entry) {
      final platform = (entry['platform'] ?? '').toString();
      final url = (entry['url'] ?? entry['handle'] ?? '').toString();
      return _SocialLink(
        platform: platform.isNotEmpty
            ? platform
            : _SocialLink.supportedPlatforms.first,
        url: url,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final session = context.watch<Session>();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_profileComplete)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.danger.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(AppIcons.info,
                      color: AppColors.danger, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Completa todos los datos para usar PlayMus sin restricciones.',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.danger),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          _buildProfileHeader(session),
          const SizedBox(height: AppSpacing.xl),
          _buildFormSection(),
          const SizedBox(height: AppSpacing.lg),
          _buildLocationSelector(),
          const SizedBox(height: AppSpacing.lg),
          _buildSocialsSection(),
          const SizedBox(height: AppSpacing.xl),
          _buildActions(),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(Session session) {
    final hasPhoto = _photoUrl != null && _photoUrl!.trim().isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: hasPhoto
                      ? ClipOval(
                          child: Image.network(
                            _photoUrl!.trim(),
                            width: 96,
                            height: 96,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              AppIcons.profile,
                              size: 44,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : Icon(
                          AppIcons.profile,
                          size: 44,
                          color: AppColors.primary,
                        ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _uploadingPhoto ? null : _showPhotoOptions,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.surface, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            if (_uploadingPhoto)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            const SizedBox(height: AppSpacing.md),
            Text(
              session.nick ?? _nick.text.trim(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              session.email ?? '-',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.photoLibrary),
              title: const Text('Galería'),
              onTap: () {
                Navigator.pop(context);
                _pickFromGallery();
              },
            ),
            ListTile(
              leading: const Icon(AppIcons.uploadFile),
              title: const Text('Subir archivo'),
              onTap: () {
                Navigator.pop(context);
                _pickFromFiles();
              },
            ),
            if (_photoUrl != null && _photoUrl!.isNotEmpty)
              ListTile(
                leading: Icon(AppIcons.delete, color: AppColors.danger),
                title: Text('Quitar foto',
                    style: TextStyle(color: AppColors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _photoUrl = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Datos personales',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _nick,
              enabled: !_nickLocked,
              decoration: InputDecoration(
                labelText: 'Nick',
                prefixIcon: const Icon(Icons.alternate_email),
                helperText: _nickLocked
                    ? 'Nick bloqueado, contacta con soporte para modificarlo.'
                    : 'El nick identifica tu cuenta y no se podrá cambiar.',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _status,
              decoration: const InputDecoration(
                labelText: 'Estado',
                prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                helperText: 'Mensaje visible para otros jugadores (máx. 140).',
              ),
              maxLength: 140,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nombre,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ciudad,
                    decoration: const InputDecoration(
                      labelText: 'Ciudad',
                      prefixIcon: Icon(Icons.location_city_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: _telefono,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSelector() {
    if (_locations.isEmpty) {
      if (_loading) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: const [
                CircularProgressIndicator(strokeWidth: 2),
                SizedBox(width: 12),
                Expanded(child: Text('Cargando ubicaciones disponibles...')),
              ],
            ),
          ),
        );
      }
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.dangerLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'No hay ubicaciones disponibles. Importa el catálogo de códigos postales.',
          style: TextStyle(color: AppColors.danger),
        ),
      );
    }
    final hasInputError =
        _selectedLocation == null && _locationCtrl.text.trim().isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Zona de juego',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            RawAutocomplete<LocationOption>(
              textEditingController: _locationCtrl,
              focusNode: _locationFocus,
              displayStringForOption: (option) => option.displayLabel,
              optionsBuilder: (textEditingValue) {
                if (_locations.isEmpty) {
                  return const Iterable<LocationOption>.empty();
                }
                final query = textEditingValue.text.trim().toLowerCase();
                if (query.isEmpty) return _locations.take(20);
                return _locations
                    .where((loc) => loc.matchesQuery(query))
                    .take(20);
              },
              onSelected: (option) {
                setState(() {
                  _selectedLocation = option;
                  _locationCtrl.text = option.displayLabel;
                });
              },
              fieldViewBuilder:
                  (context, controller, focusNode, onFieldSubmitted) {
                return TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: 'Código postal / localidad',
                    prefixIcon: Icon(Icons.place_outlined),
                    helperText: 'Busca y selecciona un resultado.',
                  ),
                  onChanged: (value) {
                    final match = LocationRepository.instance.match(value);
                    setState(() => _selectedLocation = match);
                    _scheduleLocationSuggestions(value);
                  },
                );
              },
              optionsViewBuilder: (context, onSelected, options) {
                final optionList = options.toList();
                if (optionList.isEmpty) return const SizedBox.shrink();
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 240,
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: optionList.length,
                        itemBuilder: (context, index) {
                          final option = optionList[index];
                          return ListTile(
                            title: Text(option.displayLabel),
                            subtitle: option.province != null
                                ? Text(option.province!)
                                : null,
                            onTap: () => onSelected(option),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            if (hasInputError)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Selecciona un código postal válido de la lista.',
                  style: TextStyle(
                      color: AppColors.danger, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Redes sociales',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Añadir red social',
                  onPressed: () {
                    setState(() {
                      _socials.add(_SocialLink(
                          platform: _SocialLink.supportedPlatforms.first));
                    });
                  },
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(AppIcons.add,
                        size: 16, color: AppColors.primary),
                  ),
                ),
              ],
            ),
            if (_socials.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Añade enlaces a tus redes sociales.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ..._socials.map((link) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 140,
                          child: DropdownButtonFormField<String>(
                            initialValue: link.platform,
                            decoration: const InputDecoration(
                              labelText: 'Plataforma',
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                            ),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => link.platform = value);
                            },
                            items: _SocialLink.supportedPlatforms
                                .map((platform) => DropdownMenuItem(
                                      value: platform,
                                      child: Text(platform, style: const TextStyle(fontSize: 13)),
                                    ))
                                .toList(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: link.controller,
                            decoration: const InputDecoration(
                              labelText: 'URL o usuario',
                              hintText: 'https://...',
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar',
                          onPressed: () {
                            setState(() {
                              link.dispose();
                              _socials.remove(link);
                            });
                          },
                          icon: Icon(AppIcons.close,
                              size: 18, color: AppColors.grayMedium),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Guardar cambios'),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: _changingPassword ? null : _changePassword,
          icon: const Icon(AppIcons.lockReset),
          label: const Text('Cambiar contraseña'),
        ),
        if (_changingPassword)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.sm),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        const SizedBox(height: AppSpacing.xl),
        Center(
          child: TextButton(
            onPressed: _confirmDelete,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
            ),
            child: const Text('Borrar cuenta'),
          ),
        ),
      ],
    );
  }

  Future<void> _changePassword() async {
    final payload = await _promptPasswordChange();
    if (payload == null) return;
    setState(() => _changingPassword = true);
    try {
      await context.read<Session>().api.post('/api/users/me/change-password', {
        'currentPassword': payload.currentPassword,
        'newPassword': payload.newPassword,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada correctamente.')),
      );
    } on ApiError catch (e) {
      if (!mounted) return;
      var message = 'No se pudo actualizar la contraseña.';
      if (e.code == 'invalid_current_password') {
        message = 'La contraseña actual no es correcta.';
      } else if (e.code == 'invalid_input') {
        message = 'La nueva contraseña debe tener al menos 6 caracteres.';
      } else if (e.code == 'password_unchanged') {
        message = 'La nueva contraseña debe ser diferente a la actual.';
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  Future<_PasswordChangeData?> _promptPasswordChange() {
    return showDialog<_PasswordChangeData?>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final formKey = GlobalKey<FormState>();
        final current = TextEditingController();
        final newPassword = TextEditingController();
        final confirm = TextEditingController();
        var showCurrent = false;
        var showNew = false;
        var showConfirm = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            Widget passwordField({
              required TextEditingController controller,
              required String label,
              required bool show,
              required VoidCallback onToggle,
              String? Function(String?)? validator,
            }) {
              return TextFormField(
                controller: controller,
                obscureText: !show,
                decoration: InputDecoration(
                  labelText: label,
                  suffixIcon: IconButton(
                    icon: Icon(
                        show ? AppIcons.visibilityOff : AppIcons.visibility),
                    onPressed: onToggle,
                  ),
                ),
                validator: validator,
              );
            }

            return AlertDialog(
              title: const Text('Cambiar contraseña'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    passwordField(
                      controller: current,
                      label: 'Contraseña actual',
                      show: showCurrent,
                      onToggle: () =>
                          setModalState(() => showCurrent = !showCurrent),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Introduce tu contraseña actual'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    passwordField(
                      controller: newPassword,
                      label: 'Nueva contraseña',
                      show: showNew,
                      onToggle: () =>
                          setModalState(() => showNew = !showNew),
                      validator: (value) =>
                          (value == null || value.length < 6)
                              ? 'Mínimo 6 caracteres'
                              : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    passwordField(
                      controller: confirm,
                      label: 'Confirmar contraseña',
                      show: showConfirm,
                      onToggle: () =>
                          setModalState(() => showConfirm = !showConfirm),
                      validator: (value) => value != newPassword.text
                          ? 'Las contraseñas no coinciden'
                          : null,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    Navigator.pop(
                      context,
                      _PasswordChangeData(
                        currentPassword: current.text,
                        newPassword: newPassword.text,
                      ),
                    );
                  },
                  child: const Text('Actualizar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _pickFromGallery() async {
    try {
      final file = await _imagePicker.pickImage(
          source: ImageSource.gallery, maxWidth: 1024);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await _uploadPhoto(bytes, file.name);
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
      final picked = result.files.first;
      final bytes = picked.bytes;
      if (bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No fue posible leer el archivo.')),
        );
        return;
      }
      await _uploadPhoto(bytes, picked.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cargar la imagen.')));
    }
  }

  Future<void> _uploadPhoto(Uint8List data, String? filename) async {
    setState(() => _uploadingPhoto = true);
    try {
      final ext = _extractExtension(filename);
      final url = await StorageService.instance
          .uploadProfilePhoto(data, fileExtension: ext);
      setState(() => _photoUrl = url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto guardada correctamente.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al subir la foto.')));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  String? _extractExtension(String? name) {
    if (name == null) return null;
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return null;
    return name.substring(dot + 1);
  }

  Future<void> _save() async {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Selecciona un código postal o localidad válida.')),
      );
      return;
    }
    try {
      final body = {
        if (!_nickLocked) 'nick': _nick.text.trim(),
        'photoUrl': _photoUrl?.trim() ?? '',
        'nombre': _nombre.text.trim(),
        'ciudad': _ciudad.text.trim(),
        'telefono': _telefono.text.trim(),
        'status': _status.text.trim(),
        'homeLocation': _selectedLocation?.toMap(),
        'postalCode': _selectedLocation?.code,
        'socials': _socials
            .map((link) => link.toMap())
            .where((value) => value['url']!.isNotEmpty)
            .toList(),
      };
      final res = await context.read<Session>().api.put('/api/users/me', body);
      context.read<Session>().applyProfileResponse({
        'user': {'nick': res['nick']},
        'profileComplete': res['profileComplete'],
      });
      if (!_nickLocked && (_nick.text.trim().isNotEmpty)) {
        setState(() => _nickLocked = true);
      }
      setState(() => _profileComplete = res['profileComplete'] == true);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Perfil actualizado')));
    } on ApiError catch (e) {
      if (!mounted) return;
      final message = switch (e.code) {
        'nick_taken' => 'Ese nick ya está en uso.',
        'nick_locked' => 'El nick ya no puede modificarse.',
        _ => 'Error: ${e.code}',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _confirmDelete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar cuenta'),
        content: const Text(
            '¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await context.read<Session>().api.delete('/api/users/me');
      if (!mounted) return;
      await context.read<Session>().logout();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } on ApiError catch (e) {
      if (!mounted) return;
      final message = e.code == 'reauth_required'
          ? 'Vuelve a iniciar sesión para confirmar el borrado.'
          : 'Error al borrar la cuenta: ${e.code}';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class _PasswordChangeData {
  const _PasswordChangeData({
    required this.currentPassword,
    required this.newPassword,
  });

  final String currentPassword;
  final String newPassword;
}

class _SocialLink {
  _SocialLink({
    required this.platform,
    String? url,
  }) : controller = TextEditingController(text: url ?? '');

  static const supportedPlatforms = [
    'Instagram',
    'Facebook',
    'TikTok',
    'Twitter / X',
    'YouTube',
    'Twitch',
    'Otra',
  ];

  String platform;
  final TextEditingController controller;

  Map<String, String> toMap() {
    return {
      'platform': platform,
      'url': controller.text.trim(),
    };
  }

  void dispose() {
    controller.dispose();
  }
}
