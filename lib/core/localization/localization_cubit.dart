import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LocalizationCubit extends Cubit<Locale> {
  // English as fallback language
  LocalizationCubit() : super(const Locale('en'));

  void setLocale(Locale locale) {
    emit(locale);
  }

  void toggleLocale() {
    // Toggling between English and Spanish for demo
    emit(state.languageCode == 'en' ? const Locale('es') : const Locale('en'));
  }
}
