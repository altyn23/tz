import 'package:dd_doctors_app/features/auth/data/auth_repository.dart';
import 'package:dd_doctors_app/features/auth/presentation/login_screen.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_repository.dart';
import 'package:dd_doctors_app/features/doctors/data/local_doctor_store.dart';
import 'package:dd_doctors_app/features/doctors/presentation/formatters.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppointmentScreen extends ConsumerStatefulWidget {
  const AppointmentScreen({super.key, required this.doctor});

  final Doctor doctor;

  @override
  ConsumerState<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends ConsumerState<AppointmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _complaintsController = TextEditingController();
  final _chronicController = TextEditingController();
  final _heightController = TextEditingController(text: '170');
  final _weightController = TextEditingController(text: '70');

  Slot? _selectedSlot;
  String? _filePath;
  bool _isSubmitting = false;
  int _currentStep = 0;

  @override
  void dispose() {
    _complaintsController.dispose();
    _chronicController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheduleState = ref.watch(doctorScheduleProvider(widget.doctor.id));
    final isAuthenticated =
        ref.watch(authControllerProvider).value?.isAuthenticated ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Запись на приём')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Stepper(
            currentStep: _currentStep,
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    FilledButton(
                      onPressed: _isSubmitting ? null : details.onStepContinue,
                      child: Text(_currentStep == 2 ? 'Подтвердить' : 'Далее'),
                    ),
                    if (_currentStep > 0) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _isSubmitting ? null : details.onStepCancel,
                        child: const Text('Назад'),
                      ),
                    ],
                  ],
                ),
              );
            },
            onStepContinue: _currentStep == 2
                ? _submit
                : () {
                    if (_currentStep == 0 && _selectedSlot == null) {
                      _showSnack('Выберите свободное время');
                      return;
                    }
                    if (_currentStep == 1 &&
                        !_formKey.currentState!.validate()) {
                      return;
                    }
                    setState(() => _currentStep += 1);
                  },
            onStepCancel: () => setState(() => _currentStep -= 1),
            steps: [
              Step(
                title: const Text('Время'),
                isActive: _currentStep >= 0,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: ListTile(
                        title: Text(widget.doctor.name),
                        subtitle: Text('${formatMoney(widget.doctor.price)} ₸'),
                        leading: const Icon(Icons.medical_services_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    scheduleState.when(
                      data: (slots) {
                        if (slots.isEmpty) {
                          return const Text('Свободных слотов нет');
                        }
                        _selectedSlot ??= slots.first;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: slots
                              .map(
                                (slot) => ChoiceChip(
                                  selected: _selectedSlot?.id == slot.id,
                                  label: Text(
                                    formatTimeRange(
                                      slot.startTime,
                                      slot.endTime,
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setState(() => _selectedSlot = slot);
                                  },
                                ),
                              )
                              .toList(),
                        );
                      },
                      error: (error, _) => Text(error.toString()),
                      loading: () =>
                          const LinearProgressIndicator(minHeight: 2),
                    ),
                  ],
                ),
              ),
              Step(
                title: const Text('Данные'),
                isActive: _currentStep >= 1,
                content: Column(
                  children: [
                    TextFormField(
                      controller: _complaintsController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Жалобы',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 5) {
                          return 'Опишите жалобы подробнее';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _chronicController,
                      decoration: const InputDecoration(
                        labelText: 'Хронические заболевания',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _heightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Рост, см',
                            ),
                            validator: _numberValidator,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _weightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Вес, кг',
                            ),
                            validator: _numberValidator,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.attach_file),
                      label: Text(
                        _filePath == null
                            ? 'Прикрепить анализы'
                            : 'Файл выбран',
                      ),
                    ),
                  ],
                ),
              ),
              Step(
                title: const Text('Подтверждение'),
                isActive: _currentStep >= 2,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isAuthenticated)
                      const Text('Перед подтверждением нужно войти в аккаунт.'),
                    if (_selectedSlot != null)
                      Text(
                        'Время: ${formatTimeRange(_selectedSlot!.startTime, _selectedSlot!.endTime)}',
                      ),
                    Text('Жалобы: ${_complaintsController.text}'),
                    const SizedBox(height: 12),
                    if (_isSubmitting) const LinearProgressIndicator(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _numberValidator(String? value) {
    final number = double.tryParse(value?.replaceAll(',', '.') ?? '');
    if (number == null || number <= 0) return 'Введите число';
    return null;
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(withData: false);
    if (result?.files.single.path != null) {
      setState(() => _filePath = result!.files.single.path);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSlot == null) {
      _showSnack('Выберите свободное время');
      return;
    }
    final isAuthenticated =
        ref.read(authControllerProvider).value?.isAuthenticated ?? false;
    if (!isAuthenticated) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      final loggedIn =
          ref.read(authControllerProvider).value?.isAuthenticated ?? false;
      if (!loggedIn) return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(doctorRepositoryProvider)
          .createAppointment(
            AppointmentFormData(
              scheduleSlotId: _selectedSlot!.id,
              complaints: _complaintsController.text.trim(),
              chronicDiseases: _chronicController.text.trim(),
              height: double.parse(_heightController.text.replaceAll(',', '.')),
              weight: double.parse(_weightController.text.replaceAll(',', '.')),
              testResultsPath: _filePath,
            ),
          );
      await ref
          .read(appointmentRecordsProvider.notifier)
          .add(
            AppointmentRecord(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              doctorId: widget.doctor.id,
              doctorName: widget.doctor.name,
              slotId: _selectedSlot!.id,
              startTime: _selectedSlot!.startTime,
              endTime: _selectedSlot!.endTime,
              complaints: _complaintsController.text.trim(),
              chronicDiseases: _chronicController.text.trim(),
              height: double.parse(_heightController.text.replaceAll(',', '.')),
              weight: double.parse(_weightController.text.replaceAll(',', '.')),
              createdAt: DateTime.now(),
            ),
          );
      if (!mounted) return;
      _showSnack('Запись успешно создана');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      _showSnack(error.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
