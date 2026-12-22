// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'لوحة التعلم الذكية';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navModules => 'الوحدات';

  @override
  String get navSessions => 'الجلسات';

  @override
  String get navStatistics => 'الإحصائيات';

  @override
  String get navAi => 'الذكاء';

  @override
  String get navProfile => 'الملف';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonAdd => 'إضافة';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonAll => 'الكل';

  @override
  String get commonLoading => 'جاري التحميل...';

  @override
  String get commonUnexpectedError => 'حدث خطأ غير متوقع.';

  @override
  String get commonLogout => 'تسجيل الخروج';

  @override
  String get authLoginTitle => 'تسجيل الدخول';

  @override
  String get authLoginSubtitle => 'ادخل إلى لوحة متابعة التعلم الخاصة بك.';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authFullNameLabel => 'الاسم الكامل';

  @override
  String get authEmailLabel => 'عنوان Gmail';

  @override
  String get authLoginEmailLabel => 'البريد الإلكتروني';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authPasswordMinLabel => 'كلمة المرور (12 حرفًا على الأقل)';

  @override
  String get authSignInButton => 'دخول';

  @override
  String get authSignUpButton => 'تسجيل';

  @override
  String get authNoAccountButton => 'إنشاء حساب جديد';

  @override
  String get authAccountCreated =>
      'تم إنشاء الحساب بنجاح. قم بتسجيل الدخول للمتابعة.';

  @override
  String get authSessionVerifyError => 'تعذر التحقق من الجلسة.';

  @override
  String get authFullNameRequired => 'يرجى إدخال اسمك الكامل.';

  @override
  String get authEmailInvalid => 'يرجى إدخال بريد إلكتروني صحيح.';

  @override
  String get authPasswordRequired => 'يرجى إدخال كلمة المرور.';

  @override
  String get authPasswordTooShort =>
      'يجب أن تتكون كلمة المرور من 12 حرفًا على الأقل.';

  @override
  String get authPasswordTooLong => 'يجب ألا تتجاوز كلمة المرور 128 حرفًا.';

  @override
  String get dashboardTitle => 'لوحة القيادة';

  @override
  String get dashboardGreeting => 'المتابعة الأكاديمية';

  @override
  String get dashboardOverallAverage => 'المعدل العام';

  @override
  String get dashboardModulesCount => 'الوحدات';

  @override
  String get dashboardAssessmentsCount => 'التقييمات';

  @override
  String get dashboardStudyTime => 'وقت الدراسة';

  @override
  String get dashboardRecentAssessments => 'أحدث التقييمات';

  @override
  String get dashboardModulesOverview => 'نظرة على الوحدات';

  @override
  String get dashboardAddAssessment => 'تقييم جديد';

  @override
  String get dashboardAssessmentAdded => 'تمت إضافة التقييم إلى لوحة القيادة.';

  @override
  String get dashboardNoModulesFirst => 'أضف وحدة أولاً من تبويب الوحدات.';

  @override
  String get dashboardEmptyTitle => 'لا توجد بيانات بعد';

  @override
  String get dashboardEmptySubtitle => 'أضف وحدة وأول تقييم لبدء متابعة تقدمك.';

  @override
  String get modulesTitle => 'وحداتي';

  @override
  String get modulesSearchHint => 'اسم الوحدة أو رمزها';

  @override
  String get modulesAdd => 'إضافة وحدة';

  @override
  String get modulesEdit => 'تعديل الوحدة';

  @override
  String get modulesDeleteConfirmTitle => 'حذف هذه الوحدة؟';

  @override
  String modulesDeleteConfirmBody(String name) {
    return 'سيتم حذف الوحدة «$name» وبياناتها المرتبطة.';
  }

  @override
  String get modulesEmptyTitle => 'لا توجد وحدات مسجلة';

  @override
  String get modulesEmptySubtitle =>
      'أنشئ وحدتك الأولى لتنظيم تقييماتك وجلسات المراجعة.';

  @override
  String get modulesDetails => 'عرض التفاصيل';

  @override
  String get modulesOptions => 'خيارات الوحدة';

  @override
  String get modulesCurrentAverage => 'المعدل الحالي';

  @override
  String modulesAssessmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييمات',
      one: 'تقييم واحد',
      zero: '0 تقييم',
    );
    return '$_temp0';
  }

  @override
  String modulesEvolution(String delta) {
    return 'التطور: $delta';
  }

  @override
  String modulesTarget(String score) {
    return 'الهدف $score/20';
  }

  @override
  String modulesCoeff(String coeff) {
    return 'المعامل $coeff';
  }

  @override
  String get sessionsTitle => 'جلسات المراجعة';

  @override
  String get sessionsAdd => 'جلسة جديدة';

  @override
  String get sessionsEdit => 'تعديل الجلسة';

  @override
  String get sessionsAdded => 'تمت إضافة الجلسة.';

  @override
  String get sessionsUpdated => 'تم تعديل الجلسة.';

  @override
  String get sessionsDeleted => 'تم حذف الجلسة.';

  @override
  String get sessionsDeleteConfirmTitle => 'حذف هذه الجلسة؟';

  @override
  String sessionsDeleteConfirmBody(String title) {
    return 'سيتم حذف «$title».';
  }

  @override
  String get sessionsNeedModuleFirst => 'أضف وحدة أولاً قبل إنشاء جلسة.';

  @override
  String get sessionsEmptyTitle => 'لا توجد جلسات مراجعة';

  @override
  String get sessionsEmptySubtitle => 'سجّل جلسات عملك لمتابعة وقت المراجعة.';

  @override
  String get statisticsTitle => 'إحصائياتي';

  @override
  String get statisticsPeriod7d => '7 أيام';

  @override
  String get statisticsPeriod30d => '30 يومًا';

  @override
  String get statisticsPeriod3m => '3 أشهر';

  @override
  String get statisticsPeriodAll => 'الكل';

  @override
  String get statisticsNoResponse => 'لم يتم استلام أي رد من الخادم.';

  @override
  String get statisticsEmpty => 'لا توجد إحصائيات متاحة لهذه الفترة.';

  @override
  String get recommendationsTitle => 'التوصيات البيداغوجية';

  @override
  String get recommendationsPriorityHigh => 'أولوية عالية';

  @override
  String get recommendationsPriorityMedium => 'أولوية متوسطة';

  @override
  String get recommendationsPriorityLow => 'أولوية منخفضة';

  @override
  String get recommendationsPriorityInfo => 'معلومة';

  @override
  String get recommendationsEmpty => 'لا توجد توصيات في الوقت الحالي.';

  @override
  String get aiTitle => 'الذكاء الاصطناعي';

  @override
  String get aiTrainButton => 'تدريب';

  @override
  String get aiTrainingInProgress => 'جاري التدريب…';

  @override
  String get aiRecommendationsTooltip => 'التوصيات';

  @override
  String get aiNoResponse => 'لم يتم استلام رد من الذكاء الاصطناعي.';

  @override
  String get settingsTitle => 'الملف الشخصي والإعدادات';

  @override
  String get settingsProfileSection => 'ملف الطالب';

  @override
  String get settingsPreferencesSection => 'التفضيلات';

  @override
  String get settingsLoadingProfile => 'جاري تحميل الملف...';

  @override
  String get settingsLoadingPreferences => 'جاري تحميل التفضيلات...';

  @override
  String get settingsNoProfileTitle => 'لا يوجد ملف طالب';

  @override
  String get settingsNoProfileDesc => 'أنشئ ملفك لحفظ معلوماتك الشخصية.';

  @override
  String get settingsCreateProfile => 'إنشاء الملف';

  @override
  String get settingsEditProfile => 'تعديل الملف';

  @override
  String get settingsProfileSaved => 'تم حفظ الملف.';

  @override
  String get settingsPreferencesSaved => 'تم حفظ التفضيلات.';

  @override
  String get settingsNoPreferencesWithoutProfile =>
      'التفضيلات غير متاحة بدون ملف محمل.';

  @override
  String get settingsNoPreferencesTitle => 'لم يتم ضبط التفضيلات';

  @override
  String get settingsNoPreferencesDesc =>
      'اضبط السمة واللغة والإشعارات لمساحتك.';

  @override
  String get settingsConfigurePreferences => 'ضبط التفضيلات';

  @override
  String get settingsEditPreferences => 'تعديل التفضيلات';

  @override
  String get settingsThemeLabel => 'السمة';

  @override
  String get settingsThemeSystem => 'النظام';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeDark => 'داكن';

  @override
  String get settingsLanguageLabel => 'اللغة';

  @override
  String get settingsLanguageFr => 'الفرنسية';

  @override
  String get settingsLanguageEn => 'الإنجليزية';

  @override
  String get settingsLanguageAr => 'العربية';

  @override
  String get settingsNotificationsLabel => 'الإشعارات';

  @override
  String get settingsNotificationsEnabled => 'مفعلة';

  @override
  String get settingsNotificationsDisabled => 'معطلة';

  @override
  String get chartDefaultTitle => 'تطور الدرجات';

  @override
  String get chartDefaultSubtitle => 'التقدم الأخير من 20';

  @override
  String get chartEmptyMessage => 'لا توجد درجات متاحة لعرض الرسم البياني.';

  @override
  String chartTargetLabel(String score) {
    return 'الهدف $score';
  }

  @override
  String get commonRefresh => 'تحديث';

  @override
  String get commonLoadError => 'خطأ في التحميل';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonSaving => 'جاري الحفظ...';

  @override
  String get commonModuleLabel => 'الوحدة';

  @override
  String get commonAssessmentsLabel => 'التقييمات';

  @override
  String get commonSessionsLabel => 'الجلسات';

  @override
  String get commonAllModules => 'كل الوحدات';

  @override
  String get commonFilterByModule => 'تصفية حسب الوحدة';

  @override
  String get commonDate => 'التاريخ';

  @override
  String get commonYes => 'نعم';

  @override
  String get commonNo => 'لا';

  @override
  String get commonUnavailable => 'غير متاحة';

  @override
  String commonModuleWithId(int id) {
    return 'الوحدة $id';
  }

  @override
  String commonNavigationReady(String label) {
    return 'الانتقال إلى «$label» جاهز للشاشات الأخرى.';
  }

  @override
  String get dashboardSubtitle => 'تابع نتائجك وتقدمك';

  @override
  String get dashboardWeightedAverage => 'المعدل المرجح';

  @override
  String get dashboardAverageFromCoefficients =>
      'المعدل محسوب من معاملات الوحدات.';

  @override
  String get dashboardAddAssessmentForAverage => 'أضف تقييمًا لحساب المعدل.';

  @override
  String get dashboardModulesCountTitle => 'عدد الوحدات';

  @override
  String get dashboardModulesCountSubtitle => 'الوحدات المسجلة';

  @override
  String get dashboardAssessmentsCountTitle => 'عدد التقييمات';

  @override
  String get dashboardAssessmentsCountSubtitle => 'الدرجات المسجلة';

  @override
  String get dashboardTotalStudyTime => 'إجمالي وقت الدراسة';

  @override
  String dashboardTotalMinutes(int minutes) {
    return '$minutes دقيقة إجمالاً';
  }

  @override
  String get dashboardNoModuleYet => 'لا توجد وحدة مسجلة حتى الآن.';

  @override
  String get dashboardNoAssessmentYet => 'لا يوجد تقييم مسجل حتى الآن.';

  @override
  String get dashboardLoading => 'جاري تحميل لوحة القيادة...';

  @override
  String get dashboardEmptyStateTitle => 'لا توجد وحدة أو نتيجة متاحة';

  @override
  String get dashboardEmptyStateBody =>
      'أضف وحدة ثم سجّل تقييمًا لعرض إحصائياتك وتقدمك.';

  @override
  String get dashboardModulesAverageSubtitle => 'نتائج محسوبة من الخادم';

  @override
  String get dashboardLatestAssessments => 'أحدث التقييمات';

  @override
  String get dashboardLatestAssessmentsSubtitle => 'الدرجات المسجلة حديثًا';

  @override
  String get dashboardLoadError => 'تعذر تحميل لوحة القيادة.';

  @override
  String dashboardLoadModulesError(String error) {
    return 'تعذر تحميل الوحدات: $error';
  }

  @override
  String get assessmentAddButton => 'إضافة تقييم';

  @override
  String get assessmentFormSubtitle => 'سجّل درجة جديدة لتحديث معدلك.';

  @override
  String get assessmentTitleLabel => 'عنوان التقييم';

  @override
  String get assessmentTitleRequired => 'يرجى إدخال عنوان.';

  @override
  String get assessmentScoreLabel => 'الدرجة (/ 20)';

  @override
  String get assessmentScoreRange => 'بين 0 و20';

  @override
  String get assessmentStudyMinutesLabel => 'مدة الدراسة (بالدقائق)';

  @override
  String get assessmentNonNegativeInteger => 'عدد صحيح موجب أو صفر';

  @override
  String get assessmentDateLabel => 'تاريخ التقييم';

  @override
  String get assessmentSaveButton => 'حفظ الدرجة';

  @override
  String get assessmentAddedMessage => 'تمت إضافة التقييم.';

  @override
  String get assessmentUpdatedMessage => 'تم تعديل التقييم.';

  @override
  String get assessmentDeletedMessage => 'تم حذف التقييم.';

  @override
  String get assessmentDeleteConfirmTitle => 'حذف هذا التقييم؟';

  @override
  String assessmentDeleteConfirmBody(String title) {
    return 'سيتم حذف «$title».';
  }

  @override
  String get assessmentOperationFailed => 'فشلت عملية التقييم.';

  @override
  String get assessmentActionsTooltip => 'إجراءات التقييم';

  @override
  String get assessmentEditTitle => 'تعديل التقييم';

  @override
  String get assessmentTitleShortLabel => 'العنوان';

  @override
  String get assessmentTitleRequiredShort => 'أدخل عنوانًا.';

  @override
  String get assessmentTitleTooLong => 'لا يمكن أن يتجاوز العنوان 200 حرف.';

  @override
  String get assessmentScoreOutOf20Label => 'الدرجة من 20';

  @override
  String get assessmentScoreRangeFull => 'يجب أن تكون الدرجة بين 0 و20.';

  @override
  String get modulesAddedSuccess => 'تمت إضافة الوحدة بنجاح.';

  @override
  String get modulesUpdatedSuccess => 'تم تحديث الوحدة بنجاح.';

  @override
  String get modulesDeleteQuestion => 'حذف الوحدة؟';

  @override
  String modulesDeleteConfirmMessage(String name) {
    return 'هل تريد حقًا حذف «$name»؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String modulesDeletedMessage(String name) {
    return 'تم حذف الوحدة «$name».';
  }

  @override
  String get modulesDeleteError => 'تعذر حذف هذه الوحدة.';

  @override
  String get modulesLoadError => 'تعذر تحميل وحداتك.';

  @override
  String modulesSubtitle(int count) {
    return 'تابع $count موادك ومعاملاتها.';
  }

  @override
  String get modulesClearSearch => 'مسح البحث';

  @override
  String modulesNoResultTitle(String query) {
    return 'لا نتائج لـ «$query»';
  }

  @override
  String get modulesNoResultSubtitle =>
      'جرّب كلمة مفتاحية أخرى أو أعد ضبط البحث.';

  @override
  String get modulesLoading => 'جاري تحميل الوحدات...';

  @override
  String get modulesEmptyDescription =>
      'أضف وحدتك الأولى مع معاملها لبدء متابعة معدلاتك.';

  @override
  String get modulesEditSubtitle => 'حدّث معلومات هذه المادة.';

  @override
  String get modulesCreateSubtitle => 'أدخل معلومات الوحدة الجديدة.';

  @override
  String get modulesNameLabel => 'اسم الوحدة';

  @override
  String get modulesNameRequired => 'يرجى إدخال اسم الوحدة.';

  @override
  String get modulesNameTooLong => 'لا يمكن أن يتجاوز الاسم 150 حرفًا.';

  @override
  String get modulesCodeLabel => 'رمز الوحدة';

  @override
  String get modulesCodeRequired => 'يرجى إدخال رمز الوحدة.';

  @override
  String get modulesCodeTooLong => 'لا يمكن أن يتجاوز الرمز 50 حرفًا.';

  @override
  String get modulesCoefficientLabel => 'المعامل';

  @override
  String get modulesCoefficientInvalid => 'يرجى إدخال معامل أكبر من 0.';

  @override
  String get modulesAverageLabel => 'المعدل';

  @override
  String get modulesViewFullDetails => 'عرض تفاصيل الوحدة';

  @override
  String get modulesEditThis => 'تعديل هذه الوحدة';

  @override
  String modulesLoadDetailsError(String error) {
    return 'خطأ أثناء تحميل الوحدة: $error';
  }

  @override
  String get modulesDetailsTitle => 'تفاصيل الوحدة';

  @override
  String get moduleLoadError => 'تعذر تحميل الوحدة.';

  @override
  String get moduleLoadErrorTitle => 'تعذر تحميل الوحدة';

  @override
  String get moduleNotFound => 'الوحدة غير موجودة.';

  @override
  String get moduleRefreshAfterOperationFailed =>
      'تم حفظ العملية، لكن تعذر تحديث الوحدة. أعد المحاولة.';

  @override
  String get moduleDetailsEvolutionTitle => 'تطور الدرجات';

  @override
  String get moduleDetailsEvolutionSubtitle => 'التقدم الزمني من 20';

  @override
  String get moduleDetailsAddAnotherForTrend => 'أضف تقييمًا آخر لرؤية اتجاه.';

  @override
  String get moduleDetailsHistoryTitle => 'سجل التقييمات';

  @override
  String get moduleDetailsHistorySubtitle =>
      'الدرجات والتواريخ المسجلة لهذه الوحدة';

  @override
  String moduleDetailsCoefficient(String score) {
    return 'المعامل $score';
  }

  @override
  String get moduleDetailsAverageTitle => 'معدل الوحدة';

  @override
  String get moduleDetailsBestScore => 'أفضل درجة';

  @override
  String get moduleDetailsLastScore => 'آخر درجة';

  @override
  String moduleDetailsNoTrend(String date) {
    return '$date · لا يوجد اتجاه بعد';
  }

  @override
  String get moduleDetailsEmptyAssessmentsTitle =>
      'لا توجد تقييمات لهذه الوحدة';

  @override
  String get moduleDetailsEmptyAssessmentsSubtitle =>
      'أضف درجة أولى لبدء المتابعة.';

  @override
  String get moduleDetailsEmptyHistory => 'سيظهر السجل بعد إضافة تقييم.';

  @override
  String get sessionsRefreshTooltip => 'تحديث الجلسات';

  @override
  String get sessionsLoadError => 'تعذر تحميل الجلسات.';

  @override
  String get sessionsAddAction => 'إضافة جلسة';

  @override
  String sessionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جلسات',
      one: 'جلسة واحدة',
      zero: '0 جلسات',
    );
    return '$_temp0';
  }

  @override
  String sessionsMinutesValue(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String get sessionsTotalTimeLabel => 'إجمالي وقت المراجعة';

  @override
  String get sessionsEmptyFilteredTitle => 'لا توجد جلسات لهذه الوحدة';

  @override
  String get sessionsEmptyAddHint => 'أضف جلسة لتتبع وقت مراجعتك.';

  @override
  String get sessionsEmptyNeedModule => 'أضف وحدة أولاً حتى تتمكن من ربط جلسة.';

  @override
  String sessionsEditTooltip(String title) {
    return 'تعديل $title';
  }

  @override
  String sessionsDeleteTooltip(String title) {
    return 'حذف $title';
  }

  @override
  String get sessionsLinkedFields =>
      'يحدد التقييم المرتبط تاريخ الجلسة ووحدتها.';

  @override
  String get sessionsTitleLabel => 'العنوان';

  @override
  String get sessionsTitleRequired => 'أدخل عنوانًا.';

  @override
  String get sessionsSelectModule => 'اختر وحدة.';

  @override
  String get sessionsDurationLabel => 'المدة (دقائق)';

  @override
  String get sessionsDurationInvalid => 'يجب أن تكون المدة أكبر من صفر.';

  @override
  String get sessionsDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get sessionsOperationFailed => 'فشلت عملية الجلسة.';

  @override
  String get sessionsRefreshAfterOperationFailed =>
      'تم حفظ العملية، لكن تعذر تحديث الجلسات. أعد المحاولة.';

  @override
  String get statisticsGradesProgress => 'تقدم الدرجات';

  @override
  String get statisticsAveragesByModule => 'المعدلات حسب الوحدة';

  @override
  String get statisticsModuleComparisonSubtitle => 'مقارنة النتائج من 20';

  @override
  String get statisticsModuleIndicators => 'المؤشرات حسب الوحدة';

  @override
  String get statisticsModuleIndicatorsSubtitle => 'التقييمات وجلسات المراجعة';

  @override
  String get statisticsPeriodLabel => 'الفترة';

  @override
  String get statisticsNoGrades => 'لا توجد درجات لهذه الفترة.';

  @override
  String get statisticsNoModuleAverage => 'لا يوجد معدل وحدة متاح.';

  @override
  String get statisticsTotalStudyTime => 'إجمالي وقت الدراسة';

  @override
  String get statisticsNoModuleStats => 'لا توجد إحصائيات وحدة متاحة.';

  @override
  String statisticsModuleRow(int assessments, int sessions, String duration) {
    return '$assessments تقييم · $sessions جلسة · $duration';
  }

  @override
  String get statisticsSingleGrade => 'تقييم واحد فقط: لا يمكن رسم اتجاه.';

  @override
  String get statisticsNoActivity =>
      'لا يوجد تقييم أو جلسة مراجعة لهذه الفترة.';

  @override
  String get statisticsEmptyTitle => 'لا توجد بيانات إحصائية متاحة';

  @override
  String get statisticsEmptyDescription =>
      'ستظهر المؤشرات عند تسجيل الوحدات أو التقييمات أو جلسات المراجعة.';

  @override
  String get statisticsLoadErrorTitle => 'تعذر تحميل الإحصائيات';

  @override
  String get aiServerResultsTitle => 'نتائج النماذج من جانب الخادم';

  @override
  String get aiServerResultsSubtitle =>
      'لا يوجد تدريب تلقائي. تُقرأ النتائج ومدى توفرها من واجهة FastAPI.';

  @override
  String get aiIllustrativeDisclaimer =>
      'نتائج توضيحية · لا تفسرها على أنها تشخيص';

  @override
  String get aiModelStatusTitle => 'الحالة الفعلية للنماذج';

  @override
  String get aiTrainedAvailable => 'مدرب ومتاح';

  @override
  String get aiModelNotTrained => 'النموذج غير مدرب';

  @override
  String get aiTrainingSamples => 'عينات التدريب';

  @override
  String get aiLastTraining => 'آخر تدريب';

  @override
  String get aiMethodology => 'المنهجية';

  @override
  String get aiDecisionTreeSubtitle => 'تصنيف الأولوية حسب الوحدة';

  @override
  String get aiModelLabel => 'النموذج';

  @override
  String get aiSamplesUsed => 'العينات المستخدمة';

  @override
  String get aiLabelSource => 'مصدر التسميات';

  @override
  String get aiModelUnavailable => 'النموذج غير متاح';

  @override
  String get aiInsufficientData => 'بيانات غير كافية';

  @override
  String get aiFeatureImportances => 'الأهميات التي أعادها النموذج';

  @override
  String get aiRegressionSubtitle => 'تقدير إرشادي للدرجة القادمة';

  @override
  String get aiPredictForModule => 'التنبؤ لوحدة حقيقية';

  @override
  String get aiSelectModuleHint => 'اختر وحدة';

  @override
  String get aiInsightsResponsesTitle => 'الردود المضمنة في GET /ai/insights';

  @override
  String get aiNoPrediction => 'لم يتم إرجاع أي تنبؤ';

  @override
  String get aiNoPredictionMessage =>
      'لا يحتوي رد الخادم على أي تنبؤ حسب الوحدة.';

  @override
  String get aiKmeansSubtitle =>
      'المجموعات والملفات الشخصية التي يعيدها الخادم';

  @override
  String get aiClusterCount => 'عدد المجموعات المُعاد';

  @override
  String get aiClusterAssignments => 'التعيينات المُعادة';

  @override
  String get aiClusterProfiles => 'ملفات المجموعات المُعادة';

  @override
  String aiClusterLabel(int id) {
    return 'المجموعة $id';
  }

  @override
  String aiClusterAssignment(String name, int cluster) {
    return '$name · المجموعة $cluster';
  }

  @override
  String get aiProfileAverage => 'معدل الملف';

  @override
  String get aiTrend => 'الاتجاه';

  @override
  String get aiAssessmentCount => 'عدد التقييمات';

  @override
  String get aiScoreStd => 'الانحراف المعياري للدرجات';

  @override
  String get aiTrainingResponseTitle => 'رد التدريب اليدوي';

  @override
  String get aiTrainedThisRun => 'تم التدريب خلال هذا الطلب';

  @override
  String get aiNoNewTraining => 'لا يوجد تدريب جديد';

  @override
  String get aiAvailableAfterRequest => 'متاح بعد هذا الطلب';

  @override
  String get aiLimitationsTitle => 'القيود التي أبلغت عنها الواجهة';

  @override
  String get aiMetricOuladMae => 'متوسط الخطأ على OULAD';

  @override
  String get aiMetricOuladBaselineMae => 'آخر درجة على OULAD (مرجع)';

  @override
  String get aiMetricMae => 'متوسط الخطأ';

  @override
  String get aiMetricRmse => 'مقياس خطأ يعطي وزناً أكبر للفروق الكبيرة';

  @override
  String get aiMetricOuladBalanced => 'النتيجة المتوازنة على OULAD';

  @override
  String get aiMetricOuladPrecision => 'التنبيهات الصحيحة على OULAD';

  @override
  String get aiMetricOuladRecall => 'حالات الرسوب المكتشفة على OULAD';

  @override
  String get aiMetricBaselineBalanced => 'القاعدة المرجعية: النتيجة المتوازنة';

  @override
  String get aiMetricBaselinePrecision => 'القاعدة المرجعية: التنبيهات الصحيحة';

  @override
  String get aiMetricBaselineRecall =>
      'القاعدة المرجعية: حالات الرسوب المكتشفة';

  @override
  String get aiMetricRuleAgreement => 'التوافق مع القواعد في التدريب';

  @override
  String get aiMetricAccuracy => 'النتائج الصحيحة';

  @override
  String get aiMetricSilhouette => 'الفصل بين المجموعات';

  @override
  String get aiMetricInertia => 'التشتت داخل المجموعات';

  @override
  String aiMetricPointsOutOf20(String value) {
    return '$value نقطة من 20';
  }

  @override
  String get aiOuladExternalLimit =>
      'تم تقييمه على OULAD ولم يُتحقق منه في ENIAD.';

  @override
  String get aiOuladRegressionNotice =>
      'تقدير مبني على درجات الوحدة. تم تقييمه على OULAD ولم يُتحقق منه في ENIAD.';

  @override
  String get aiOuladTreeSubtitle => 'اقتراح مراجعة تجريبي';

  @override
  String get aiOuladTreeExplanation =>
      'تستخدم هذه الإشارة متوسط أول درجتين. وهي لا تحدد نجاحك أو رسوبك.';

  @override
  String get aiOuladTreeNeedGrades =>
      'أضف درجتين في الوحدة نفسها لعرض اقتراح المراجعة.';

  @override
  String get aiOuladReviewSuggested => 'مراجعة مقترحة';

  @override
  String get aiOuladNoSignal => 'لا توجد إشارة';

  @override
  String get aiOuladReviewHint => 'قد تكون المراجعة مفيدة. هذا ليس حكماً.';

  @override
  String get aiOuladNoSignalHint => 'عدم وجود إشارة لا يضمن النجاح.';

  @override
  String get aiOuladFalseAlerts =>
      'على OULAD، كان أكثر من نصف التنبيهات خاطئاً.';

  @override
  String get aiMetricsUnavailable => 'المقاييس غير متاحة.';

  @override
  String aiModulesLoadError(String message) {
    return 'تعذر تحميل قائمة الوحدات: $message';
  }

  @override
  String aiModuleId(int id) {
    return 'معرّف الوحدة $id';
  }

  @override
  String get aiLoadErrorTitle => 'تعذر تحميل نتائج الذكاء الاصطناعي';

  @override
  String get recommendationsRulesBadge =>
      'نتيجة توضيحية · نصيحة تستند إلى قواعد تربوية';

  @override
  String get recommendationsExplanation =>
      'تستند الأولويات والأسباب والإجراءات إلى قواعد بيداغوجية بسيطة (معدل أقل من 12/20، اتجاه نازل). وهي لا تشكل تشخيصًا لقدرات الطالب.';

  @override
  String recommendationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count توصيات',
      one: 'توصية واحدة',
      zero: '0 توصية',
    );
    return '$_temp0';
  }

  @override
  String get recommendationsPriorityHighShort => 'عالية';

  @override
  String get recommendationsPriorityMediumShort => 'متوسطة';

  @override
  String get recommendationsPriorityLowShort => 'منخفضة';

  @override
  String get recommendationsPriorityInfoShort => 'معلومة';

  @override
  String recommendationsAverageMetric(String score) {
    return 'المعدل $score / 20';
  }

  @override
  String recommendationsTrendMetric(String delta) {
    return 'الاتجاه $delta';
  }

  @override
  String get recommendationsActionTitle => 'إجراء مقترح من الخدمة';

  @override
  String recommendationsGeneratedAt(String date) {
    return 'أُنشئت في $date';
  }

  @override
  String get recommendationsViewModule => 'عرض الوحدة';

  @override
  String get recommendationsReasonsTitle => 'الأسباب المقدمة من الخدمة';

  @override
  String get recommendationsCategoryPerformance => 'الأداء';

  @override
  String get recommendationsCategoryDecline => 'انخفاض';

  @override
  String get recommendationsCategoryProgress => 'تقدم';

  @override
  String get recommendationsCategoryInsufficientData => 'بيانات غير كافية';

  @override
  String get recommendationsEmptySelectionTitle =>
      'لا توجد توصية لهذا الاختيار';

  @override
  String get recommendationsEmptySelectionBody =>
      'لم تُرجع الخدمة أي توصية للبيانات المحددة.';

  @override
  String get recommendationsLoadErrorTitle => 'تعذر تحميل التوصيات';

  @override
  String get dateRangeChoose => 'اختيار التواريخ';

  @override
  String get dateRangeClear => 'مسح نطاق التواريخ';

  @override
  String dateRangeLabel(String start, String end) {
    return 'من $start إلى $end';
  }

  @override
  String get dashboardRecentSessions => 'جلسات المراجعة الأخيرة';

  @override
  String get dashboardRecentSessionsSubtitle => 'آخر خمس جلسات حسب التاريخ';

  @override
  String dashboardSessionMetadata(String module, String date) {
    return '$module · $date';
  }

  @override
  String modulesDeleteImpact(int assessments, int sessions) {
    return 'التقييمات التي ستُحذف: $assessments. جلسات المراجعة التي ستُحذف: $sessions.';
  }

  @override
  String get modulesDeleteImpactUnavailable =>
      'عدد التقييمات والجلسات غير متاح.';

  @override
  String get commonRequestFailed => 'تعذّر إتمام الطلب. حاول مرة أخرى.';

  @override
  String get recommendationTitlePerformance => 'عزّز فهمك';

  @override
  String get recommendationTitleDecline => 'تراجع الدرجات';

  @override
  String get recommendationTitleProgress => 'واصل التقدّم';

  @override
  String get recommendationTitleNoGrades => 'بيانات غير كافية';

  @override
  String get recommendationTitleOneGrade => 'يلزم المزيد من النتائج';

  @override
  String get recommendationActionPerformance =>
      'حدّد الموضوعات الصعبة وخطّط لمراجعتها قبل التقييم المقبل.';

  @override
  String get recommendationActionDecline =>
      'راجع موضوعات التقييمات الأخيرة وخطّط لجلسة مراجعة مركّزة.';

  @override
  String get recommendationActionProgress =>
      'حافظ على وتيرة دراستك وواصل ترسيخ فهمك.';

  @override
  String get recommendationActionNoGrades => 'أضف أول تقييم لحساب المتوسط.';

  @override
  String get recommendationActionOneGrade => 'أضف تقييمات أخرى لمتابعة تقدّمك.';

  @override
  String get recommendationReasonNoGrades => 'لا توجد تقييمات في هذه الفترة.';

  @override
  String get recommendationReasonOneGrade =>
      'يوجد تقييم واحد فقط في هذه الفترة.';

  @override
  String recommendationReasonBelowTwelve(String score) {
    return 'المتوسط $score من 20 أقل من 12 من 20.';
  }

  @override
  String recommendationReasonDecline(String points) {
    return 'انخفضت الدرجة الأخيرة بمقدار $points نقطة.';
  }

  @override
  String recommendationReasonProgress(String score) {
    return 'المتوسط $score من 20 والاتجاه مستقر أو يتحسّن.';
  }

  @override
  String get settingsProfileEmail => 'البريد الإلكتروني';

  @override
  String get settingsStudentCode => 'الرقم الطلابي';

  @override
  String get settingsProgram => 'الشعبة';

  @override
  String get settingsAcademicYear => 'السنة الجامعية';

  @override
  String get settingsEmailInput => 'عنوان البريد الإلكتروني';

  @override
  String get settingsStudentCodeInput => 'الرقم الطلابي (اختياري)';

  @override
  String get settingsProgramInput => 'الشعبة (اختيارية)';

  @override
  String get settingsAcademicYearInput => 'السنة الجامعية (اختيارية)';

  @override
  String get settingsChooseAvatar => 'اختر صورة';

  @override
  String get settingsAvatarHint => 'ملف PNG أو JPEG بحجم أقصى 5 ميغابايت.';

  @override
  String get settingsAvatarTooLarge => 'يجب ألا يتجاوز حجم الصورة 5 ميغابايت.';

  @override
  String get settingsAvatarInvalid => 'اختر ملف PNG أو JPEG.';

  @override
  String get settingsAvatarPickError => 'تعذّر اختيار هذه الصورة.';

  @override
  String get settingsRequiredField => 'هذا الحقل مطلوب.';

  @override
  String get settingsFieldTooLong => 'الحد الأقصى 255 حرفًا.';

  @override
  String get settingsEmailInvalid => 'أدخل عنوان بريد إلكتروني صالحًا.';

  @override
  String get csvExport => 'تصدير بصيغة CSV';

  @override
  String get csvGrades => 'تصدير الدرجات';

  @override
  String get csvStatistics => 'تصدير الإحصاءات';

  @override
  String get csvAverage => 'المتوسط من 20';

  @override
  String get csvStudyMinutes => 'وقت المراجعة (بالدقائق)';

  @override
  String get csvSaved => 'تم حفظ ملف CSV.';

  @override
  String get csvError => 'تعذّر حفظ ملف CSV.';

  @override
  String get statisticsSelectSeries => 'حدد وحدة لعرض درجاتها.';

  @override
  String get offlineSnapshot =>
      'دون اتصال · للقراءة فقط. يتطلب حفظ التغييرات الاتصال بالخادم.';

  @override
  String get offlineLastSync => 'آخر تحديث جزئي';

  @override
  String get offlineUnknownSync => 'وقت آخر مزامنة غير معروف';

  @override
  String get offlineLogin =>
      'تعذّر تسجيل الدخول. يجب الاتصال بالخادم للتحقق من بياناتك. أعد المحاولة عند استعادة الاتصال.';

  @override
  String get weakModuleReason => 'تحتاج إلى مراجعة · المعدل أقل من 12/20';

  @override
  String get noPriorityTitle => 'لا توجد توصية ذات أولوية';

  @override
  String get noPriorityBody =>
      'النتائج المحددة مستقرة أو في تحسّن. لم تتحقق شروط التوصية بالمراجعة.';

  @override
  String get remindersTitle => 'تذكيرات المراجعة';

  @override
  String get remindersNotification => 'حان موعد جلسة المراجعة.';

  @override
  String get remindersAdd => 'جدولة تذكير';

  @override
  String get remindersCancel => 'إلغاء التذكير';

  @override
  String get remindersEmpty => 'لا توجد تذكيرات مجدولة.';

  @override
  String get remindersPermission => 'اسمح بإشعارات التطبيق في إعدادات الجهاز.';

  @override
  String get remindersDisabled => 'فعّل الإشعارات في التفضيلات لجدولة تذكير.';

  @override
  String get remindersFutureDate => 'اختر تاريخًا ووقتًا في المستقبل.';

  @override
  String get remindersError => 'تعذّر تحديث التذكيرات.';

  @override
  String dateRangeReminder(String date, String time) {
    return '$date عند $time';
  }

  @override
  String get settingsProfileIntro =>
      'تعرض هذه الصفحة ملفك الشخصي وتفضيلاتك المحفوظة.';

  @override
  String get settingsSaveProfileError => 'تعذّر حفظ الملف الشخصي.';

  @override
  String get settingsSavePreferencesError => 'تعذّر حفظ التفضيلات.';

  @override
  String get statisticsExport => 'تصدير البيانات';

  @override
  String get statisticsPdfExport => 'تصدير الدرجات والإحصاءات بصيغة PDF';

  @override
  String get statisticsPdfSaved => 'تم حفظ تقرير PDF.';

  @override
  String get statisticsPdfError => 'تعذّر حفظ ملف PDF.';

  @override
  String get statisticsPdfGrades => 'الدرجات';

  @override
  String get statisticsCompareSelect => 'اختر الوحدات التي تريد مقارنتها.';

  @override
  String get studentInsightsTitle => 'تحليلاتي الذكية';

  @override
  String get studentInsightsPriorities => 'أولويات المراجعة';

  @override
  String get studentInsightsPerformance => 'نتائجي القادمة';

  @override
  String get studentInsightsProfile => 'ملف تعلمي';

  @override
  String get studentInsightsAdvice => 'نصائحي المخصصة';

  @override
  String get studentInsightsLoadError => 'تعذّر تحميل تحليلاتك الآن.';

  @override
  String get studentInsightsNoModules => 'أضف مادة للبدء.';

  @override
  String get studentInsightsNoGrades => 'لم تُسجّل أي درجات بعد.';

  @override
  String get studentInsightsNeedMoreGrades =>
      'تحتاج إلى درجتين على الأقل في المادة للحصول على مؤشر.';

  @override
  String get studentInsightsPriorityNote =>
      'هذا مؤشر لتنظيم المراجعة، وليس تنبؤًا بالرسوب.';

  @override
  String get studentInsightsPriorityHigh => 'أولوية مرتفعة';

  @override
  String get studentInsightsPriorityMedium => 'أولوية متوسطة';

  @override
  String get studentInsightsPriorityLow => 'أولوية منخفضة';

  @override
  String studentInsightsCurrentAverage(String value) {
    return 'المعدل الحالي: $value';
  }

  @override
  String get studentInsightsHighExplanation =>
      'ضع هذه المادة في مقدمة خطة مراجعتك.';

  @override
  String get studentInsightsMediumExplanation =>
      'خصّص وقتًا لمراجعة هذه المادة.';

  @override
  String get studentInsightsLowExplanation =>
      'يمكنك مراجعة هذه المادة بعد الأولويات الأخرى.';

  @override
  String get studentInsightsHighAdvice =>
      'راجع أصعب المفاهيم وأعد حلّ تمرين مصحّح.';

  @override
  String get studentInsightsMediumAdvice =>
      'خطّط لمراجعة قصيرة واختبر فهمك ببعض التمارين.';

  @override
  String get studentInsightsLowAdvice =>
      'حافظ على مكتسباتك بالمراجعة المنتظمة.';

  @override
  String get studentInsightsNextGrade => 'الدرجة القادمة المقدّرة';

  @override
  String get studentInsightsEstimate => 'تقدير وليس درجة مؤكدة.';

  @override
  String get studentInsightsPredictionError =>
      'تعذّر تحميل التقدير لهذه المادة.';

  @override
  String get studentInsightsPredictionUnavailable =>
      'لا يوجد تقدير متاح لهذه المادة حاليًا.';

  @override
  String get studentInsightsRecentGrades => 'أحدث الدرجات من الأقدم إلى الأحدث';

  @override
  String get studentInsightsTrendStable => 'لم تتغيّر درجتك الأخيرة.';

  @override
  String studentInsightsTrendUp(String value) {
    return 'ارتفعت درجتك الأخيرة بمقدار $value من 20.';
  }

  @override
  String studentInsightsTrendDown(String value) {
    return 'انخفضت درجتك الأخيرة بمقدار $value من 20.';
  }

  @override
  String get studentInsightsSimilarModules =>
      'نتائجك وعادات دراستك متشابهة جدًا لتكوين مجموعات مختلفة.';

  @override
  String get studentInsightsNeedMoreModules =>
      'سجّل درجات في عدة مواد لمقارنة أنماطها.';

  @override
  String get studentInsightsProfileNote =>
      'تجمع هذه المجموعات المواد المتشابهة، ولا تقيّم قدراتك.';

  @override
  String get studentInsightsNoSessions => 'لم تُسجّل جلسات دراسة لهذه المواد.';

  @override
  String get studentInsightsGroupReview => 'نتائج تحتاج إلى تحسين';

  @override
  String get studentInsightsGroupSolid => 'نتائج جيدة';

  @override
  String get studentInsightsGroupConsolidate => 'نتائج تحتاج إلى ترسيخ';

  @override
  String studentInsightsGroupAverage(String value) {
    return 'متوسط درجات المواد: $value';
  }

  @override
  String get studentInsightsGroupLowerStudy =>
      'وقت الدراسة المسجّل لكل تقييم أقل من المجموعات الأخرى.';

  @override
  String get studentInsightsGroupHigherStudy =>
      'وقت الدراسة المسجّل لكل تقييم أكثر من المجموعات الأخرى.';

  @override
  String get studentInsightsGroupNoStudy =>
      'لم تُسجّل جلسات دراسة في هذه المجموعة.';

  @override
  String get studentInsightsGroupIntermediateStudy =>
      'وقت الدراسة لكل تقييم يقع بين أوقات المجموعات الأخرى.';

  @override
  String get studentInsightsGroupComparableStudy =>
      'وقت الدراسة المسجّل لكل تقييم قريب من المجموعات الأخرى.';

  @override
  String get studentInsightsGroupLowerLabel => 'وقت دراسة أقل لكل تقييم';

  @override
  String get studentInsightsGroupHigherLabel => 'وقت دراسة أكثر لكل تقييم';

  @override
  String get studentInsightsGroupNoStudyLabel => 'بلا جلسات مسجّلة';

  @override
  String get studentInsightsAdviceError => 'تعذّر تحميل نصائحك الآن.';

  @override
  String get studentInsightsNoAdvice => 'لا توجد نصائح مخصصة لعرضها الآن.';

  @override
  String get revisionTitle => 'مساحة المراجعة';

  @override
  String get revisionDesc => 'التخطيط وبومودورو واختبارات PDF والمدرب';

  @override
  String get revisionCancel => 'إلغاء';

  @override
  String get revisionDelete => 'حذف';

  @override
  String get revisionRelated => 'سيتم حذف النتائج المرتبطة أيضًا.';

  @override
  String get revisionFinal => 'لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get revisionExam => 'امتحان';

  @override
  String get revisionEnd => 'النهاية';

  @override
  String get revisionStart => 'البداية';

  @override
  String get revisionEdit => 'تعديل';

  @override
  String get revisionNewExam => 'امتحان جديد';

  @override
  String get revisionNewTerm => 'فصل دراسي جديد';

  @override
  String get revisionExamTitle => 'عنوان الامتحان';

  @override
  String get revisionTermName => 'اسم الفصل الدراسي';

  @override
  String get revisionSave => 'حفظ';

  @override
  String get revisionAdd => 'إضافة';

  @override
  String get revisionAddTerm => 'إضافة فصل دراسي';

  @override
  String get revisionNeedModule =>
      'أنشئ مادة في تبويب المواد قبل إضافة امتحانات.';

  @override
  String get revisionAddExam => 'إضافة امتحان';

  @override
  String get revisionFree => 'جلسة بومودورو حرة';

  @override
  String get revisionResumeSession => 'العودة إلى جلستي';

  @override
  String revisionBegin(int minutes) {
    return 'ابدأ · $minutes د';
  }

  @override
  String get revisionWeek => 'الأيام السبعة القادمة';

  @override
  String get revisionCriteria =>
      'تتحدد الأولويات حسب المواعيد والمعاملات والنقط والأخطاء ووقت الدراسة.';

  @override
  String get revisionGoal => 'حققت هدف اليوم. خذ استراحة.';

  @override
  String get revisionNoPlan =>
      'أضف امتحانًا قادمًا في جدول المواعيد لإنشاء خطة.';

  @override
  String get revisionGemini => 'إنشاء تمارين باستخدام Gemini';

  @override
  String get revisionConsent =>
      'هل تريد إرسال مقتطفات من الملف المختار إلى Gemini لإنشاء أسئلة وشروحات؟ استخدم فقط ملفات غير سرية ومصرح بمشاركتها.';

  @override
  String get revisionContinue => 'متابعة';

  @override
  String get revisionLimit => 'الحد الأقصى لحجم الملف 5 ميغابايت.';

  @override
  String get revisionExercises => 'تمارين من الدرس';

  @override
  String get revisionPdfInfo =>
      'ملف PDF نصي حتى 5 ميغابايت و100 صفحة. يحتفظ الخادم بالتمارين وحلولها. الاستيراد العادي محلي.';

  @override
  String get revisionFirst => 'أضف مادة أولًا.';

  @override
  String get revisionImport => 'استيراد PDF';

  @override
  String get revisionDisabled =>
      'توليد الأسئلة بالذكاء الاصطناعي معطل على الخادم.';

  @override
  String get revisionQuiz => 'اختبار قصير';

  @override
  String get revisionFlash => 'بطاقات المراجعة';

  @override
  String get revisionMock => 'امتحان تجريبي';

  @override
  String get revisionAdvice => 'نصيحة مخصصة';

  @override
  String get revisionSend =>
      'هل تريد إرسال وقت الدراسة وعدد المحاولات ونسبة النجاح وأدنى معدل والمدة المتبقية للامتحان إلى Gemini؟ لن تُرسل الأسماء أو محتويات الملف.';

  @override
  String get revisionAsk => 'اطلب';

  @override
  String get revisionSummary => 'حصيلة آخر 7 أيام';

  @override
  String get revisionNextAction => 'الخطوة التالية';

  @override
  String get revisionNeedData => 'أضف نقطًا أو امتحانًا لمعرفة الأولويات.';

  @override
  String get revisionMistakes => 'راجع أخطاءك بالبطاقات قبل المحاولة من جديد.';

  @override
  String get revisionCoachAi => 'نصيحة ذكية · Gemini';

  @override
  String get revisionResults => 'آخر النتائج';

  @override
  String get revisionNoResults => 'ستظهر هنا اختباراتك وامتحاناتك التجريبية.';

  @override
  String get revisionAgenda => 'المواعيد';

  @override
  String get revisionPlanning => 'الخطة';

  @override
  String get revisionPdf => 'دروس PDF';

  @override
  String get revisionCoach => 'المدرب';

  @override
  String revisionBreak(int minutes) {
    return 'استراحة · $minutes د';
  }

  @override
  String revisionFocus(int minutes) {
    return 'تركيز · $minutes د';
  }

  @override
  String get revisionBreakEnd => 'انتهت الاستراحة';

  @override
  String get revisionFocusEnd => 'انتهت الجلسة';

  @override
  String get revisionPause => 'إيقاف مؤقت';

  @override
  String get revisionResume => 'استئناف';

  @override
  String get revisionNew => 'جلسة جديدة';

  @override
  String get revisionRetrySave => 'إعادة محاولة الحفظ';

  @override
  String get revisionStop => 'إيقاف المؤقت';

  @override
  String get revisionNative =>
      'يستمر المؤقت على أندرويد. عد إلى الخطة لاستئناف جلستك.';

  @override
  String get revisionOpen => 'أبق هذه الشاشة مفتوحة لإتمام الجلسة.';

  @override
  String get revisionSaved => 'حُفظت النتيجة لدى المدرب';

  @override
  String get revisionFinish => 'إنهاء';

  @override
  String get revisionRetry => 'إعادة المحاولة';

  @override
  String get revisionTime =>
      'دقيقة لكل سؤال في المتوسط. يظهر التصحيح في النهاية.';

  @override
  String get revisionFlip => 'اقلب البطاقة';

  @override
  String get revisionCorrect => 'إجابة صحيحة!';

  @override
  String get revisionPrevious => 'السابق';

  @override
  String get revisionNext => 'التالي';

  @override
  String get revisionFailure =>
      'تعذر تنفيذ العملية. تحقق من الاتصال والبيانات.';

  @override
  String get revisionToday => 'جلسات اليوم';

  @override
  String get revisionDaily => 'دقيقة يوميًا';

  @override
  String get revisionOn => 'موعد الامتحان';

  @override
  String get revisionCards => 'بطاقات';

  @override
  String get revisionMinutes => 'دقيقة';

  @override
  String get revisionVs => 'دقيقة مقارنة بالأيام السبعة السابقة';

  @override
  String get revisionRate => 'نسبة النجاح';

  @override
  String get revisionTries => 'محاولات';

  @override
  String get revisionWeak => 'يحتاج إلى تحسين';

  @override
  String get revisionReview => 'راجع';

  @override
  String get revisionRecorded => 'جلسات محفوظة';

  @override
  String get revisionYour => 'إجابتك';

  @override
  String get revisionSolution => 'التصحيح';

  @override
  String get revisionPage => 'الصفحة';

  @override
  String get revisionExpected => 'الإجابة المتوقعة';

  @override
  String get workLength => 'مدة التركيز';

  @override
  String get breakLength => 'مدة الاستراحة';

  @override
  String get reviewAgain => 'مراجعة غدًا';

  @override
  String get reviewKnown => 'تذكّرت الإجابة';

  @override
  String get reviewDone => 'اكتملت المراجعة. موعد البطاقة التالية';

  @override
  String get aiEstimateBasis =>
      'يعتمد النموذج على آخر نقطة والمعدل السابق وترتيب التقييم. قد تقل دقة التقدير عند قلة النقاط أو تغيّر مستوى الصعوبة.';

  @override
  String get revisionCascade =>
      'سيتم أيضًا حذف الامتحانات وبطاقات المراجعة والنتائج المرتبطة.';

  @override
  String get timerRemaining => 'الوقت المتبقي';

  @override
  String revisionDeleteCounts(int exams, int decks, int attempts) {
    return 'سيتم حذف الامتحانات ($exams) ومجموعات البطاقات ($decks) والمحاولات ($attempts) نهائيًا.';
  }
}
