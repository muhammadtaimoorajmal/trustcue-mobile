import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:trustcue_mobile/features/localization/data/services/localization_service.dart';
import 'package:trustcue_mobile/features/localization/domain/models/app_language.dart';

/// Presentation controller managing application language, locale switching, and RTL direction.
class LocalizationController extends GetxController {
  final LocalizationService _service;

  LocalizationController({LocalizationService? service})
    : _service = service ?? LocalizationService();

  final Rx<AppLanguage> currentLanguage = AppLanguage.english.obs;
  final RxBool isRtl = false.obs;

  /// Concrete active language (`english` or `urdu`).
  AppLanguage get activeLanguage =>
      currentLanguage.value.resolveConcrete(systemLocale: Get.deviceLocale);

  /// Active Flutter locale matching [activeLanguage].
  Locale get activeLocale => activeLanguage.toLocale();

  bool get isUrdu => activeLanguage == AppLanguage.urdu;

  @override
  void onInit() {
    super.onInit();
    _loadLanguagePreference();
  }

  Future<void> _loadLanguagePreference() async {
    final saved = await _service.getSavedLanguage();
    final resolved = saved.resolveConcrete(systemLocale: Get.deviceLocale);
    final targetLocale = resolved.toLocale();
    Get.locale = targetLocale;
    currentLanguage.value = resolved;
    isRtl.value = resolved.isRtl;
    if (WidgetsBinding.instance.rootElement != null) {
      Get.appUpdate();
    }
  }

  /// Changes the application language and updates the global GetX locale.
  Future<void> changeLanguage(AppLanguage language) async {
    final resolved = language.resolveConcrete(systemLocale: Get.deviceLocale);
    final targetLocale = resolved.toLocale();
    Get.locale = targetLocale;
    currentLanguage.value = resolved;
    isRtl.value = resolved.isRtl;
    await _service.saveLanguage(resolved);
    if (WidgetsBinding.instance.rootElement != null) {
      Get.appUpdate();
    }
  }

  /// Toggles cleanly between English and Urdu.
  Future<void> toggleLanguage() {
    return changeLanguage(isUrdu ? AppLanguage.english : AppLanguage.urdu);
  }
}
