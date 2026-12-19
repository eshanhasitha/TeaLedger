import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_strings.dart';
import '../dashboard/farmer_dashboard_controller.dart';
import 'tea_ready_controller.dart';
import 'tea_ready_model.dart';
import 'request_submitted_args.dart';

class TeaReadyScreen extends ConsumerStatefulWidget {
  const TeaReadyScreen({super.key});

  @override
  ConsumerState<TeaReadyScreen> createState() => _TeaReadyScreenState();
}

class _TeaReadyScreenState extends ConsumerState<TeaReadyScreen> {
  static const navy = Color(0xFF193458);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE1E5E9);
  static const secondary = Color(0xFF737B85);
  static const dark = Color(0xFF20252A);

  static const presets = [10, 20, 30, 40, 50];

  final _formKey = GlobalKey<FormState>();

  final _bagsController = TextEditingController();
  final _quantityController = TextEditingController(text: '30');

  int _quantity = 30;

  bool _isSubmitting = false;

  String? _submissionError;

  @override
  void dispose() {
    _bagsController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _changeQuantity(int amount) {
    _setQuantity((_quantity + amount).clamp(1, 10000).toInt());
  }

  void _setQuantity(int quantity) {
    setState(() {
      _quantity = quantity;
      _quantityController.value = TextEditingValue(
        text: '$quantity',
        selection: TextSelection.collapsed(offset: '$quantity'.length),
      );
    });
  }

  void _openMyRequests() {
    context.push('/farmer/my-requests');
  }

  
Future<void> _submitRequest() async {
  if (_isSubmitting) return;

  FocusScope.of(context).unfocus();

  if (!_formKey.currentState!.validate()) {
    return;
  }

  final requests = ref
      .read(teaReadyRequestsProvider)
      .asData
      ?.value;

  final dashboard = ref
      .read(farmerDashboardProvider)
      .asData
      ?.value;

  if (requests == null ||
      dashboard == null ||
      !dashboard.isActive ||
      dashboard.collectorName == null ||
      hasActiveTeaReadyRequest(requests)) {
    return;
  }

  final bags = int.parse(
    _bagsController.text.trim(),
  );

  final repository = ref.read(
    teaReadyRepositoryProvider,
  );

  setState(() {
    _isSubmitting = true;
    _submissionError = null;
  });

  try {
    final submittedRequest =
        await repository.createRequest(
      estimatedQuantityKg: _quantity.toDouble(),
      numberOfBags: bags,
    );

    if (!mounted) return;

    ref.invalidate(teaReadyRequestsProvider);

    // Do not unexpectedly navigate if the Farmer
    // has already left the Tea Ready screen.
    if (GoRouterState.of(context).uri.path !=
        '/farmer/tea-ready') {
      return;
    }

    context.go(
      '/farmer/request-submitted',

      extra: RequestSubmittedArgs(
        request: submittedRequest,
        collectorName: dashboard.collectorName,
      ),
    );
  } catch (error) {
    if (!mounted) return;

    setState(() {
      _submissionError =
          repository.getErrorMessage(error);
    });

    // The request may have been saved even if
    // the network response was interrupted.
    ref.invalidate(teaReadyRequestsProvider);
  } finally {
    if (mounted) {
      setState(() {
        _isSubmitting = false;
      });
    }
  }
}


  Future<void> _refresh() async {
    try {
      await Future.wait([
        ref.refresh(teaReadyRequestsProvider.future),
        ref.refresh(farmerDashboardProvider.future),
      ]);
    } catch (_) {
      // Provider error states are displayed below.
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(teaReadyRequestsProvider);

    final dashboard = ref.watch(farmerDashboardProvider);

    final requestList = requests.asData?.value;

    final profile = dashboard.asData?.value;

    final todayRequest = requestList == null
        ? null
        : findTodaysRequest(requestList);

    final hasActiveRequest =
        requestList != null && hasActiveTeaReadyRequest(requestList);

    final collectorName = profile?.collectorName;

    final canSubmit =
        !requests.isLoading &&
        !requests.hasError &&
        !dashboard.isLoading &&
        !dashboard.hasError &&
        requestList != null &&
        profile?.isActive == true &&
        collectorName != null &&
        !hasActiveRequest &&
        !_isSubmitting;

    return ColoredBox(
      color: background,

      child: RefreshIndicator(
        color: navy,
        onRefresh: _refresh,

        child: Form(
          key: _formKey,

          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

            children: [
              _buildQuantityCard(canSubmit),

              const SizedBox(height: 12),

              _buildBagsField(canSubmit),

              const SizedBox(height: 12),

              _buildCollectorInfo(
                collectorName: collectorName,
                isLoading: dashboard.isLoading,
                hasError: dashboard.hasError,
              ),

              const SizedBox(height: 12),

              _buildNotifyButton(canSubmit),

              if (_submissionError != null) ...[
                const SizedBox(height: 10),

                Text(
                  _submissionError!,
                  style: const TextStyle(
                    color: Color(0xFFB42318),
                    fontSize: 12,
                  ),
                ),
              ],

              const SizedBox(height: 12),

              if (requests.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: navy),
                  ),
                )
              else if (requests.hasError)
                _buildErrorCard('Unable to load your requests.')
              else
                _buildTodayCard(todayRequest, hasActiveRequest),

              const SizedBox(height: 12),
              _buildMyRequestsButton(),

              if (dashboard.hasError) ...[
                const SizedBox(height: 12),

                _buildErrorCard('Unable to load collector information.'),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityCard(bool enabled) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Estimated quantity',

            style: TextStyle(
              fontSize: 13,
              color: secondary,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              _quantityButton(
                icon: Icons.remove,
                filled: false,

                onPressed: enabled && _quantity > 1
                    ? () => _changeQuantity(-1)
                    : null,
              ),

              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: TextFormField(
                    controller: _quantityController,
                    enabled: enabled,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(
                      color: navy,
                      fontSize: 48,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      suffixText: 'kg',
                      suffixStyle: TextStyle(fontSize: 17, color: secondary),
                      contentPadding: EdgeInsets.zero,
                    ),
                    validator: (value) {
                      final quantity = int.tryParse(value?.trim() ?? '');
                      if (quantity == null ||
                          quantity < 1 ||
                          quantity > 10000) {
                        return 'Enter 1–10,000 kg';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      final quantity = int.tryParse(value);
                      if (quantity != null &&
                          quantity >= 1 &&
                          quantity <= 10000) {
                        setState(() {
                          _quantity = quantity;
                        });
                      }
                    },
                  ),
                ),
              ),

              _quantityButton(
                icon: Icons.add,
                filled: true,

                onPressed: enabled && _quantity < 10000
                    ? () => _changeQuantity(1)
                    : null,
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              for (final preset in presets)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),

                    child: _presetButton(preset, enabled),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required bool filled,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 48,
      height: 48,

      child: IconButton(
        onPressed: onPressed,

        style: IconButton.styleFrom(
          backgroundColor: filled ? navy : const Color(0xFFF0F2F5),

          foregroundColor: filled ? Colors.white : navy,

          disabledBackgroundColor: const Color(0xFFE9ECF0),
        ),

        icon: Icon(icon, size: 23),
      ),
    );
  }

  Widget _presetButton(int quantity, bool enabled) {
    final selected = _quantity == quantity;

    return Material(
      color: selected ? navy : const Color(0xFFF0F2F5),

      borderRadius: BorderRadius.circular(20),

      child: InkWell(
        borderRadius: BorderRadius.circular(20),

        onTap: enabled ? () => _setQuantity(quantity) : null,

        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),

          child: FittedBox(
            fit: BoxFit.scaleDown,

            child: Text(
              '$quantity kg',
              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 12,

                color: selected ? Colors.white : secondary,

                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBagsField(bool enabled) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Number of bags',

          style: TextStyle(fontSize: 12, color: secondary),
        ),

        const SizedBox(height: 6),

        TextFormField(
          controller: _bagsController,
          enabled: enabled,

          keyboardType: TextInputType.number,

          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],

          style: const TextStyle(color: dark, fontSize: 15),

          decoration: InputDecoration(
            hintText: 'Enter number of bags',
            suffixText: 'BAGS',

            suffixStyle: const TextStyle(
              color: secondary,
              fontSize: 11,
              letterSpacing: 0.5,
            ),

            filled: true,
            fillColor: Colors.white,

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),

            border: _inputBorder(border),
            enabledBorder: _inputBorder(border),
            disabledBorder: _inputBorder(border),
            focusedBorder: _inputBorder(navy),
          ),

          validator: (value) {
            final bags = int.tryParse(value?.trim() ?? '');

            if (bags == null || bags < 1 || bags > 1000) {
              return 'Enter between 1 and 1000 bags.';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCollectorInfo({
    required String? collectorName,
    required bool isLoading,
    required bool hasError,
  }) {
    final String message;

    if (isLoading) {
      message = 'Loading your collector information...';
    } else if (hasError) {
      message = 'Collector information is unavailable.';
    } else if (collectorName == null) {
      message = 'No collector is assigned to your account.';
    } else {
      message =
          'Your collector $collectorName will be '
          'notified about your collection request.';
    }

    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF9),
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          const Icon(Icons.notifications_none_rounded, color: navy, size: 22),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              message,

              style: const TextStyle(color: navy, fontSize: 13, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifyButton(bool enabled) {
    return SizedBox(
      width: double.infinity,
      height: 48,

      child: ElevatedButton.icon(
        onPressed: enabled ? _submitRequest : null,

        icon: _isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,

                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check, size: 20),

        label: Text(
          _isSubmitting ? 'Submitting...' : 'Notify collector',

          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),

        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,

          disabledBackgroundColor: const Color(0xFF98A6B8),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildMyRequestsButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _openMyRequests,
        icon: const Icon(Icons.assignment_outlined, size: 20),
        label: Text(
          AppStrings.of(context, 'View my requests'),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: Colors.white,
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildTodayCard(TeaReadyRequest? request, bool hasActiveRequest) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Today's request",

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: dark,
                  ),
                ),
              ),

              _statusBadge(request?.status),
            ],
          ),

          const SizedBox(height: 10),

          if (request == null)
            Text(
              hasActiveRequest
                  ? 'An earlier request is still active. '
                        'Wait until it is completed.'
                  : 'After you send it, the request '
                        'status will appear here.',

              style: const TextStyle(
                color: secondary,
                fontSize: 12,
                height: 1.3,
              ),
            )
          else ...[
            _detailRow(
              'Estimated quantity',

              '${request.estimatedQuantityKg.toStringAsFixed(1)} kg',
            ),

            const SizedBox(height: 8),

            _detailRow(
              'Number of bags',

              request.numberOfBags?.toString() ?? '—',
            ),

            const SizedBox(height: 8),

            _detailRow('Status', request.status.displayName),

            if (request.collectorNote != null &&
                request.collectorNote!.isNotEmpty) ...[
              const Divider(height: 24),

              Text(
                'Collector note: '
                '${request.collectorNote}',

                style: const TextStyle(fontSize: 12, color: secondary),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(CollectionRequestStatus? status) {
    final Color color;
    final Color fill;

    switch (status) {
      case null:
      case CollectionRequestStatus.pending:
        color = const Color(0xFFA66A13);
        fill = const Color(0xFFFFF3DB);

      case CollectionRequestStatus.accepted:
      case CollectionRequestStatus.collected:
        color = const Color(0xFF19764C);
        fill = const Color(0xFFDDF3E7);

      case CollectionRequestStatus.rejected:
      case CollectionRequestStatus.cancelled:
      case CollectionRequestStatus.notCollected:
        color = const Color(0xFFB42318);
        fill = const Color(0xFFFEE4E2);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),

      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        status?.displayName ?? 'Not sent yet',

        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,

            style: const TextStyle(fontSize: 12, color: secondary),
          ),
        ),

        Text(
          value,

          style: const TextStyle(
            fontSize: 13,
            color: navy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),

      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: border),
    );
  }
}
