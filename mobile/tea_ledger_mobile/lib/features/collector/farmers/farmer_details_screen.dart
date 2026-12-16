import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'farmer_controller.dart';
import 'farmer_model.dart';

class FarmerDetailsScreen extends ConsumerStatefulWidget {
  const FarmerDetailsScreen({required this.farmerId, super.key});

  final String farmerId;

  @override
  ConsumerState<FarmerDetailsScreen> createState() =>
      _FarmerDetailsScreenState();
}

class _FarmerDetailsScreenState extends ConsumerState<FarmerDetailsScreen> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        ref.read(farmerControllerProvider).loadFarmerDetails(widget.farmerId);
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
          'Farmer Details',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF17231A),
        elevation: 0,
      ),
      body: _buildBody(controller),
    );
  }

  Widget _buildBody(FarmerController controller) {
    if (controller.isLoadingDetails) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF28683A)),
      );
    }

    if (controller.detailsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Color(0xFFB42318),
              ),
              const SizedBox(height: 12),
              Text(controller.detailsError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => controller.loadFarmerDetails(widget.farmerId),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final farmer = controller.selectedFarmer;

    if (farmer == null) {
      return const Center(child: Text('Farmer details not available.'));
    }

    return RefreshIndicator(
      onRefresh: () => controller.loadFarmerDetails(widget.farmerId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _profileCard(farmer),
          const SizedBox(height: 16),
          _sectionTitle('Personal information'),
          _informationCard([
            _infoRow('Full name', farmer.fullName),
            _infoRow('Phone number', farmer.phoneNumber),
            _infoRow('Farmer code', farmer.farmerCode),
            _infoRow('Address', farmer.address),
          ]),
          const SizedBox(height: 16),
          _sectionTitle('Farm information'),
          _informationCard([
            _infoRow(
              'Farm size',
              '${farmer.farmSizeHectares.toStringAsFixed(2)} hectares',
            ),
            _infoRow('Account status', farmer.isActive ? 'Active' : 'Inactive'),
          ]),
          const SizedBox(height: 16),
          _sectionTitle('Account information'),
          _informationCard([
            _infoRow('Farmer ID', farmer.farmerId),
            _infoRow('User ID', farmer.userId),
            _infoRow('Registered date', _formatDate(farmer.createdAt)),
            if (farmer.updatedAt != null)
              _infoRow('Last updated', _formatDate(farmer.updatedAt!)),
          ]),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _profileCard(Farmer farmer) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2E8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white,
            child: Text(
              farmer.fullName.isEmpty ? '?' : farmer.fullName[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w900,
                color: Color(0xFF28683A),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            farmer.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF17231A),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            farmer.farmerCode,
            style: const TextStyle(color: Color(0xFF596B5C), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              farmer.isActive ? 'Active Farmer' : 'Inactive Farmer',
              style: TextStyle(
                color: farmer.isActive
                    ? const Color(0xFF28683A)
                    : const Color(0xFFB42318),
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Color(0xFF17231A),
        ),
      ),
    );
  }

  Widget _informationCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF758075)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF17231A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }
}
