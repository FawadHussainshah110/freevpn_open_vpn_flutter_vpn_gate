import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:free_vpn/l10n/app_localizations.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../servers/presentation/views/server_selection_sheet.dart';
import '../../../servers/presentation/bloc/servers_bloc.dart';
import '../../../servers/presentation/bloc/servers_state.dart';
import '../bloc/vpn_bloc.dart';
import '../bloc/vpn_event.dart';
import '../bloc/vpn_state.dart';
import '../widgets/glowing_button.dart';
import '../widgets/disconnect_report_modal.dart';
import '../../../servers/domain/entities/vpn_server.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  void _showServerSelection(BuildContext context) {
    showModalBottomSheet<VpnServer>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const ServerSelectionSheet(),
    ).then((server) {
      if (server != null) {
        if (context.mounted) {
          context.read<VpnBloc>().add(SelectServerRequested(server));
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return BlocListener<ServersBloc, ServersState>(
      listener: (context, state) {
        if (state is AutoSelectedServerLoaded) {
          context.read<VpnBloc>().add(SelectServerRequested(state.server));
        } else if (state is ServersError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Auto-selection error: ${state.message}')),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          title: Text(l10n.appTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.brightness_6),
              onPressed: () => context.read<ThemeCubit>().toggleTheme(),
            )
          ],
        ),
        body: BlocConsumer<VpnBloc, VpnState>(
          listener: (context, state) {
            if (state is VpnDisconnectedReport) {
              showDialog(
                context: context,
                builder: (_) => DisconnectReportModal(report: state.report),
              ).then((_) {
                if (context.mounted) {
                  context.read<VpnBloc>().add(const VpnStatusChanged('disconnected'));
                }
              });
            } else if (state is VpnError) {
              final String errorMessage = state.message.toLowerCase();
              final isPermissionError = errorMessage.contains('permission') || 
                                       errorMessage.contains('denied') ||
                                       errorMessage.contains('cancel');
              
              if (isPermissionError) {
                // Show a clear, descriptive permission error SnackBar and halt everything!
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Connection failed: Please grant the system VPN permission to establish a secure tunnel!'),
                    backgroundColor: Colors.redAccent,
                    duration: Duration(seconds: 5),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
                
                // Auto-failover connection logic: try next fastest server in the list
                final serversBloc = context.read<ServersBloc>();
                final cachedServers = serversBloc.cachedServers;
                if (cachedServers.isNotEmpty) {
                  final currentServer = state.selectedServer;
                  int currentIndex = -1;
                  if (currentServer != null) {
                    currentIndex = cachedServers.indexWhere((s) => s.ipAddress == currentServer.ipAddress);
                  }
                  
                  int nextIndex = currentIndex + 1;
                  if (nextIndex >= cachedServers.length) {
                    nextIndex = 0; // Wrap around to the fastest/first server
                  }
                  
                  final nextServer = cachedServers[nextIndex];
                  
                  // Show a premium auto-failover notification SnackBar
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Server ${currentServer?.countryName ?? "unknown"} unstable. Re-routing to next fastest: ${nextServer.countryName}...'),
                      backgroundColor: Colors.amber[800],
                      duration: const Duration(seconds: 4),
                    ),
                  );
                  
                  // Re-route and connect automatically
                  context.read<VpnBloc>().add(SelectServerRequested(nextServer));
                  context.read<VpnBloc>().add(ConnectVpnRequested(nextServer));
                }
              }
            }
          },
        builder: (context, state) {
          final isConnected = state is VpnConnected;
          final isConnecting = state is VpnConnecting;
          final server = state.selectedServer;
          
          String byteIn = '0.00 KB';
          String byteOut = '0.00 KB';
          String duration = '00:00:00';
          
          if (state is VpnConnected) {
            byteIn = state.byteIn;
            byteOut = state.byteOut;
            duration = state.duration;
          }
          
          String statusText = l10n.notProtected;
          if (isConnected) statusText = l10n.connected;
          if (isConnecting) statusText = l10n.connecting;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Text(
                    statusText,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isConnected ? Theme.of(context).colorScheme.secondary : null,
                    ),
                  ),
                  SizedBox(height: 40.h),
                  GlowingButton(
                    isConnected: isConnected,
                    isConnecting: isConnecting,
                    onTap: () {
                      if (server == null) return;
                      if (isConnected || isConnecting) {
                        context.read<VpnBloc>().add(DisconnectVpnRequested());
                      } else {
                        context.read<VpnBloc>().add(ConnectVpnRequested(server));
                      }
                    },
                  ),
                  SizedBox(height: 32.h),
                  if (isConnected || isConnecting) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            context,
                            icon: Icons.arrow_downward_rounded,
                            iconColor: Colors.tealAccent,
                            label: l10n.dataDownloaded,
                            value: byteIn,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: _buildMetricCard(
                            context,
                            icon: Icons.arrow_upward_rounded,
                            iconColor: Colors.deepPurpleAccent,
                            label: l10n.dataUploaded,
                            value: byteOut,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: _buildMetricCard(
                            context,
                            icon: Icons.timer_outlined,
                            iconColor: Colors.amberAccent,
                            label: l10n.duration,
                            value: isConnecting ? '...' : duration,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 32.h),
                  ],
                  GestureDetector(
                    onTap: () => _showServerSelection(context),
                    child: Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(12.w),
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              shape: BoxShape.circle,
                            ),
                            child: Text(server?.flagUrl ?? '🌍', style: TextStyle(fontSize: 24.sp)),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  server?.countryName ?? 'Select Server',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(server?.ipAddress ?? 'Auto-selecting optimal location...', style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right, size: 24.sp),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

  Widget _buildMetricCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 20.sp),
          SizedBox(height: 6.h),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 9.sp,
              color: Theme.of(context).hintColor,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 12.sp,
            ),
          ),
        ],
      ),
    );
  }
}

