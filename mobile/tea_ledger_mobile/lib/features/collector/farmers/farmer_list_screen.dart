import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'farmer_controller.dart';
import 'farmer_model.dart';

class FarmerListScreen extends ConsumerStatefulWidget {
  const FarmerListScreen({super.key});

  @override
  ConsumerState<FarmerListScreen> createState() => _FarmerListScreenState();
}

class _FarmerListScreenState extends ConsumerState<FarmerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        ref.read(farmerControllerProvider).loadFarmers();
      }
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();

    _searchTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        ref.read(farmerControllerProvider).searchFarmers(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(farmerControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        title: const Text(
          'My Farmers',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF17231A),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: controller.isLoading
                ? null
                : () => controller.loadFarmers(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(controller),
          _buildSearch(),
          _buildFilters(controller),
          Expanded(child: _buildList(controller)),
        ],
      ),
    );
  }

  Widget _buildHeader(FarmerController controller) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2E8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E8D7)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 23,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.people_outline,
              color: Color(0xFF28683A),
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assigned farmers',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17231A),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${controller.totalCount} farmers assigned to you',
                  style: const TextStyle(
                    color: Color(0xFF596B5C),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${controller.totalCount}',
            style: const TextStyle(
              color: Color(0xFF28683A),
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search name, farmer code or phone',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF758075)),
          suffixIcon: IconButton(
            onPressed: () {
              _searchTimer?.cancel();
              _searchController.clear();
              ref.read(farmerControllerProvider).searchFarmers('');
            },
            icon: const Icon(Icons.close),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E8E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E8E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF28683A)),
          ),
        ),
      ),
    );
  }

  Widget _buildFilters(FarmerController controller) {
    final filters = <String, bool?>{
      'All': null,
      'Active': true,
      'Inactive': false,
    };

    return SizedBox(
      height: 58,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        scrollDirection: Axis.horizontal,
        children: filters.entries.map((entry) {
          final selected = controller.isActive == entry.value;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.key),
              selected: selected,
              onSelected: (_) => ref
                  .read(farmerControllerProvider)
                  .filterByStatus(entry.value),
              selectedColor: const Color(0xFFDCEBDD),
              labelStyle: TextStyle(
                color: selected
                    ? const Color(0xFF28683A)
                    : const Color(0xFF596B5C),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList(FarmerController controller) {
    if (controller.isLoading && controller.farmers.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF28683A)),
      );
    }

    if (controller.errorMessage != null && controller.farmers.isEmpty) {
      return _buildError(controller);
    }

    if (controller.farmers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(30),
        children: const [
          SizedBox(height: 70),
          Icon(Icons.people_outline, size: 52, color: Color(0xFF91A091)),
          SizedBox(height: 12),
          Text(
            'No farmers found',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF17231A),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Assigned farmers will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF758075)),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.loadFarmers(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount:
            controller.farmers.length +
            (controller.isLoadingMore ? 1 : 0) +
            (controller.page < controller.totalPages ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < controller.farmers.length) {
            return _buildFarmerCard(controller.farmers[index]);
          }

          if (controller.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: OutlinedButton(
                onPressed: controller.loadMore,
                child: const Text('Load more farmers'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(FarmerController controller) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 70),
        const Icon(
          Icons.cloud_off_outlined,
          size: 48,
          color: Color(0xFFB42318),
        ),
        const SizedBox(height: 12),
        Text(
          controller.errorMessage ?? 'Unable to load farmers.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            onPressed: () => controller.loadFarmers(),
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ),
      ],
    );
  }

  Widget _buildFarmerCard(Farmer farmer) {
    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE8EDE8)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/collector/farmers/${farmer.farmerId}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFFE8F2E8),
                child: Text(
                  farmer.fullName.isEmpty
                      ? '?'
                      : farmer.fullName[0].toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF28683A),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farmer.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF17231A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      farmer.farmerCode,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF758075),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      farmer.phoneNumber,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF596B5C),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _statusBadge(farmer.isActive),
                  const SizedBox(height: 8),
                  const Icon(Icons.chevron_right, color: Color(0xFF899389)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE8F5E9) : const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'Active' : 'Inactive',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: active ? const Color(0xFF28683A) : const Color(0xFFB42318),
        ),
      ),
    );
  }
}
