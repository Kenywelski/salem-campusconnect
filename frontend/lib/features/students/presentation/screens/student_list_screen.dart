import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/responsive_layout.dart';
import '../../domain/entities/student.dart';
import '../providers/student_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_shimmer.dart';

class StudentListScreen extends ConsumerStatefulWidget {
  const StudentListScreen({super.key});

  @override
  ConsumerState<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends ConsumerState<StudentListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadNextPageWhenNearEnd);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(studentListProvider.notifier).fetchStudents();
      }
    });
  }

  void _loadNextPageWhenNearEnd() {
    if (!_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter < 240) {
      unawaited(ref.read(studentListProvider.notifier).loadMore());
    }
  }

  void _onSearchChanged(String value) {
    ref.read(studentSearchProvider.notifier).state = value;
    if (mounted) {
      setState(() {});
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        unawaited(
          ref
              .read(studentListProvider.notifier)
              .fetchStudents(
                search: value.trim().isEmpty ? null : value.trim(),
              ),
        );
      }
    });
  }

  Future<void> _confirmDelete(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text('Remove ${student.name} from the student list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    try {
      await ref.read(studentListProvider.notifier).deleteStudent(student.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Student deleted.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not delete student: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentListProvider);
    final pad = pageHorizontalPadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            tooltip: 'Add student',
            onPressed: () => context.push('/students/new'),
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search name, email, course, or number',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear, size: 18),
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (state.isFromCache)
            MaterialBanner(
              content: const Text('Showing saved data. It may be out of date.'),
              leading: const Icon(Icons.cloud_off_outlined),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(
                        search: _searchController.text.trim().isEmpty
                            ? null
                            : _searchController.text.trim(),
                      ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(studentListProvider.notifier)
                  .fetchStudents(
                    search: _searchController.text.trim().isEmpty
                        ? null
                        : _searchController.text.trim(),
                  ),
              child: _buildList(state, pad),
            ),
          ),
          if (state.error != null && state.students.isNotEmpty)
            MaterialBanner(
              content: Text(state.error!),
              leading: const Icon(Icons.error_outline),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(studentListProvider.notifier)
                      .fetchStudents(
                        search: _searchController.text.trim().isEmpty
                            ? null
                            : _searchController.text.trim(),
                      ),
                  child: const Text('Retry'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildList(StudentListState state, double pad) {
    if (state.isLoading && state.students.isEmpty) {
      return const LoadingShimmer();
    }

    if (state.error != null && state.students.isEmpty) {
      return ListView(
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: EmptyState(
              icon: Icons.cloud_off,
              title: 'Could not load students',
              subtitle: state.error!,
              action: TextButton(
                onPressed: () =>
                    ref.read(studentListProvider.notifier).fetchStudents(),
                child: const Text('Retry'),
              ),
            ),
          ),
        ],
      );
    }

    if (state.students.isEmpty) {
      return ListView(
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 320,
            child: EmptyState(
              icon: Icons.school_outlined,
              title: 'No students yet',
              subtitle: 'Tap the add button to create the first student.',
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(pad, 6, pad, 16),
      itemCount: state.students.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.students.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final student = state.students[index];
        final initial = student.name.isNotEmpty
            ? student.name.substring(0, 1).toUpperCase()
            : '?';
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/students/${student.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(radius: 18, child: Text(initial)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${student.course} · Year ${student.yearLevel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        Text(
                          student.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete ${student.name}',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _confirmDelete(student),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 19,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_loadNextPageWhenNearEnd)
      ..dispose();
    super.dispose();
  }
}
