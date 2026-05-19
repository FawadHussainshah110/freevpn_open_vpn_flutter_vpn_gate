import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:free_vpn/l10n/app_localizations.dart';
import '../bloc/servers_bloc.dart';
import '../bloc/servers_event.dart';
import '../bloc/servers_state.dart';
import '../../domain/entities/vpn_server.dart';
import '../../../../injection_container.dart';

class ServerSelectionSheet extends StatelessWidget {
  const ServerSelectionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return BlocProvider(
      create: (_) => sl<ServersBloc>()..add(LoadServersRequested()),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        ),
        child: Column(
          children: [
            SizedBox(height: 16.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.withAlpha(76), // 0.3 * 255 = 76.5
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 24.h),
            Text(
              l10n.selectServer,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16.h),
            Expanded(
              child: BlocBuilder<ServersBloc, ServersState>(
                builder: (context, state) {
                  if (state is ServersLoading || state is ServersInitial) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is ServersError) {
                    return Center(child: Text(state.message));
                  } else if (state is ServersLoaded) {
                    return ListView.builder(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      itemCount: state.servers.length + 1, // +1 for auto select
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return AutoSelectServerTile(l10n: l10n);
                        }
                        final server = state.servers[index - 1];
                        return VpnServerTile(server: server);
                      },
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AutoSelectServerTile extends StatelessWidget {
  final AppLocalizations l10n;

  const AutoSelectServerTile({super.key, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      child: ListTile(
        leading: Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withAlpha(25), // 0.1 * 255 = 25.5
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.flash_on, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(l10n.autoSelect, style: const TextStyle(fontWeight: FontWeight.bold)),
        onTap: () {
          Navigator.pop(context);
        },
      ),
    );
  }
}

class VpnServerTile extends StatelessWidget {
  final VpnServer server;

  const VpnServerTile({super.key, required this.server});

  @override
  Widget build(BuildContext context) {
    final signalColor = server.pingMs < 100 
        ? Colors.green 
        : (server.pingMs < 200 ? Colors.orange : Colors.red);

    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      child: ListTile(
        leading: Text(server.flagUrl, style: const TextStyle(fontSize: 24)),
        title: Text(server.countryName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(server.ipAddress),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.signal_cellular_alt, color: signalColor, size: 16.sp),
            SizedBox(width: 4.w),
            Text('${server.pingMs} ms', style: TextStyle(color: signalColor, fontSize: 12.sp)),
          ],
        ),
        onTap: () {
          Navigator.pop(context, server);
        },
      ),
    );
  }
}
