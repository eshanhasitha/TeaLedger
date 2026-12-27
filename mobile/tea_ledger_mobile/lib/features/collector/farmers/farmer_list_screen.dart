import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'farmer_controller.dart';
import 'farmer_model.dart';

class FarmerListScreen extends ConsumerStatefulWidget {
  const FarmerListScreen({super.key});

  @override
  ConsumerState<FarmerListScreen> createState() =>
      _FarmerListScreenState();
}

class _FarmerListScreenState
    extends ConsumerState<FarmerListScreen> {
  static const _navy = Color(0xFF193358);
  static const _background = Color(0xFFF5F7FA);
  static const _secondary = Color(0xFF64748B);
  static const _border = Color(0xFFE1E5EB);
  static const _filterBackground = Color(0xFFEDF0F4);

  final _searchController = TextEditingController();

  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (!mounted) return;

      final controller =
          ref.read(farmerControllerProvider);

      _searchController.text = controller.search;

      controller.loadFarmers();
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();

    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});

    _searchTimer?.cancel();

    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () {
        if (!mounted) return;

        ref
            .read(farmerControllerProvider)
            .searchFarmers(value);
      },
    );
  }

  void _clearSearch() {
    _searchTimer?.cancel();

    _searchController.clear();

    setState(() {});

    ref
        .read(farmerControllerProvider)
        .searchFarmers('');
  }

  Future<void> _refresh() async {
    _searchTimer?.cancel();

    await ref
        .read(farmerControllerProvider)
        .searchFarmers(_searchController.text);
  }

  String _initials(String fullName) {
    final names = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((name) => name.isNotEmpty)
        .toList();

    if (names.isEmpty) return 'F';

    if (names.length == 1) {
      return String.fromCharCode(
        names.first.runes.first,
      ).toUpperCase();
    }

    return (
      String.fromCharCode(names.first.runes.first) +
      String.fromCharCode(names.last.runes.first)
    ).toUpperCase();
  }

  String _farmerCode(String code) {
    if (code.trim().isEmpty) return '—';

    return code.startsWith('#') ? code : '#$code';
  }

  String _formatPhone(String phone) {
    final digits = phone.replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (digits.length == 10 &&
        digits.startsWith('0')) {
      return '${digits.substring(0, 3)} '
          '${digits.substring(3, 6)} '
          '${digits.substring(6)}';
    }

    return phone.isEmpty ? '—' : phone;
  }

  Future<void> _openFarmer(Farmer farmer) async {
    await context.push(
      '/collector/farmers/${farmer.farmerId}',
    );

    if (mounted) {
      await _refresh();
    }
  }

  Future<void> _addFarmer() async {
    final created = await context.push<bool>(
      '/collector/farmers/add',
    );

    if (!mounted || created != true) return;

    _searchTimer?.cancel();
    _searchController.clear();

    setState(() {});

    final controller =
        ref.read(farmerControllerProvider);

    await controller.searchFarmers('');
    await controller.filterByStatus(null);
  }

  @override
  Widget build(BuildContext context) {
    final controller =
        ref.watch(farmerControllerProvider);

    return ColoredBox(
      color: _background,

      child: RefreshIndicator(
        color: _navy,
        onRefresh: _refresh,

        child: CustomScrollView(
          physics:
              const AlwaysScrollableScrollPhysics(),

          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                16, 14, 16, 0,
              ),

              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildSearch(),

                    const SizedBox(height: 12),

                    _buildFilters(controller),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            if (controller.isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 70,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _navy,
                    ),
                  ),
                ),
              )
            else if (
              controller.errorMessage != null &&
              controller.farmers.isEmpty
            )
              SliverToBoxAdapter(
                child: _buildError(controller),
              )
            else if (controller.farmers.isEmpty)
              SliverToBoxAdapter(
                child: _buildEmptyState(),
              )
            else
              SliverPadding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 16,
                ),

                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final farmer =
                          controller.farmers[index];

                      return _buildFarmerCard(farmer);
                    },

                    childCount:
                        controller.farmers.length,
                  ),
                ),
              ),

            if (!controller.isLoading &&
                controller.farmers.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildPagination(controller),
              ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                16, 0, 16, 24,
              ),

              sliver: SliverToBoxAdapter(
                child: _buildAddButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return SizedBox(
      height: 46,

      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,

        textInputAction: TextInputAction.search,

        onSubmitted: (_) => _refresh(),

        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFF17212C),
        ),

        decoration: InputDecoration(
          hintText: 'Search by name, ID or phone',

          hintStyle: const TextStyle(
            color: Color(0xFF89919C),
            fontSize: 13,
          ),

          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 20,
            color: Color(0xFF89919C),
          ),

          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: _secondary,
                  ),
                ),

          filled: true,
          fillColor: Colors.white,

          contentPadding:
              const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),

          border: _searchBorder(_border),
          enabledBorder: _searchBorder(_border),
          focusedBorder: _searchBorder(_navy),
        ),
      ),
    );
  }

  OutlineInputBorder _searchBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),

      borderSide: BorderSide(color: color),
    );
  }

  Widget _buildFilters(
    FarmerController controller,
  ) {
    return Container(
      height: 36,

      padding: const EdgeInsets.all(3),

      decoration: BoxDecoration(
        color: _filterBackground,
        borderRadius: BorderRadius.circular(10),
      ),

      child: Row(
        children: [
          _filterTab(
            label: 'All',
            value: null,
            controller: controller,
          ),

          _filterTab(
            label: 'Active',
            value: true,
            controller: controller,
          ),

          _filterTab(
            label: 'Inactive',
            value: false,
            controller: controller,
          ),
        ],
      ),
    );
  }

  Widget _filterTab({
    required String label,
    required bool? value,
    required FarmerController controller,
  }) {
    final selected = controller.isActive == value;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,

        child: Material(
          color: selected
              ? Colors.white
              : Colors.transparent,

          borderRadius: BorderRadius.circular(8),

          child: InkWell(
            borderRadius: BorderRadius.circular(8),

            onTap: () {
              controller.filterByStatus(value);
            },

            child: Center(
              child: Text(
                label,

                style: TextStyle(
                  color: selected
                      ? _navy
                      : _secondary,

                  fontSize: 12,

                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmerCard(Farmer farmer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: _border),
      ),

      child: Material(
        color: Colors.transparent,

        borderRadius: BorderRadius.circular(12),

        child: InkWell(
          borderRadius: BorderRadius.circular(12),

          onTap: () => _openFarmer(farmer),

          child: Container(
            constraints: const BoxConstraints(
              minHeight: 64,
            ),

            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),

            child: Row(
              children: [
                _buildAvatar(farmer),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Text(
                        farmer.fullName.isEmpty
                            ? 'Farmer'
                            : farmer.fullName,

                        maxLines: 1,

                        overflow:
                            TextOverflow.ellipsis,

                        style: const TextStyle(
                          color: Color(0xFF17212C),
                          fontSize: 14,
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        '${_farmerCode(farmer.farmerCode)}'
                        ' · '
                        '${_formatPhone(farmer.phoneNumber)}',

                        maxLines: 2,

                        overflow:
                            TextOverflow.ellipsis,

                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                _buildStatusBadge(farmer.isActive),

                const SizedBox(width: 8),

                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF89919C),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(Farmer farmer) {
    return CircleAvatar(
      radius: 20,

      backgroundColor: farmer.isActive
          ? const Color(0xFFD8E4FC)
          : const Color(0xFFEDF0F4),

      child: Text(
        _initials(farmer.fullName),

        style: TextStyle(
          color: farmer.isActive
              ? _navy
              : _secondary,

          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 3,
      ),

      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFDCF2E7)
            : const Color(0xFFEDF0F4),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        active ? 'Active' : 'Inactive',

        style: TextStyle(
          color: active
              ? const Color(0xFF19764C)
              : const Color(0xFF64748B),

          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: ElevatedButton.icon(
        onPressed: _addFarmer,

        icon: const Icon(
          Icons.add_rounded,
          size: 21,
        ),

        label: const Text(
          'Add farmer',

          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,

          elevation: 0,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildPagination(
    FarmerController controller,
  ) {
    if (controller.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),

        child: Center(
          child: CircularProgressIndicator(
            color: _navy,
          ),
        ),
      );
    }

    if (controller.page >= controller.totalPages &&
        controller.errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16, 0, 16, 12,
      ),

      child: Column(
        children: [
          if (controller.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(
                bottom: 8,
              ),

              child: Text(
                controller.errorMessage!,

                style: const TextStyle(
                  color: Color(0xFFB42318),
                  fontSize: 12,
                ),
              ),
            ),

          if (controller.page < controller.totalPages)
            OutlinedButton(
              onPressed: controller.loadMore,

              style: OutlinedButton.styleFrom(
                foregroundColor: _navy,
              ),

              child: const Text(
                'Load more farmers',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(
        24, 48, 24, 40,
      ),

      child: Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 48,
            color: Color(0xFF94A3B8),
          ),

          SizedBox(height: 12),

          Text(
            'No farmers found',

            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          SizedBox(height: 6),

          Text(
            'Try another search or filter, '
            'or add a farmer.',

            textAlign: TextAlign.center,

            style: TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(
    FarmerController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        24, 40, 24, 32,
      ),

      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: _secondary,
          ),

          const SizedBox(height: 12),

          const Text(
            'Unable to load farmers',

            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            controller.errorMessage ??
                'Check your internet connection.',

            textAlign: TextAlign.center,

            style: const TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: _refresh,

            icon: const Icon(Icons.refresh),

            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
