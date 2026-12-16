import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:playmus/presentation/assets/app_colors.dart';
import 'package:playmus/presentation/assets/app_icons.dart';
import 'package:playmus/presentation/theme/app_spacing.dart';
import 'package:playmus/services/api_client.dart';
import 'package:playmus/services/location_repository.dart';
import 'package:playmus/services/session.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nick = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  final _nombre = TextEditingController();
  final _ciudad = TextEditingController();
  final _telefono = TextEditingController();
  String _role = 'Jugador';
  bool _loading = false;
  bool _loadingLocations = true;
  List<LocationOption> _locations = [];
  LocationOption? _selectedLocation;

  final TextEditingController _locationCtrl = TextEditingController();
  final FocusNode _locationFocus = FocusNode();
  Timer? _locationSearchDebounce;

  bool? _nickAvailable;
  bool _checkingNick = false;
  Timer? _nickDebounce;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  @override
  void dispose() {
    _nickDebounce?.cancel();
    _locationSearchDebounce?.cancel();
    _nick.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _nombre.dispose();
    _ciudad.dispose();
    _telefono.dispose();
    _locationCtrl.dispose();
    _locationFocus.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    if (!mounted) return;
    setState(() => _loadingLocations = true);
    await _refreshLocationSuggestions('');
  }

  Future<void> _refreshLocationSuggestions(String query) async {
    final trimmedQuery = query.trim();
    try {
      final suggestions = await LocationRepository.instance
          .suggestions(trimmedQuery, limit: 20);
      if (!mounted) return;
      final currentInput = _locationCtrl.text.trim();
      if (currentInput.toLowerCase() != trimmedQuery.toLowerCase()) return;
      setState(() {
        _locations = _mergeSuggestions(suggestions, _selectedLocation);
        _loadingLocations = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (trimmedQuery.isEmpty) _locations = [];
        _loadingLocations = false;
      });
    }
  }

  void _scheduleLocationSuggestions(String query) {
    _locationSearchDebounce?.cancel();
    _locationSearchDebounce = Timer(const Duration(milliseconds: 250), () {
      _refreshLocationSuggestions(query);
    });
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

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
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
                          Text('Cuenta',
                              style:
                                  Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _nick,
                            decoration: InputDecoration(
                              labelText: 'Nick',
                              prefixIcon:
                                  const Icon(Icons.alternate_email),
                              suffixIcon: _buildNickSuffix(),
                            ),
                            onChanged: _onNickChanged,
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Introduce un nick disponible';
                              }
                              if (trimmed.length < 6) {
                                return 'El nick debe tener al menos 6 caracteres';
                              }
                              if (_nickAvailable == false) {
                                return 'Ese nick ya está en uso.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          _NickStatus(
                            icon: _nickAvailabilityIcon(),
                            color: _nickAvailabilityColor(),
                            text: _nickAvailabilityText(),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'Correo electrónico',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) =>
                                (v == null || !v.contains('@'))
                                    ? 'Correo inválido'
                                    : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _password,
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_passwordVisible
                                    ? AppIcons.visibilityOff
                                    : AppIcons.visibility),
                                onPressed: () => setState(() =>
                                    _passwordVisible = !_passwordVisible),
                              ),
                            ),
                            obscureText: !_passwordVisible,
                            validator: (v) =>
                                (v == null || v.length < 6)
                                    ? 'Mínimo 6 caracteres'
                                    : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _confirmPassword,
                            decoration: InputDecoration(
                              labelText: 'Repite la contraseña',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_confirmPasswordVisible
                                    ? AppIcons.visibilityOff
                                    : AppIcons.visibility),
                                onPressed: () => setState(() =>
                                    _confirmPasswordVisible =
                                        !_confirmPasswordVisible),
                              ),
                            ),
                            obscureText: !_confirmPasswordVisible,
                            validator: (v) {
                              if (v == null || v.length < 6) {
                                return 'Mínimo 6 caracteres';
                              }
                              if (v != _password.text) {
                                return 'Las contraseñas no coinciden';
                              }
                              return null;
                            },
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
                          Text('Datos personales',
                              style:
                                  Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _nombre,
                            decoration: const InputDecoration(
                              labelText: 'Nombre',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty)
                                    ? 'Campo obligatorio'
                                    : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _ciudad,
                                  decoration: const InputDecoration(
                                    labelText: 'Ciudad',
                                    prefixIcon:
                                        Icon(Icons.location_city_rounded),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Campo obligatorio'
                                          : null,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: TextFormField(
                                  controller: _telefono,
                                  decoration: const InputDecoration(
                                    labelText: 'Teléfono',
                                    prefixIcon:
                                        Icon(Icons.phone_outlined),
                                  ),
                                  keyboardType: TextInputType.phone,
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Campo obligatorio'
                                          : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildLocationField(),
                          const SizedBox(height: AppSpacing.md),
                          DropdownButtonFormField<String>(
                            initialValue: _role,
                            items: _buildRoleItems(),
                            onChanged: (v) =>
                                setState(() => _role = 'Jugador'),
                            decoration: const InputDecoration(
                              labelText: 'Tipo de perfil',
                              prefixIcon:
                                  Icon(Icons.badge_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : FilledButton(
                          onPressed: (_loadingLocations ||
                                  _role != 'Jugador' ||
                                  _nick.text.trim().length < 6)
                              ? null
                              : () => _register(session),
                          style: FilledButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Crear cuenta'),
                        ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationField() {
    if (_loadingLocations) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: const [
            SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 12),
            Expanded(child: Text('Cargando ubicaciones...')),
          ],
        ),
      );
    }
    if (_locations.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.dangerLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'No hay ubicaciones disponibles. Inténtalo más tarde.',
          style: TextStyle(color: AppColors.danger),
        ),
      );
    }
    final showError =
        _selectedLocation == null && _locationCtrl.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                helperText:
                    'Puedes modificarlo más adelante. Se usa para sugerencias.',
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
        if (showError)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Selecciona un código postal válido.',
              style: TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
      ],
    );
  }

  List<DropdownMenuItem<String>> _buildRoleItems() {
    DropdownMenuItem<String> available(String value, String label) {
      return DropdownMenuItem(value: value, child: Text(label));
    }

    DropdownMenuItem<String> locked(String value, String label) {
      return DropdownMenuItem(
        value: value,
        enabled: false,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Próximamente',
                style: TextStyle(fontSize: 11, color: AppColors.grayMedium),
              ),
            ),
          ],
        ),
      );
    }

    return [
      available('Jugador', 'Jugador'),
      locked('Promotor', 'Promotor'),
      locked('Colaborador', 'Colaborador'),
      locked('Creador de torneos', 'Creador de torneos'),
    ];
  }

  Widget? _buildNickSuffix() {
    if (_checkingNick) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.sm),
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    final value = _nick.text.trim();
    if (value.isEmpty || value.length < 6 || _nickAvailable == null) {
      return null;
    }
    return Icon(
      _nickAvailable! ? AppIcons.checkCircle : AppIcons.cancel,
      color: _nickAvailable! ? AppColors.success : AppColors.danger,
    );
  }

  IconData _nickAvailabilityIcon() {
    final trimmed = _nick.text.trim();
    if (_checkingNick) return AppIcons.hourglass;
    if (trimmed.isEmpty || trimmed.length < 6) return AppIcons.info;
    if (_nickAvailable == true) return AppIcons.checkCircle;
    if (_nickAvailable == false) return AppIcons.cancel;
    return AppIcons.info;
  }

  Color _nickAvailabilityColor() {
    final trimmed = _nick.text.trim();
    if (_checkingNick) return AppColors.warning;
    if (trimmed.isEmpty) return AppColors.grayMedium;
    if (trimmed.length < 6) return AppColors.warning;
    if (_nickAvailable == true) return AppColors.success;
    if (_nickAvailable == false) return AppColors.danger;
    return AppColors.grayMedium;
  }

  String _nickAvailabilityText() {
    if (_checkingNick) return 'Comprobando disponibilidad...';
    final trimmed = _nick.text.trim();
    if (trimmed.isEmpty) return 'Elige un nick único; será tu identificador.';
    if (trimmed.length < 6) return 'Debe tener al menos 6 caracteres.';
    if (_nickAvailable == true) return 'Nick disponible';
    if (_nickAvailable == false) return 'Nick ocupado';
    return 'Introduce un nick para comprobar disponibilidad';
  }

  void _onNickChanged(String value) {
    _nickDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length < 6) {
      setState(() {
        _nickAvailable = null;
        _checkingNick = false;
      });
      return;
    }
    setState(() {
      _checkingNick = true;
      _nickAvailable = null;
    });
    _nickDebounce =
        Timer(const Duration(milliseconds: 400), () => _checkNick(trimmed));
  }

  Future<void> _checkNick(String nick) async {
    if (nick.trim().length < 6) {
      setState(() {
        _nickAvailable = null;
        _checkingNick = false;
      });
      return;
    }
    setState(() => _checkingNick = true);
    try {
      final res = await context
          .read<Session>()
          .api
          .get('/api/users/check-nick', query: {'nick': nick});
      if (!mounted) return;
      if (_nick.text.trim() != nick) return;
      setState(() => _nickAvailable = res['available'] == true);
    } on ApiError {
      if (!mounted) return;
      setState(() => _nickAvailable = null);
    } finally {
      if (mounted) setState(() => _checkingNick = false);
    }
  }

  Future<void> _register(Session session) async {
    if (!_formKey.currentState!.validate()) return;
    if (_nickAvailable == false) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El nick no está disponible.')),
      );
      return;
    }
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Selecciona un código postal válido.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await session.api.post('/api/auth/register', {
        'nick': _nick.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        'nombre': _nombre.text.trim(),
        'ciudad': _ciudad.text.trim(),
        'telefono': _telefono.text.trim(),
        'homeLocation': _selectedLocation?.toMap(),
        'postalCode': _selectedLocation?.code,
        'role': _role,
      });
      final token = res['token'] as String?;
      if (token != null) {
        await session.saveToken(token);
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(context, '/home');
        return;
      }
      if (res['requiresVerification'] == true) {
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Verifica tu correo'),
            content: Text(
                'Hemos enviado un enlace de verificación a ${_email.text.trim()}. '
                'Revisa tu bandeja y confirma tu correo antes de iniciar sesión.'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo completar el registro.')),
      );
    } on ApiError catch (e) {
      if (!context.mounted) return;
      final message = switch (e.code) {
        'nick_taken' => 'Ese nick ya está en uso.',
        'weak-password' => 'La contraseña es demasiado débil.',
        _ => 'Error: ${e.code}',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _NickStatus extends StatelessWidget {
  const _NickStatus({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
