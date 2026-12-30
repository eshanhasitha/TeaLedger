import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'collector_loan_controller.dart';
import 'collector_loan_model.dart';

import 'add_deduction_screen.dart';
import 'add_loan_screen.dart';
import 'collector_deduction_model.dart';
import 'collector_deduction_repository.dart';
import 'record_installment_screen.dart';

import 'finance_widgets.dart';

final financeMonthlyDeductionsProvider = FutureProvider.autoDispose
    .family<List<CollectorDeduction>, String>((ref, farmerId) async {
      final repository = ref.watch(collectorDeductionRepositoryProvider);

      return repository.getDeductions(
        farmerId: farmerId,
        month: DateTime.now().toUtc(),
      );
    });

// Finance tab body. The collector shell already provides the header and
// bottom navigation, so this screen must not add its own Scaffold.
class CollectorFinanceScreen extends ConsumerStatefulWidget {
  const CollectorFinanceScreen({super.key});

  @override
  ConsumerState<CollectorFinanceScreen> createState() =>
      _CollectorFinanceScreenState();
}

class _CollectorFinanceScreenState
    extends ConsumerState<CollectorFinanceScreen> {
  bool _openingForm = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(collectorLoanControllerProvider).initialize();
    });
  }

  String _installments(int count) =>
      count == 1 ? '1 installment' : '$count installments';

  Future<void> _openAddLoan() async {
    if (_openingForm) return;

    final controller = ref.read(collectorLoanControllerProvider);

    final farmer = controller.selectedFarmer;

    if (farmer == null || !farmer.isActive) {
      return;
    }

    _openingForm = true;

    try {
      final created = await Navigator.of(context, rootNavigator: true)
          .push<bool>(
            MaterialPageRoute(builder: (_) => AddLoanScreen(farmer: farmer)),
          );

      if (!mounted) return;

      if (created == true) {
        await controller.loadLoans();
      }
    } finally {
      _openingForm = false;
    }
  }

  Future<void> _openAddDeduction() async {
    if (_openingForm) return;

    final controller = ref.read(collectorLoanControllerProvider);
    final farmer = controller.selectedFarmer;

    if (farmer == null || !farmer.isActive) {
      return;
    }

    _openingForm = true;

    try {
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(
          builder: (_) => AddDeductionScreen(
            farmer: farmer,
            farmers: controller.farmers.toList(),
          ),
        ),
      );

      if (!mounted) return;

      // Always refresh when returning, including when the system back button was used.
      ref.invalidate(financeMonthlyDeductionsProvider);
    } finally {
      _openingForm = false;
    }
  }

  Future<void> _openRepayment(CollectorLoan loan) async {
    if (_openingForm || !loan.canRepay) return;

    _openingForm = true;

    try {
      final recorded = await Navigator.of(context, rootNavigator: true)
          .push<bool>(
            MaterialPageRoute(
              builder: (_) => RecordInstallmentScreen(loan: loan),
            ),
          );

      if (!mounted) return;

      if (recorded == true) {
        await ref.read(collectorLoanControllerProvider).loadLoans();
      }
    } finally {
      _openingForm = false;
    }
  }

  Future<void> _selectRepaymentLoan(List<CollectorLoan> loans) async {
    final activeLoans = loans.where((loan) => loan.canRepay).toList();

    if (activeLoans.isEmpty) return;

    if (activeLoans.length == 1) {
      await _openRepayment(activeLoans.first);
      return;
    }

    final selected = await showModalBottomSheet<CollectorLoan>(
      context: context,

      useRootNavigator: true,

      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,

            padding: const EdgeInsets.all(16),

            children: [
              const Text(
                'Select loan',

                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: financeNavy,
                ),
              ),

              const SizedBox(height: 12),

              ...activeLoans.map(
                (loan) => ListTile(
                  title: Text('Loan · ${financeDate(loan.issuedAt)}'),

                  subtitle: Text(
                    'Outstanding: '
                    '${financeMoney(loan.outstandingBalance)}',
                  ),

                  trailing: const Icon(Icons.chevron_right),

                  onTap: () {
                    Navigator.of(sheetContext).pop(loan);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || selected == null) return;

    await _openRepayment(selected);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(collectorLoanControllerProvider);

    final farmer = controller.selectedFarmer;

    final canRepay = controller.loans.any((loan) => loan.canRepay);

    return ColoredBox(
      color: financeBackground,

      child: RefreshIndicator(
        color: financeNavy,

        onRefresh: () async {
          await controller.initialize();

          if (!mounted) return;

          final farmer = controller.selectedFarmer;

          if (farmer != null) {
            await ref
                .refresh(
                  financeMonthlyDeductionsProvider(farmer.farmerId).future,
                )
                .then<void>(
                  (_) {},
                  onError: (Object error, StackTrace stack) {
                    // The provider exposes the error in the UI.
                  },
                );
          }
        },

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),

          children: [
            if (controller.loadingFarmers)
              const Padding(
                padding: EdgeInsets.all(32),

                child: Center(
                  child: CircularProgressIndicator(color: financeNavy),
                ),
              )
            else if (controller.farmers.isNotEmpty)
              _buildFarmerSelector(controller),

            if (controller.error != null) ...[
              const SizedBox(height: 12),

              FinanceInformation(message: controller.error!, error: true),

              TextButton(
                onPressed: controller.initialize,

                child: const Text('Retry'),
              ),
            ],

            if (!controller.loadingFarmers &&
                controller.error == null &&
                farmer == null)
              const FinanceCard(child: Text('No assigned farmers available.')),

            if (farmer != null) ...[
              const SizedBox(height: 12),

              if (controller.loadingLoans)
                const Padding(
                  padding: EdgeInsets.all(32),

                  child: Center(
                    child: CircularProgressIndicator(color: financeNavy),
                  ),
                )
              else if (controller.error == null && controller.loans.isEmpty)
                _buildEmptyLoans()
              else
                ...controller.loans.map(
                  (loan) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),

                    child: _buildLoanCard(loan),
                  ),
                ),

              const SizedBox(height: 12),

              FinancePrimaryButton(
                label: 'Add loan or advance',

                icon: Icons.add_rounded,

                onPressed:
                    controller.isLoading ||
                        controller.error != null ||
                        !farmer.isActive
                    ? null
                    : _openAddLoan,
              ),

              const SizedBox(height: 12),

              SizedBox(
                height: 48,

                child: OutlinedButton.icon(
                  onPressed:
                      controller.isLoading ||
                          controller.error != null ||
                          !canRepay
                      ? null
                      : () => _selectRepaymentLoan(controller.loans),

                  icon: const Icon(Icons.check_rounded, size: 20),

                  label: const Text(
                    'Record installment',

                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),

                  style: OutlinedButton.styleFrom(
                    foregroundColor: financeNavy,

                    backgroundColor: Colors.white,

                    side: const BorderSide(color: financeBorder),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              FinancePrimaryButton(
                label: 'Add deduction',
                icon: Icons.add_rounded,
                onPressed:
                    controller.isLoading ||
                        controller.error != null ||
                        !farmer.isActive
                    ? null
                    : _openAddDeduction,
              ),

              const SizedBox(height: 12),

              _buildMonthlyDeductions(farmer.farmerId),

              if (!farmer.isActive) ...[
                const SizedBox(height: 12),

                const FinanceInformation(
                  message:
                      'This farmer is inactive. '
                      'New loans cannot be issued.',
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFarmerSelector(CollectorLoanController controller) {
    return FinanceCard(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: controller.selectedFarmer?.farmerId,

          isExpanded: true,

          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,

            color: financeSecondary,
          ),

          items: controller.farmers.map((farmer) {
            return DropdownMenuItem<String>(
              value: farmer.farmerId,

              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,

                    backgroundColor: const Color(0xFFD8E4FC),

                    child: Text(
                      financeInitials(farmer.fullName),

                      style: const TextStyle(color: financeNavy, fontSize: 14),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          farmer.fullName,

                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(
                            fontSize: 15,

                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        Text(
                          '#${farmer.farmerCode}',

                          style: const TextStyle(
                            fontSize: 12,

                            color: financeSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),

          onChanged: (value) {
            if (value != null) {
              controller.selectFarmer(value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildMonthlyDeductions(String farmerId) {
    final state = ref.watch(financeMonthlyDeductionsProvider(farmerId));

    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deductions · This month',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          state.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(color: financeNavy),
              ),
            ),
            error: (error, stackTrace) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref
                      .read(collectorDeductionRepositoryProvider)
                      .getErrorMessage(error),
                  style: const TextStyle(fontSize: 13, color: financeRed),
                ),
                TextButton(
                  onPressed: () {
                    ref.invalidate(financeMonthlyDeductionsProvider(farmerId));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
            data: (deductions) {
              if (deductions.isEmpty) {
                return const Text(
                  'No deductions recorded this month.',
                  style: TextStyle(fontSize: 13, color: financeSecondary),
                );
              }

              final total = deductions.fold<double>(
                0,
                (sum, item) => sum + item.amount,
              );

              return Column(
                children: [
                  ...deductions.map(
                    (deduction) => FinanceValueRow(
                      label:
                          '${deduction.categoryLabel}\n'
                          '${financeDate(deduction.occurredAt)}',
                      value: financeMoney(deduction.amount),
                    ),
                  ),
                  const Divider(color: financeBorder),
                  FinanceValueRow(
                    label: 'Total deductions',
                    value: financeMoney(total),
                    bold: true,
                    valueColor: financeNavy,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoanCard(CollectorLoan loan) {
    return FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Loan · issued '
                  '${financeDate(loan.issuedAt)}',

                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              FinanceStatusBadge(status: loan.status),
            ],
          ),

          const SizedBox(height: 8),

          FinanceValueRow(
            label: 'Loan amount',

            value: financeMoney(loan.principalAmount),
          ),

          FinanceValueRow(
            label: 'Repaid (${_installments(loan.repayments.length)})',

            value: financeMoney(loan.totalRepaid),

            valueColor: financeGreen,
          ),

          const SizedBox(height: 6),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),

            child: LinearProgressIndicator(
              value: loan.progress,

              minHeight: 8,

              backgroundColor: const Color(0xFFEDF0F3),

              valueColor: const AlwaysStoppedAnimation(financeGreen),
            ),
          ),

          const SizedBox(height: 10),

          const Divider(color: financeBorder),

          FinanceValueRow(
            label: 'Outstanding balance',

            value: financeMoney(loan.outstandingBalance),

            valueColor: financeNavy,

            bold: true,
            large: true,
          ),

          FinanceValueRow(
            label: 'Repayments recorded',

            value: _installments(loan.repayments.length),
          ),

          const SizedBox(height: 12),

          const Text(
            'INSTALLMENTS',

            style: TextStyle(
              color: financeSecondary,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 6),

          if (loan.repayments.isEmpty)
            const Text(
              'No installments recorded yet.',

              style: TextStyle(fontSize: 12, color: financeSecondary),
            ),

          ...loan.repayments.map(
            (repayment) => FinanceValueRow(
              label:
                  '${financeDate(repayment.paidAt)}'
                  ' · ${repayment.paymentMethodLabel}',

              value: '− ${financeMoney(repayment.amount)}',
            ),
          ),

          if (loan.notes != null && loan.notes!.isNotEmpty) ...[
            const Divider(color: financeBorder),

            Text(
              loan.notes!,

              style: const TextStyle(fontSize: 12, color: financeSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyLoans() {
    return const FinanceCard(
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 38,
            color: financeSecondary,
          ),

          SizedBox(height: 12),

          Text(
            'No loans or advances',

            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),

          SizedBox(height: 6),

          Text(
            'This farmer does not have any '
            'recorded loans.',

            textAlign: TextAlign.center,

            style: TextStyle(fontSize: 13, color: financeSecondary),
          ),
        ],
      ),
    );
  }
}
