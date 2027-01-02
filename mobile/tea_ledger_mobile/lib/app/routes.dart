import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/auth_providers.dart';
import '../features/authentication/presentation/login_screen.dart';
import '../features/farmer/dashboard/farmer_dashboard_screen.dart';
import '../features/collector/dashboard/collector_dashboard_screen.dart';
import '../shared/widgets/dashboard_section_placeholder.dart';
import '../shared/widgets/dashboard_shell.dart';
import '../features/farmer/tea_ready/tea_ready_screen.dart';
import '../features/farmer/profile/farmer_profile_screen.dart';
import '../features/collector/profile/collector_profile_screen.dart';
import '../features/authentication/presentation/change_password_screen.dart';
import '../features/collector/collection_requests/collection_request_screen.dart';
import '../features/collector/collection_requests/request_details_screen.dart';
import '../features/collector/farmers/farmer_list_screen.dart';
import '../features/collector/farmers/farmer_details_screen.dart';
import '../features/collector/farmers/add_farmer_screen.dart';
import '../features/collector/farmers/farmer_model.dart';
import '../features/collector/finance/add_deduction_screen.dart';
import '../features/farmer/passbook/farmer_passbook_screen.dart';
import '../features/farmer/notifications/farmer_notifications_screen.dart';
import '../features/farmer/my_requests/farmer_my_requests_screen.dart';
import '../features/farmer/tea_ready/request_submitted_screen.dart';
import '../features/farmer/tea_ready/request_submitted_args.dart';
import '../features/farmer/collection_detail/collection_detail_screen.dart';
import '../features/farmer/tea_price/farmer_tea_price_screen.dart';
import '../features/farmer/finance/farmer_finance_screen.dart';
import '../features/authentication/presentation/forgot_password_screen.dart';
import '../features/authentication/presentation/recovery_codes_screen.dart';
import '../features/authentication/presentation/recovery_success_screen.dart';
import '../features/authentication/presentation/change_password_success_screen.dart';
import '../features/farmer/settlements/farmer_settlements_screen.dart';
import '../features/collector/collections/record_collection_screen.dart';
import '../features/collector/sync/sync_status_screen.dart';
import '../features/collector/finance/collector_finance_screen.dart';
import '../features/collector/reports/collector_reports_screen.dart';
import '../features/collector/settlement/collector_settlement_repository.dart';
import '../features/collector/settlement/collector_settlement_screen.dart';
import '../features/collector/settlement/tea_price/tea_price_controller.dart';
import '../features/collector/settlement/tea_price/monthly_tea_price_screen.dart';

import '../features/collector/collection_requests/collection_request_model.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.read(authControllerProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;

      if (auth.status == AuthStatus.loading) {
        return location == '/splash' ? null : '/splash';
      }

      final isPublicRoute =
          location == '/login' ||
          location == '/forgot-password' ||
          location == '/recovery-success' ||
          location == '/change-password-success';

      if (!auth.isAuthenticated) {
        return isPublicRoute ? null : '/login';
      }

      if (isPublicRoute || location == '/splash') {
        return auth.isFarmer ? '/farmer' : '/collector';
      }

      if (location.startsWith('/farmer') && !auth.isFarmer) {
        return '/collector';
      }

      if (location.startsWith('/collector') && !auth.isCollector) {
        return '/farmer';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

      GoRoute(
        path: '/forgot-password',
        builder: (context, state) =>
            ForgotPasswordScreen(isSinhala: state.extra == true),
      ),
      GoRoute(
        path: '/recovery-success',
        builder: (context, state) =>
            RecoverySuccessScreen(isSinhala: state.extra == true),
      ),
      GoRoute(
        path: '/account/recovery-codes',
        builder: (context, state) =>
            RecoveryCodesScreen(isSinhala: state.extra == true),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return FarmerShellScaffold(
            navigationShell: navigationShell,

            isTeaReady:
                state.uri.path == '/farmer/tea-ready' ||
                state.uri.path == '/farmer/request-submitted',

            isNotifications: state.uri.path == '/farmer/notifications',

            isProfile: state.uri.path == '/farmer/profile',

            isMyRequests: state.uri.path == '/farmer/my-requests',

            isCollectionDetail: state.uri.path.startsWith(
              '/farmer/collection-detail/',
            ),

            isTeaPrice: state.uri.path == '/farmer/tea-price',
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/farmer',

                builder: (context, state) => const FarmerDashboardScreen(),

                routes: [
                  GoRoute(
                    path: 'tea-ready',

                    builder: (context, state) => const TeaReadyScreen(),
                  ),

                  GoRoute(
                    path: 'request-submitted',

                    redirect: (context, state) {
                      if (state.extra is! RequestSubmittedArgs) {
                        return '/farmer/my-requests';
                      }

                      return null;
                    },

                    builder: (context, state) {
                      final args = state.extra as RequestSubmittedArgs;

                      return RequestSubmittedScreen(args: args);
                    },
                  ),

                  GoRoute(
                    path: 'notifications',

                    builder: (context, state) =>
                        const FarmerNotificationsScreen(),
                  ),

                  GoRoute(
                    path: 'profile',

                    builder: (context, state) => const FarmerProfileScreen(),
                  ),

                  GoRoute(
                    path: 'my-requests',

                    builder: (context, state) => const FarmerMyRequestsScreen(),
                  ),

                  GoRoute(
                    path: 'collection-detail/:collectionId',

                    builder: (context, state) {
                      final collectionId =
                          state.pathParameters['collectionId']!;

                      return CollectionDetailScreen(collectionId: collectionId);
                    },
                  ),
                  GoRoute(
                    path: 'tea-price',

                    builder: (context, state) => const FarmerTeaPriceScreen(),
                  ),
                ],
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/farmer/passbook',

                builder: (context, state) {
                  final month = state.uri.queryParameters['month'];

                  return FarmerPassbookScreen(
                    key: ValueKey(month),
                    initialMonth: month,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/farmer/earnings',
                builder: (context, state) =>
                    const DashboardSectionPlaceholder(title: 'Earnings'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/farmer/finance',

                builder: (context, state) => const FarmerFinanceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/farmer/settlement',
                builder: (context, state) => const FarmerSettlementScreen(),
              ),
            ],
          ),
        ],
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CollectorShellScaffold(
            navigationShell: navigationShell,
            isRecordCollection:
                state.uri.path == '/collector/record-collection',
            isMonthlyTeaPrice:
                state.uri.path == '/collector/settlement/tea-price',
            isCollectionRequests: state.uri.path == '/collector/requests',
            isRequestDetails: state.uri.path.startsWith('/collector/requests/'),
            isFarmerProfile: RegExp(
              r'^/collector/farmers/[^/]+$',
            ).hasMatch(state.uri.path),
            isFarmerDeduction: RegExp(
              r'^/collector/farmers/[^/]+/add-deduction$',
            ).hasMatch(state.uri.path),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collector',

                builder: (context, state) => const CollectorDashboardScreen(),

                routes: [
                  GoRoute(
                    path: 'requests',
                    builder: (context, state) =>
                        const CollectionRequestScreen(),
                    routes: [
                      GoRoute(
                        path: ':requestId',
                        builder: (context, state) => RequestDetailsScreen(
                          requestId: state.pathParameters['requestId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'record-collection',

                    redirect: (context, state) {
                      if (state.extra is! CollectionRequest) {
                        return '/collector';
                      }

                      return null;
                    },

                    builder: (context, state) {
                      final request = state.extra as CollectionRequest;

                      return RecordCollectionScreen(request: request);
                    },
                  ),
                  GoRoute(
                    path: 'sync-status',
                    builder: (context, state) => const SyncStatusScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collector/farmers',

                builder: (context, state) => const FarmerListScreen(),

                routes: [
                  GoRoute(
                    path: 'add',

                    parentNavigatorKey: _rootNavigatorKey,

                    builder: (context, state) => const AddFarmerScreen(),
                  ),

                  GoRoute(
                    path: ':farmerId',

                    builder: (context, state) {
                      final farmerId = state.pathParameters['farmerId']!;

                      return FarmerDetailsScreen(
                        key: ValueKey(farmerId),
                        farmerId: farmerId,
                      );
                    },

                    routes: [
                      GoRoute(
                        path: 'add-deduction',
                        redirect: (context, state) {
                          if (state.extra is! Farmer) {
                            return '/collector/farmers';
                          }

                          final farmer = state.extra as Farmer;
                          final farmerId = state.pathParameters['farmerId']!;

                          if (farmer.farmerId != farmerId || !farmer.isActive) {
                            return '/collector/farmers/$farmerId';
                          }

                          return null;
                        },
                        builder: (context, state) {
                          final farmer = state.extra as Farmer;

                          return AddDeductionScreen(
                            farmer: farmer,
                            farmers: [farmer],
                            embedded: true,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collector/finance',
                builder: (context, state) => const CollectorFinanceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collector/settlement',
                builder: (context, state) => CollectorSettlementScreen(
                  repository: ref.read(collectorSettlementRepositoryProvider),
                  loadMonthlyPrice: (year, month) async {
                    final prices = await ref
                        .read(teaPriceRepositoryProvider)
                        .getPriceHistory();

                    for (final price in prices) {
                      if (price.year == year && price.month == month) {
                        return price.pricePerKg;
                      }
                    }

                    return null;
                  },
                  openMonthlyPriceScreen: (context) async {
                    await GoRouter.of(
                      context,
                    ).push<void>('/collector/settlement/tea-price');
                  },
                ),
                routes: [
                  GoRoute(
                    path: 'tea-price',
                    name: 'collector-monthly-tea-price',
                    builder: (context, state) => const MonthlyTeaPriceScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collector/reports',
                builder: (context, state) => const CollectorReportsScreen(),
              ),
            ],
          ),
        ],
      ),

      GoRoute(
        path: '/collector/profile',
        builder: (context, state) => const CollectorProfileScreen(),
      ),

      GoRoute(
        path: '/account/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),

      GoRoute(
        path: '/change-password-success',
        builder: (context, state) => const ChangePasswordSuccessScreen(),
      ),
    ],
  );
});
