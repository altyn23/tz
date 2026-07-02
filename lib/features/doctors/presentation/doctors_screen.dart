import 'package:dd_doctors_app/features/auth/data/auth_repository.dart';
import 'package:dd_doctors_app/features/auth/presentation/login_screen.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_models.dart';
import 'package:dd_doctors_app/features/doctors/data/doctor_repository.dart';
import 'package:dd_doctors_app/features/doctors/data/local_doctor_store.dart';
import 'package:dd_doctors_app/features/doctors/presentation/common_widgets.dart';
import 'package:dd_doctors_app/features/doctors/presentation/doctor_detail_screen.dart';
import 'package:dd_doctors_app/features/doctors/presentation/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

final selectedHomeTabProvider = StateProvider<int>((ref) => 0);

class DoctorsScreen extends ConsumerStatefulWidget {
  const DoctorsScreen({super.key});

  @override
  ConsumerState<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends ConsumerState<DoctorsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(selectedHomeTabProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleForTab(selectedTab)),
        actions: [
          const _AuthAction(),
          IconButton(
            tooltip: 'Обновить',
            onPressed: () {
              ref.invalidate(doctorsPageProvider);
              ref.invalidate(allDoctorsProvider);
              ref.invalidate(specialtiesProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: selectedTab,
          children: [
            _DoctorsCatalog(searchController: _searchController),
            const _FavoritesView(),
            const _AppointmentsView(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          ref.read(selectedHomeTabProvider.notifier).state = index;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'Врачи',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'Избранное',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Записи',
          ),
        ],
      ),
    );
  }

  String _titleForTab(int index) {
    return switch (index) {
      1 => 'Избранное',
      2 => 'Мои записи',
      _ => 'Врачи',
    };
  }
}

class _AuthAction extends ConsumerWidget {
  const _AuthAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final auth = authState.value;

    if (authState.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (auth?.isAuthenticated == true) {
      return PopupMenuButton<String>(
        tooltip: 'Профиль',
        icon: const Icon(Icons.account_circle_outlined),
        onSelected: (value) {
          if (value == 'logout') {
            ref.read(authControllerProvider.notifier).logout();
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            enabled: false,
            child: Text(auth?.user?.email ?? 'Вы вошли'),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem<String>(value: 'logout', child: Text('Выйти')),
        ],
      );
    }

    return IconButton(
      tooltip: 'Войти',
      onPressed: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen()));
      },
      icon: const Icon(Icons.login),
    );
  }
}

class _DoctorsCatalog extends ConsumerWidget {
  const _DoctorsCatalog({required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorsState = ref.watch(doctorsPageProvider);
    final query = ref.watch(doctorQueryProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    hintText: 'Поиск по имени врача',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (value) {
                    ref.read(doctorQueryProvider.notifier).state = query
                        .copyWith(page: 1, search: value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Фильтры',
                onPressed: () => _showFiltersSheet(context, ref, query),
                icon: const Icon(Icons.tune),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Сбросить',
                onPressed: () {
                  searchController.clear();
                  ref.read(doctorQueryProvider.notifier).state =
                      const DoctorQuery();
                },
                icon: const Icon(Icons.filter_alt_off_outlined),
              ),
            ],
          ),
        ),
        _ActiveFilters(query: query),
        Expanded(
          child: doctorsState.when(
            data: (page) {
              if (page.doctors.isEmpty) return const EmptyStateView();
              return RefreshIndicator(
                onRefresh: () => ref.refresh(doctorsPageProvider.future),
                child: _ResponsiveDoctorList(
                  doctors: page.doctors,
                  footer: _Pagination(page: page.pagination),
                ),
              );
            },
            error: (error, _) => ErrorStateView(
              message: error.toString(),
              onRetry: () => ref.invalidate(doctorsPageProvider),
            ),
            loading: () => const DoctorsSkeletonList(),
          ),
        ),
      ],
    );
  }

  void _showFiltersSheet(
    BuildContext context,
    WidgetRef ref,
    DoctorQuery query,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return _FiltersSheet(query: query);
      },
    );
  }
}

class _ActiveFilters extends ConsumerWidget {
  const _ActiveFilters({required this.query});

  final DoctorQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final specialties = ref.watch(specialtiesProvider).value ?? const [];
    final specialty = specialties
        .where((item) => item.id == query.specialtyId)
        .map((item) => item.name)
        .firstOrNull;

    final labels = [
      ?specialty,
      'Сортировка: ${_sortLabel(query.sortBy)}',
      if (query.minRating != null)
        'Рейтинг от ${query.minRating!.toStringAsFixed(1)}',
    ];

    if (labels.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 38,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, index) => Chip(label: Text(labels[index])),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemCount: labels.length,
      ),
    );
  }
}

class _FiltersSheet extends ConsumerWidget {
  const _FiltersSheet({required this.query});

  final DoctorQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final specialtiesState = ref.watch(specialtiesProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              'Фильтры',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            specialtiesState.when(
              data: (specialties) => DropdownButtonFormField<String?>(
                initialValue: query.specialtyId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Специальность',
                  prefixIcon: Icon(Icons.medical_services_outlined),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Все специальности'),
                  ),
                  ...specialties.map(
                    (item) => DropdownMenuItem<String?>(
                      value: item.id,
                      child: Text(item.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  ref.read(doctorQueryProvider.notifier).state = query.copyWith(
                    page: 1,
                    specialtyId: value,
                    clearSpecialty: value == null,
                  );
                },
              ),
              error: (_, _) => const SizedBox.shrink(),
              loading: () => const LinearProgressIndicator(minHeight: 2),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'rating', label: Text('Рейтинг')),
                ButtonSegment(value: 'experience', label: Text('Опыт')),
                ButtonSegment(value: 'price', label: Text('Цена')),
              ],
              selected: {query.sortBy},
              onSelectionChanged: (value) {
                ref.read(doctorQueryProvider.notifier).state = query.copyWith(
                  page: 1,
                  sortBy: value.first,
                );
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('По возрастанию'),
              value: query.sortOrder == 'asc',
              onChanged: (value) {
                ref.read(doctorQueryProvider.notifier).state = query.copyWith(
                  page: 1,
                  sortOrder: value ? 'asc' : 'desc',
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              query.minRating == null
                  ? 'Любой рейтинг'
                  : 'Рейтинг от ${query.minRating!.toStringAsFixed(1)}',
            ),
            Slider(
              value: query.minRating ?? 0,
              min: 0,
              max: 5,
              divisions: 10,
              onChanged: (value) {
                ref.read(doctorQueryProvider.notifier).state = query.copyWith(
                  page: 1,
                  minRating: value == 0 ? null : value,
                  clearMinRating: value == 0,
                );
              },
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.check),
              label: const Text('Применить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveDoctorList extends StatelessWidget {
  const _ResponsiveDoctorList({required this.doctors, this.footer});

  final List<Doctor> doctors;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 700) {
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.8,
            ),
            itemCount: doctors.length,
            itemBuilder: (_, index) => _DoctorCard(doctor: doctors[index]),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemBuilder: (context, index) {
            if (footer != null && index == doctors.length) return footer!;
            return _DoctorCard(doctor: doctors[index]);
          },
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemCount: doctors.length + (footer == null ? 0 : 1),
        );
      },
    );
  }
}

class _DoctorCard extends ConsumerWidget {
  const _DoctorCard({required this.doctor});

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
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DoctorDetailScreen(doctorId: doctor.id),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoctorAvatar(url: doctor.avatar, size: 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(specialty ?? 'Специальность'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _InfoChip(
                          icon: Icons.star_rounded,
                          label:
                              '${doctor.rating} (${doctor.reviewCount} отзывов)',
                        ),
                        _InfoChip(
                          icon: Icons.work_outline,
                          label: '${doctor.experience} лет',
                        ),
                        _InfoChip(
                          icon: Icons.payments_outlined,
                          label: '${formatMoney(doctor.price)} ₸',
                        ),
                      ],
                    ),
                    if (doctor.todaySlots.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Сегодня: ${doctor.todaySlots.take(3).map((slot) => formatTimeRange(slot.startTime, slot.endTime)).join(', ')}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
                  color: isFavorite
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _FavoritesView extends ConsumerWidget {
  const _FavoritesView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoriteIdsProvider).value ?? const <String>{};
    final doctorsState = ref.watch(allDoctorsProvider);

    return doctorsState.when(
      data: (doctors) {
        final favoriteDoctors = doctors
            .where((doctor) => favorites.contains(doctor.id))
            .toList();
        if (favoriteDoctors.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Добавьте врача в избранное через сердечко на карточке.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return _ResponsiveDoctorList(doctors: favoriteDoctors);
      },
      error: (error, _) => ErrorStateView(
        message: error.toString(),
        onRetry: () => ref.invalidate(allDoctorsProvider),
      ),
      loading: () => const DoctorsSkeletonList(),
    );
  }
}

class _AppointmentsView extends ConsumerWidget {
  const _AppointmentsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointmentsState = ref.watch(appointmentRecordsProvider);

    return appointmentsState.when(
      data: (appointments) {
        if (appointments.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'После успешной записи консультация появится здесь.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemBuilder: (_, index) {
            final appointment = appointments[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: Text(appointment.doctorName),
                subtitle: Text(
                  '${formatDate(appointment.startTime)} ${formatTimeRange(appointment.startTime, appointment.endTime)}\n${appointment.complaints}',
                ),
                isThreeLine: true,
              ),
            );
          },
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemCount: appointments.length,
        );
      },
      error: (error, _) => ErrorStateView(
        message: error.toString(),
        onRetry: () => ref.invalidate(appointmentRecordsProvider),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
    );
  }
}

class _Pagination extends ConsumerWidget {
  const _Pagination({required this.page});

  final Pagination page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(doctorQueryProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Предыдущая страница',
          onPressed: page.page <= 1
              ? null
              : () => ref.read(doctorQueryProvider.notifier).state = query
                    .copyWith(page: page.page - 1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text('${page.page} / ${page.pages}'),
        IconButton(
          tooltip: 'Следующая страница',
          onPressed: !page.hasNext
              ? null
              : () => ref.read(doctorQueryProvider.notifier).state = query
                    .copyWith(page: page.page + 1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

String _sortLabel(String sortBy) {
  return switch (sortBy) {
    'experience' => 'опыт',
    'name' => 'имя',
    'price' => 'цена',
    _ => 'рейтинг',
  };
}
