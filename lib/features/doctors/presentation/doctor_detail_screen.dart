import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_repository.dart';
import 'package:dd_doctors_app/features/doctors/data/local_doctor_store.dart';
import 'package:dd_doctors_app/features/doctors/presentation/appointment_screen.dart';
import 'package:dd_doctors_app/features/doctors/presentation/common_widgets.dart';
import 'package:dd_doctors_app/features/doctors/presentation/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DoctorDetailScreen extends ConsumerWidget {
  const DoctorDetailScreen({super.key, required this.doctorId});

  final String doctorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorState = ref.watch(doctorDetailProvider(doctorId));

    return Scaffold(
      appBar: AppBar(title: const Text('Карточка врача')),
      body: SafeArea(
        child: doctorState.when(
          data: (doctor) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(doctorDetailProvider(doctorId));
              ref.invalidate(doctorScheduleProvider(doctorId));
              ref.invalidate(doctorReviewsProvider(doctorId));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _Header(doctor: doctor),
                const SizedBox(height: 12),
                _Section(
                  title: 'О враче',
                  child: Text(
                    doctor.description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: 12),
                _Section(title: 'Образование', child: Text(doctor.education)),
                if (doctor.achievements.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Section(
                    title: 'Достижения',
                    child: Column(
                      children: doctor.achievements
                          .map(
                            (item) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.verified_outlined),
                              title: Text(item),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _Schedule(doctorId: doctorId),
                const SizedBox(height: 12),
                _Reviews(doctorId: doctorId),
              ],
            ),
          ),
          error: (error, _) => ErrorStateView(
            message: error.toString(),
            onRetry: () => ref.invalidate(doctorDetailProvider(doctorId)),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
      bottomNavigationBar: doctorState.value == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AppointmentScreen(doctor: doctorState.value!),
                      ),
                    );
                  },
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text('Записаться на приём'),
                ),
              ),
            ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.doctor});

  final Doctor doctor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final specialties = ref.watch(specialtiesProvider).value ?? const [];
    final favoriteIds = ref.watch(favoriteIdsProvider).value ?? const {};
    final specialty = specialties
        .where((item) => item.id == doctor.specialty)
        .map((item) => item.name)
        .firstOrNull;
    final isFavorite = favoriteIds.contains(doctor.id);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DoctorAvatar(url: doctor.avatar, size: 96),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(specialty ?? 'Специалист'),
                  const SizedBox(height: 10),
                  Text(
                    '${formatMoney(doctor.price)} ₸',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _Metric(
                        icon: Icons.star_rounded,
                        text: '${doctor.rating}',
                      ),
                      _Metric(
                        icon: Icons.rate_review_outlined,
                        text: '${doctor.reviewCount} отзывов',
                      ),
                      _Metric(
                        icon: Icons.work_outline,
                        text: '${doctor.experience} лет',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isFavorite ? 'Убрать из избранного' : 'В избранное',
              onPressed: () {
                ref.read(favoriteIdsProvider.notifier).toggle(doctor.id);
              },
              icon: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_outline,
                color: isFavorite ? Theme.of(context).colorScheme.error : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _Schedule extends ConsumerWidget {
  const _Schedule({required this.doctorId});

  final String doctorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheduleState = ref.watch(doctorScheduleProvider(doctorId));

    return _Section(
      title: 'Свободное время',
      child: scheduleState.when(
        data: (slots) {
          if (slots.isEmpty) return const Text('Свободных слотов нет');
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: slots
                .map(
                  (slot) => Chip(
                    avatar: const Icon(Icons.access_time, size: 18),
                    label: Text(formatTimeRange(slot.startTime, slot.endTime)),
                  ),
                )
                .toList(),
          );
        },
        error: (error, _) => Text(error.toString()),
        loading: () => const LinearProgressIndicator(minHeight: 2),
      ),
    );
  }
}

class _Reviews extends ConsumerWidget {
  const _Reviews({required this.doctorId});

  final String doctorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsState = ref.watch(doctorReviewsProvider(doctorId));

    return _Section(
      title: 'Отзывы',
      child: reviewsState.when(
        data: (page) {
          if (page.reviews.isEmpty) return const Text('Пока нет отзывов');
          return Column(
            children: page.reviews
                .map(
                  (review) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(review.patientName),
                    subtitle: Text(review.comment),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('★ ${review.rating}'),
                        Text(
                          formatDate(review.date),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          );
        },
        error: (error, _) => Text(error.toString()),
        loading: () => const LinearProgressIndicator(minHeight: 2),
      ),
    );
  }
}
