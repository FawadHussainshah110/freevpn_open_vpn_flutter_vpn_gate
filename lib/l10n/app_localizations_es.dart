// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'VPN Gratis';

  @override
  String get tapToConnect => 'Toca para Conectar';

  @override
  String get connecting => 'Conectando...';

  @override
  String get connected => 'Conectado';

  @override
  String get notProtected => 'No Protegido';

  @override
  String get selectServer => 'Seleccionar Servidor';

  @override
  String get autoSelect => 'Selección Automática (Mejor Ping)';

  @override
  String get disconnectReport => 'Informe de Desconexión';

  @override
  String get duration => 'Duración';

  @override
  String get dataDownloaded => 'Datos Descargados';

  @override
  String get dataUploaded => 'Datos Subidos';
}
