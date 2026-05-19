// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Free VPN';

  @override
  String get tapToConnect => 'Tap to Connect';

  @override
  String get connecting => 'Connecting...';

  @override
  String get connected => 'Connected';

  @override
  String get notProtected => 'Not Protected';

  @override
  String get selectServer => 'Select Server';

  @override
  String get autoSelect => 'Auto-Select (Lowest Ping)';

  @override
  String get disconnectReport => 'Disconnect Report';

  @override
  String get duration => 'Duration';

  @override
  String get dataDownloaded => 'Data Downloaded';

  @override
  String get dataUploaded => 'Data Uploaded';
}
