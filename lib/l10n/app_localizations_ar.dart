// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get welcomeTitle => 'موعد التجميل الجاي على بُعد لمسة.';

  @override
  String get welcomeAction => 'احجز موعد';

  @override
  String get poweredBy => 'بدعم من';

  @override
  String get chooseShopTitle => 'اختار صالون';

  @override
  String get shopMapTab => 'الخريطة';

  @override
  String get shopListTab => 'القائمة';

  @override
  String get shopMapNoLocations =>
      'حتى صالون ما حطّش موقعو توّا. تنجّم تشوفهم في القائمة.';

  @override
  String get shopMapUnlocated => 'صالونات من غير موقع على الخريطة';

  @override
  String get shopMapFitAll => 'ورّي المواقع الكل';

  @override
  String get shopMapOpenShop => 'شوف الصالون';

  @override
  String get mapChooseSalon => 'اختار صالون';

  @override
  String get mapOnMap => 'على الخريطة';

  @override
  String get mapNearby => 'القراب منك';

  @override
  String get mapLocationOff => 'حل الـ GPS باش تشوف الصالونات القراب منك.';

  @override
  String get mapSettings => 'الإعدادات';

  @override
  String get mapMyPosition => 'البلاصة متاعي';

  @override
  String get nearbyShops => 'صالونات قريبة';

  @override
  String get view => 'شوف';

  @override
  String get reserve => 'احجز';

  @override
  String get salonsLabel => 'صالونات';

  @override
  String get barbersLabel => 'حلاقين';

  @override
  String get tagline => 'احجز كرسيك. نظّم نهارك.';

  @override
  String get loginEyebrow => 'تونس • الحجز';

  @override
  String get loginPromise => 'موعدك في الوقت المحدد.';

  @override
  String get loginTitleStart => 'موعدك ';

  @override
  String get loginTitleGreen => 'في ';

  @override
  String get loginTitleWarm => 'الوقت المحدد.';

  @override
  String get loginSubtitle => 'سجّل الدخول لحجز موعد أو إدارة صالونك.';

  @override
  String get loginForgotShort => 'نسيت؟';

  @override
  String get loginFooterPrompt => 'جديد على GoBarber؟';

  @override
  String get loginCreateAccount => 'أنشئ حساب';

  @override
  String get signIn => 'دخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة السر';

  @override
  String get haveAccount => 'عندي حساب';

  @override
  String get newCustomer => 'جديد؟ أنشئ حساب';

  @override
  String get demoAccounts => 'حسابات تجريبية (للتطوير فقط)';

  @override
  String get roleCustomer => 'حريف';

  @override
  String get roleEmployee => 'حلّاق';

  @override
  String get roleOwner => 'صاحب الصالون';

  @override
  String get rolePlatformAdmin => 'إدارة المنصة';

  @override
  String get language => 'اللغة';

  @override
  String get languageFr => 'Français';

  @override
  String get languageAr => 'العربية';

  @override
  String get profileActiveAccount => 'حساب نشط';

  @override
  String get profilePersonalInfo => 'المعلومات الشخصية';

  @override
  String get profileAccount => 'الحساب';

  @override
  String get profileAccountSalon => 'الحساب والصالون';

  @override
  String get profileSaveSuccess => 'تم تحديث الملف الشخصي بنجاح.';

  @override
  String get copySalonId => 'نسخ معرّف الصالون';

  @override
  String get profileTitle => 'ملفي الشخصي';

  @override
  String get profileName => 'الاسم الكامل';

  @override
  String get profileEmail => 'البريد الإلكتروني';

  @override
  String get profileRole => 'الدور';

  @override
  String get profileShop => 'الصالون';

  @override
  String get profilePhoto => 'إضافة أو تغيير الصورة الشخصية';

  @override
  String get profilePhotoSaved => 'تم تحديث الصورة الشخصية.';

  @override
  String get profileSaved => 'تم تحديث الملف الشخصي.';

  @override
  String get profileDemoReadOnly => 'ملفات التجربة للقراءة فقط.';

  @override
  String get profileNameRequired => 'اكتب اسمًا من حرف إلى 80 حرفًا.';

  @override
  String completedAppointments(int count) {
    return '$count مواعيد مكتملة';
  }

  @override
  String get loyaltyTitle => 'برنامج الوفاء';

  @override
  String get loyaltyOfferSummary => 'خدمة مجانية / كل 50 موعد';

  @override
  String loyaltyProgress(int current, int goal) {
    return '$current / $goal';
  }

  @override
  String loyaltyRemaining(int count) {
    return 'باقي $count مواعيد';
  }

  @override
  String loyaltyEarned(int count) {
    return 'تم كسب $count خدمات مجانية';
  }

  @override
  String get loyaltyNextReward => 'المكافأة الجاية: خدمة مجانية';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get usersTitle => 'المستخدمون';

  @override
  String get usersSearchHint => 'ابحث بالاسم أو البريد الإلكتروني أو الدور…';

  @override
  String get usersEmpty => 'ما لقينا حتى مستخدم.';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String get signOut => 'خروج';

  @override
  String get signOutConfirm => 'متأكد تحب تخرج؟';

  @override
  String get retry => 'عاود جرّب';

  @override
  String get errWrongCredentials => 'الإيميل ولا كلمة السر غالطين.';

  @override
  String get errInvalidInput =>
      'المعطيات غالطة ولا الإيميل مستعمل. ثبّت في الخانات (إيميل صحيح، كلمة سر من 6 حروف على الأقل).';

  @override
  String get errBarberNotLinked =>
      'لازم الحلاق يقبل الدعوة متاعك قبل. باش تزيد روحك، استعمل الإيميل متاعك.';

  @override
  String get errSlotTaken => 'الموعد هذا تحجز توّا.';

  @override
  String get errUnknown => 'صار مشكل. عاود جرّب.';

  @override
  String get navExplore => 'اكتشف';

  @override
  String get navAppointments => 'المواعيد';

  @override
  String get navProfile => 'حسابي';

  @override
  String get titleAppointments => 'مواعيدي';

  @override
  String hello(String name) {
    return 'مرحبا $name';
  }

  @override
  String get findBarber => 'لوّج على حلّاقك';

  @override
  String get findShops => 'اكتشف الصالونات';

  @override
  String get exploreHeadlineStart => 'اختار قصّتك، ';

  @override
  String get exploreHeadlineEnd => 'من غير استنّى.';

  @override
  String get exploreSearchHint => 'صالون، حلاق ولا حيّ...';

  @override
  String get quickRebook => 'عاود احجز بكبسة';

  @override
  String get salonsNearby => 'صالونات قريبة ليك';

  @override
  String get searchShopsHint => 'فتّش على صالون بالاسم ولا بالمدينة...';

  @override
  String get noShops => 'ما لقيناش صالونات ناشطة.';

  @override
  String get shopDetails => 'معلومات الصالون';

  @override
  String get shopUnavailable => 'الصالون هذا ما عادش متاح.';

  @override
  String get shopLocationTitle => 'عنوان وموقع الصالون';

  @override
  String get shopLocationPrompt =>
      'أضف عنوان صالونك لمساعدة الحرفاء على العثور عليه.';

  @override
  String get editShopLocation => 'تعديل الموقع';

  @override
  String get shopAddressLabel => 'العنوان الكامل';

  @override
  String get shopLocationInstructions =>
      'اضغط على الخريطة لوضع العلامة في موقع الصالون.';

  @override
  String get shopLocationRequired => 'أدخل العنوان واختر الموقع على الخريطة.';

  @override
  String get shopLocationSaved => 'تم حفظ عنوان الصالون.';

  @override
  String get shopDescriptionUnavailable => 'ما فماش وصف متاح.';

  @override
  String get services => 'الخدمات';

  @override
  String get tariffs => 'الأسعار';

  @override
  String get barbers => 'الحلاقين';

  @override
  String get noActiveServices => 'ما فماش خدمات ناشطة توّا.';

  @override
  String get noActiveBarbers => 'ما فماش حلاقين ناشطين توّا.';

  @override
  String get searchHint => 'لوّج على حلّاق ولا صالون...';

  @override
  String fromPrice(String price) {
    return 'من $price';
  }

  @override
  String nextSlot(String when) {
    return 'أقرب موعد: $when';
  }

  @override
  String get fullyBooked => 'كل المواعيد محجوزة السيمانة هاذي';

  @override
  String get viewSlots => 'شوف المواعيد';

  @override
  String get noBarber => 'ما لقينا حتى حلّاق.';

  @override
  String rating(String rating, int count) {
    return '★ $rating ($count تقييم)';
  }

  @override
  String get selectService => 'اختار خدمة واحدة ولا زوز';

  @override
  String get serviceSelectionLimit =>
      'تنجم تختار حتى زوز خدمات، بمجموع أقصاه 60 دقيقة.';

  @override
  String get bookAppointment => 'احجز موعد';

  @override
  String get chooseDate => 'اختار النهار';

  @override
  String get availableTime => 'الأوقات الفارغة';

  @override
  String get noOpenings => 'ما فما حتى وقت فارغ في النهار هذا.';

  @override
  String minutesShort(int minutes) {
    return '$minutes دق';
  }

  @override
  String get pickATime => 'اختار وقت';

  @override
  String confirmBooking(String price, String when) {
    return 'تأكيد • $price • $when';
  }

  @override
  String booked(String when, String name) {
    return 'تم الحجز $when مع $name';
  }

  @override
  String tabUpcoming(int count) {
    return 'القادمة ($count)';
  }

  @override
  String tabPast(int count) {
    return 'السابقة ($count)';
  }

  @override
  String get noUpcoming => 'ما عندك حتى موعد جاي.';

  @override
  String queueAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حرفاء وصلوا قبلك',
      two: 'زوز حرفاء وصلوا قبلك',
      one: 'حريف واحد وصل قبلك',
      zero: 'ما فما حتى حريف وصل قبلك',
    );
    return '$_temp0';
  }

  @override
  String appointmentTimeRemaining(int hours, int minutes) {
    return 'الوقت قبل الموعد: $hours س و $minutes د';
  }

  @override
  String get appointmentStarting => 'موعدك مفروض يبدأ توّة.';

  @override
  String get queueUnavailable => 'ما نجموش نجيبو ترتيبك في الصف توّة.';

  @override
  String get noHistory => 'ما عندك حتى موعد قبل.';

  @override
  String get noAppointmentsForFilter => 'ما فما حتى موعد يوافق التصفية هاذي.';

  @override
  String get rateShop => 'قيّم الصالون';

  @override
  String get rateShopPrompt => 'كيفاش كانت تجربتك؟';

  @override
  String get submitRating => 'ابعث التقييم';

  @override
  String get close => 'إغلاق';

  @override
  String get shopRatingSaved => 'شكراً على تقييمك للصالون.';

  @override
  String yourShopRating(int rating) {
    return 'تقييمك للصالون: $rating/5';
  }

  @override
  String get confirmedSession => 'موعد مؤكّد';

  @override
  String sessionDetails(String service, int minutes, String price) {
    return '$service • $minutes دق • $price (الدفع في الصالون)';
  }

  @override
  String withBarber(String name) {
    return 'مع $name';
  }

  @override
  String get cancelAppointment => 'إلغاء الموعد';

  @override
  String get rebook => 'احجز عاود';

  @override
  String get mySchedule => 'برنامجي';

  @override
  String get statBooked => 'محجوز';

  @override
  String get statEstDaily => 'المداخيل المتوقعة';

  @override
  String get statOpenings => 'أوقات فارغة';

  @override
  String nClients(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حرفاء',
      two: 'زوز حرفاء',
      one: 'حريف واحد',
      zero: 'ما فما حتى حريف',
    );
    return '$_temp0';
  }

  @override
  String get nextInChair => 'الجاي على الكرسي';

  @override
  String get inTheChair => 'على الكرسي';

  @override
  String get checkIn => 'وصل';

  @override
  String get complete => 'كمّل';

  @override
  String get cancel => 'إلغاء';

  @override
  String get timeline => 'برنامج النهار';

  @override
  String get noAppointmentsDay => 'ما فما حتى موعد في النهار هذا.';

  @override
  String get noBarberProfile => 'ما فما حتى بروفيل حلّاق مربوط بالحساب هذا.';

  @override
  String get statusConfirmed => 'مؤكّد';

  @override
  String get statusCheckedIn => 'على الكرسي';

  @override
  String get statusCompleted => 'مكتمل';

  @override
  String get statusPending => 'في الانتظار';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get acceptBooking => 'أقبل';

  @override
  String get rejectBooking => 'أرفض';

  @override
  String bookingRequests(int count) {
    return 'طلبات الحجز ($count)';
  }

  @override
  String bookingRequested(String when, String name) {
    return 'تبعث طلبك ليوم $when مع $name';
  }

  @override
  String get statusCancelled => 'ملغى';

  @override
  String get ownerTitle => 'صالوني';

  @override
  String get ownerRevenueToday => 'مداخيل اليوم';

  @override
  String get ownerVsYesterday => 'مقارنة بالبارح';

  @override
  String ownerCompletedServices(int count) {
    return '$count خدمات مدفوعة';
  }

  @override
  String get ownerLiveSeats => 'الخدمة توّة';

  @override
  String get ownerTodayQueue => 'مواعيد اليوم';

  @override
  String get ownerFree => 'فارغ';

  @override
  String get ownerFilterAll => 'الكل';

  @override
  String get agendaSlots => 'المواعيد';

  @override
  String agendaCount(int count) {
    return '$count موعد';
  }

  @override
  String get ownerTeamTitle => 'الفريق';

  @override
  String ownerActiveBarbers(int count) {
    return '$count حلاقين نشطين';
  }

  @override
  String ownerServiceCount(int count) {
    return '$count خدمات';
  }

  @override
  String ownerReservationsCount(int count) {
    return '$count موعد';
  }

  @override
  String get ownerAvailable => 'متاح';

  @override
  String get ownerBusy => 'مشغول';

  @override
  String get ownerInviteShort => 'دعوة';

  @override
  String get ownerAddServiceShort => 'خدمة';

  @override
  String get ownerEditShop => 'تعديل الصالون';

  @override
  String get ownerEditShopSubtitle => 'الصور والعنوان وساعات العمل';

  @override
  String get ownerShopPhotos => 'صور الصالون';

  @override
  String ownerPhotoCount(int count) {
    return '$count / 6 صور';
  }

  @override
  String get ownerAddPhoto => 'إضافة';

  @override
  String get ownerShopIdentity => 'الهوية';

  @override
  String get ownerShopPresentation => 'نبذة عن الصالون';

  @override
  String get ownerShopAddress => 'العنوان';

  @override
  String get ownerShopHours => 'ساعات العمل';

  @override
  String get ownerShopOpening => 'الافتتاح';

  @override
  String get ownerShopClosing => 'الإغلاق';

  @override
  String get ownerHoursUnavailable => 'ساعات عمل الصالون غير مسجلة.';

  @override
  String get ownerShopSaved => 'تم تحديث معلومات الصالون.';

  @override
  String get ownerPhotosSaved => 'تم تحديث صور الصالون.';

  @override
  String get ownerPhotoUploadFailed => 'تعذّر رفع الصور. أعد المحاولة.';

  @override
  String get navOverview => 'نظرة عامة';

  @override
  String get navAgenda => 'الجدول';

  @override
  String get navPlanning => 'البرنامج';

  @override
  String get navPhotos => 'الصور';

  @override
  String get employeeProfileTitle => 'ملفي الشخصي';

  @override
  String get employeePersonalInfo => 'المعلومات الشخصية';

  @override
  String get employeeAccount => 'الحساب';

  @override
  String employeeRoleShop(String shopName) {
    return 'حلاق • $shopName';
  }

  @override
  String get declineAppointmentConfirmation => 'هل تريد رفض هذا الموعد؟';

  @override
  String get previousDay => 'اليوم السابق';

  @override
  String get nextDay => 'اليوم التالي';

  @override
  String get appointmentActions => 'خيارات الموعد';

  @override
  String get navBarbers => 'الحلّاقة';

  @override
  String get navServices => 'الخدمات';

  @override
  String get navTariffs => 'الأسعار';

  @override
  String get statCustomers => 'الحرفاء';

  @override
  String get statBarbers => 'الحلّاقة';

  @override
  String get statBookings => 'الحجوزات';

  @override
  String get statRevenue => 'المداخيل';

  @override
  String get latestAppointments => 'آخر المواعيد';

  @override
  String get newBarber => 'حلّاق جديد';

  @override
  String get newService => 'خدمة جديدة';

  @override
  String get editEmployee => 'تعديل الموظف';

  @override
  String get editService => 'تعديل الخدمة';

  @override
  String get editShopSchedule => 'توقيت الصالون';

  @override
  String get editDayOff => 'تعديل يوم الراحة';

  @override
  String get dayOffPolicy => 'نظام يوم الراحة';

  @override
  String get dayOffAllShop => 'نفس النهار للصالون الكل';

  @override
  String get dayOffPerBarber => 'نهار راحة لكل حلاق';

  @override
  String get fieldOpenTime => 'وقت الفتح';

  @override
  String get fieldCloseTime => 'وقت الإغلاق';

  @override
  String get fieldDayOff => 'يوم الراحة الأسبوعي';

  @override
  String get noDayOff => 'بدون';

  @override
  String get invalidSchedule => 'وقت الإغلاق لازم يكون بعد وقت الفتح.';

  @override
  String get fieldName => 'الاسم';

  @override
  String get fieldSpecialty => 'الاختصاص';

  @override
  String get fieldShop => 'الصالون';

  @override
  String get fieldMinutes => 'المدة (دقائق)';

  @override
  String get fieldPrice => 'السعر (د.ت)';

  @override
  String get add => 'زيد';

  @override
  String get platformTitle => 'إدارة المنصة';

  @override
  String get platformSoon =>
      'أدوات إدارة المنصة (قبول الصالونات، المراجعة، الإحصائيات) جايين في مرحلة جاية.';

  @override
  String whenToday(String time) {
    return 'اليوم، $time';
  }

  @override
  String whenTomorrow(String time) {
    return 'غدوة، $time';
  }

  @override
  String whenOther(String date, String time) {
    return '$date، $time';
  }

  @override
  String get forgotPassword => 'نسيت كلمة السر؟';

  @override
  String get resetTitle => 'إعادة تعيين كلمة السر';

  @override
  String get resetIntro =>
      'اكتب الإيميل متاعك وباش نبعثولك رابط باش تختار كلمة سر جديدة.';

  @override
  String get resetSend => 'ابعث الرابط';

  @override
  String get resetSent =>
      'إذا فما حساب بالإيميل هذا، تبعثلو رابط إعادة التعيين. شوف زادة في الرسائل غير المرغوب فيها.';

  @override
  String get backToSignIn => 'رجوع للدخول';

  @override
  String get passwordRules => '8 خانات على الأقل، فيهم حرف ورقم.';

  @override
  String get fieldRequired => 'الخانة هاذي لازمة.';

  @override
  String get fieldInvalidEmail => 'الإيميل موش صحيح.';

  @override
  String get fieldNameShort => 'الاسم قصير برشا.';

  @override
  String get fieldPasswordShort => '8 خانات على الأقل.';

  @override
  String get fieldPasswordWeak => 'لازم فيها حرف ورقم.';

  @override
  String get errInvalidEmail => 'الإيميل موش صحيح.';

  @override
  String get errWeakPassword =>
      'كلمة السر ضعيفة: 8 خانات على الأقل، فيها حرف ورقم.';

  @override
  String get errEmailInUse => 'فما حساب بالإيميل هذا من قبل.';

  @override
  String get errNetwork => 'مشكل في الكونيكسيون. ثبّت في الإنترنت متاعك.';

  @override
  String get errTooMany => 'برشا محاولات. عاود جرّب مبعد.';

  @override
  String get errUserDisabled => 'الحساب هذا موقوف.';

  @override
  String get errUnavailable => 'الدخول موش متاح على المنصة هاذي.';

  @override
  String verifyBanner(String email) {
    return 'أكّد الإيميل متاعك ($email) باش نحميو حسابك.';
  }

  @override
  String get verifyResend => 'عاود ابعث الإيميل';

  @override
  String get verifyRefresh => 'تأكدت';

  @override
  String get verifySent => 'تبعث إيميل التأكيد.';

  @override
  String get verifyNotYet => 'باقي ما تأكدش.';

  @override
  String get ownerRegisterLink => 'عندك صالون؟ سجّلو';

  @override
  String get ownerRegisterTitle => 'سجّل صالونك';

  @override
  String get ownerRegisterIntro =>
      'اعمل حساب صاحب صالون. الصالون يتفعّل بعد ما فريق GoBarber يراجعو.';

  @override
  String get registrationCustomerEyebrow => 'حساب حريف';

  @override
  String get registrationCustomerHeadlineStart => 'اعمل حسابك';

  @override
  String get registrationCustomerHeadlineEnd => 'في 30 ثانية.';

  @override
  String get registrationCustomerDescription =>
      'احجز عند الحلاق متاعك وتابع مواعيدك من غير ما تستنى.';

  @override
  String get registrationOwnerEyebrow => 'فضاء صاحب الصالون';

  @override
  String get registrationOwnerAccountStep => 'حساب صاحب الصالون';

  @override
  String get registrationOwnerShopStep => 'صالونك';

  @override
  String get registrationOwnerApprovalNote =>
      'المراجعة تصير في ظرف 24 ساعة من فريق GoBarber.';

  @override
  String get registrationNameHint => 'مثال: أمين الخليفي';

  @override
  String get registrationEmailHint => 'amine.khelifi@gmail.com';

  @override
  String get registrationOwnerNameHint => 'مثال: ياسين بن عمر';

  @override
  String get registrationOwnerEmailHint => 'contact@salon-menzah.tn';

  @override
  String get registrationShopNameHint => 'مثال: Barber House El Menzah';

  @override
  String get registrationCityHint => 'مثال: تونس، المنزه 6';

  @override
  String get registrationPhoneHint => '+216 54 321 098';

  @override
  String get shopName => 'اسم الصالون';

  @override
  String get shopCity => 'المدينة';

  @override
  String get shopPhone => 'التلفون';

  @override
  String get ownerSubmit => 'ابعث الطلب';

  @override
  String get ownerPendingTitle => 'طلبك تحت المراجعة';

  @override
  String get ownerPendingBody =>
      'الصالون متاعك يتفعّل كي يراجعو فريق GoBarber. ارجع هنا بعد شوية وحدّث الحالة.';

  @override
  String get ownerRejectedTitle => 'الطلب ترفض';

  @override
  String get ownerRejectedBody => 'طلبك ما تقبلش. اتصل بالدعم باش تعرف أكثر.';

  @override
  String get ownerCheckStatus => 'حدّث الحالة';

  @override
  String get ownerStillPending => 'مازال في انتظار المراجعة.';

  @override
  String get applicationsTitle => 'طلبات الصالونات';

  @override
  String get applicationsEmpty => 'ما فما حتى طلب في الانتظار.';

  @override
  String get approve => 'وافق';

  @override
  String get reject => 'ارفض';

  @override
  String get platformDemoNote => 'حساب تجريبي: ما فما حتى طلب حقيقي للمراجعة.';

  @override
  String get fieldInvalidPhone => 'نمرة التلفون موش صحيحة.';

  @override
  String get errPermissionDenied => 'العملية هاذي موش مسموحة لحسابك.';

  @override
  String get errProfileMissing =>
      'ملف الحساب موش موجود. تثبّت من إعدادات الحساب.';

  @override
  String get errProfileInvalid => 'ملف الحساب ناقص أو غير صالح.';

  @override
  String get errEmployeeMembershipMissing =>
      'ما لقيناش عضوية موظف نشيطة في الصالون هذا.';

  @override
  String get errEmployeeMembershipInactive =>
      'عضوية الموظف في الصالون هذا ما عادش نشيطة.';

  @override
  String get errAlreadyApplied => 'فما طلب موجود من قبل لهذا الحساب.';

  @override
  String get pendingInvitationsTitle => 'دعوات في الانتظار';

  @override
  String get unlinkedAccountLabel => 'بلا حساب';

  @override
  String get inviteEmployeeTitle => 'ادعو موظف';

  @override
  String get inviteEmailHint => 'إيميل الموظف';

  @override
  String get inviteEmployeeType => 'نوع الموظف';

  @override
  String get employeeTypeBarber => 'حلاق';

  @override
  String get employeeTypeNonBarber => 'موظف غير حلاق';

  @override
  String get employmentInvitation => 'دعوة للعمل';

  @override
  String get invitationAccepted => 'مقبولة';

  @override
  String get invitationNeedsReview =>
      'يلزم الصالون يراجع الدعوة القديمة ويعاود يبعثها.';

  @override
  String get inviteSend => 'ابعث الدعوة';

  @override
  String get inviteSent => 'الدعوة تبعثت.';

  @override
  String get inviteNoShop => 'ما فما حتى صالون مرتبط بهذا الحساب.';

  @override
  String get invStatusPending => 'في الانتظار';

  @override
  String get invStatusAccepted => 'مقبولة';

  @override
  String get invStatusRevoked => 'ملغاة';

  @override
  String get invStatusExpired => 'منتهية';

  @override
  String get inviteRevoke => 'إلغاء';

  @override
  String get invitesEmpty => 'ما بعثت حتى دعوة.';

  @override
  String get myInvitationsTitle => 'دعواتي';

  @override
  String get myInvitationsEmpty => 'ما فما حتى دعوة في الانتظار.';

  @override
  String get inviteAccept => 'اقبل';

  @override
  String get inviteVerifyFirst =>
      'أكّد الإيميل متاعك أول باش تشوف الدعوات وتقبلها.';

  @override
  String get bookingUnavailable => 'الحجز عبر الإنترنت معطّل مؤقتًا.';

  @override
  String get errInvitationUnavailable => 'الدعوة هاذي ما عادش موجودة.';

  @override
  String get accountTypeQuestion => 'كيفاش باش تستعمل GoBarber؟';

  @override
  String get accountTypeCustomerHint => 'نلوّج على صالون ونحجز.';

  @override
  String get accountTypeEmployee => 'الانضمام لصالون';

  @override
  String get employeeSignupTitle => 'الانضمام لصالون';

  @override
  String get accountTypeBarberHint => 'اعمل حسابك وبعد اقبل دعوة صاحب الصالون.';

  @override
  String get accountTypeOwner => 'حجّام وعندي صالون';

  @override
  String get accountTypeOwnerHint => 'نسجّل صالوني ونسيّرو.';

  @override
  String get barberRegisterIntro =>
      'حسابك يبدأ بدور حريف. اطلب من صاحب الصالون يبعثلك دعوة، أكّد الإيميل وبعد اقبلها. وقتها تنضم للفريق بالنوع اللي يختارو صاحب الصالون.';

  @override
  String get notifySuccessTitle => 'تمّت';

  @override
  String get notifyErrorTitle => 'صار مشكل';

  @override
  String get notifyWarningTitle => 'رد بالك';

  @override
  String get notifyInfoTitle => 'معلومة';

  @override
  String get bookingTitle => 'الحجز';

  @override
  String get confirmAction => 'أكّد';

  @override
  String get bookingDone => 'تمّ';

  @override
  String get bookingDateTime => 'التاريخ والوقت';

  @override
  String get portfolioTitle => 'أعماله';

  @override
  String get reviewsTitle => 'الآراء';

  @override
  String get noPortfolio => 'ما فماش تصاور توّا.';

  @override
  String get noReviews => 'ما فماش آراء توّا.';

  @override
  String get appointmentsSubtitle => 'تابع مواعيدك الجاية وتاريخ مواعيدك';

  @override
  String get payOnSite => '(الدفع في Salon)';

  @override
  String get waitingIn => 'بعد';

  @override
  String get dateTitle => 'النهار';

  @override
  String get todayLabel => 'اليوم';

  @override
  String get tomorrowLabel => 'غدوة';

  @override
  String get hoursShort => 'س';

  @override
  String get personAhead => 'شخص قبلك';

  @override
  String get peopleAhead => 'أشخاص قبلك';

  @override
  String get chooseTimePrompt => 'اختار ساعة';

  @override
  String get barberReserveTab => 'احجز';

  @override
  String get barberCutsTab => 'قصّات';

  @override
  String get barberServicesTitle => 'الخدمات';

  @override
  String get barberDayTitle => 'النهار';

  @override
  String get barberScheduleTitle => 'التوقيت';

  @override
  String get serviceSelectionHint => 'بحد أقصى زوز';

  @override
  String get portfolioMine => 'خدمتي';

  @override
  String get portfolioAll => 'الكل';

  @override
  String get portfolioFade => 'ديڨرادي';

  @override
  String get portfolioBeard => 'لحية';

  @override
  String get portfolioCut => 'حجامة';

  @override
  String get portfolioAddTitle => 'زيد تصويرة من خدمتك';

  @override
  String get portfolioAddHint => 'الحرفاء باش يشوفوها في البروفيل متاعك.';

  @override
  String get portfolioImport => 'اختار تصويرة';

  @override
  String get portfolioPhotoTitle => 'العنوان';

  @override
  String get portfolioDuration => 'المدة بالدقايق (موش لازم)';

  @override
  String get portfolioSave => 'انشر';

  @override
  String get portfolioDelete => 'امسح';

  @override
  String get portfolioDeleteConfirm => 'تحب تمسح التصويرة هاذي؟';

  @override
  String get portfolioUploadFailed => 'التصويرة ما تبعثتش.';

  @override
  String get portfolioDeleteFailed => 'التصويرة ما تمسحتش.';

  @override
  String get portfolioLoadFailed => 'ما نجمناش نحملو التصاور.';

  @override
  String get portfolioNoCard => 'الصالون مازال ما عملش البطاقة متاعك.';

  @override
  String get scheduleSettings => 'الإعدادات';

  @override
  String get scheduleOpening => 'الحلان';

  @override
  String get scheduleClosing => 'التسكير';

  @override
  String get scheduleWholeShop => 'الصالون الكل';

  @override
  String get scheduleWholeShopHint => 'نفس النهار';

  @override
  String get scheduleByBarber => 'كل حجام وحدو';

  @override
  String get scheduleByBarberHint => 'بالدورة';

  @override
  String get scheduleNoDay => 'حتى نهار';

  @override
  String get scheduleSave => 'سجّل';
}
