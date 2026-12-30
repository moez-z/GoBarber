import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr')
  ];

  /// No description provided for @welcomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre prochain rendez-vous beauté à portée de main.'**
  String get welcomeTitle;

  /// No description provided for @welcomeAction.
  ///
  /// In fr, this message translates to:
  /// **'Prendre rendez-vous'**
  String get welcomeAction;

  /// No description provided for @poweredBy.
  ///
  /// In fr, this message translates to:
  /// **'Propulsé par'**
  String get poweredBy;

  /// No description provided for @chooseShopTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un salon'**
  String get chooseShopTitle;

  /// No description provided for @shopMapTab.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get shopMapTab;

  /// No description provided for @shopListTab.
  ///
  /// In fr, this message translates to:
  /// **'Liste'**
  String get shopListTab;

  /// No description provided for @shopMapNoLocations.
  ///
  /// In fr, this message translates to:
  /// **'Aucun salon n’a encore indiqué son emplacement. Vous pouvez les consulter dans la liste.'**
  String get shopMapNoLocations;

  /// No description provided for @shopMapUnlocated.
  ///
  /// In fr, this message translates to:
  /// **'Salons sans emplacement sur la carte'**
  String get shopMapUnlocated;

  /// No description provided for @shopMapFitAll.
  ///
  /// In fr, this message translates to:
  /// **'Afficher tous les emplacements'**
  String get shopMapFitAll;

  /// No description provided for @shopMapOpenShop.
  ///
  /// In fr, this message translates to:
  /// **'Voir le salon'**
  String get shopMapOpenShop;

  /// No description provided for @mapChooseSalon.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un salon'**
  String get mapChooseSalon;

  /// No description provided for @mapOnMap.
  ///
  /// In fr, this message translates to:
  /// **'Sur la carte'**
  String get mapOnMap;

  /// No description provided for @mapNearby.
  ///
  /// In fr, this message translates to:
  /// **'À proximité'**
  String get mapNearby;

  /// No description provided for @mapLocationOff.
  ///
  /// In fr, this message translates to:
  /// **'Activez la localisation pour voir les salons autour de vous.'**
  String get mapLocationOff;

  /// No description provided for @mapSettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get mapSettings;

  /// No description provided for @mapMyPosition.
  ///
  /// In fr, this message translates to:
  /// **'Ma position'**
  String get mapMyPosition;

  /// No description provided for @nearbyShops.
  ///
  /// In fr, this message translates to:
  /// **'Salons à proximité'**
  String get nearbyShops;

  /// No description provided for @view.
  ///
  /// In fr, this message translates to:
  /// **'Voir'**
  String get view;

  /// No description provided for @reserve.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get reserve;

  /// No description provided for @salonsLabel.
  ///
  /// In fr, this message translates to:
  /// **'salons'**
  String get salonsLabel;

  /// No description provided for @barbersLabel.
  ///
  /// In fr, this message translates to:
  /// **'barbiers'**
  String get barbersLabel;

  /// No description provided for @tagline.
  ///
  /// In fr, this message translates to:
  /// **'Réservez votre fauteuil. Gérez votre journée.'**
  String get tagline;

  /// No description provided for @loginEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'TUNIS • RÉSERVATION'**
  String get loginEyebrow;

  /// No description provided for @loginPromise.
  ///
  /// In fr, this message translates to:
  /// **'Votre fauteuil, à l’heure.'**
  String get loginPromise;

  /// No description provided for @loginTitleStart.
  ///
  /// In fr, this message translates to:
  /// **'Votre fauteuil, '**
  String get loginTitleStart;

  /// No description provided for @loginTitleGreen.
  ///
  /// In fr, this message translates to:
  /// **'à l’'**
  String get loginTitleGreen;

  /// No description provided for @loginTitleWarm.
  ///
  /// In fr, this message translates to:
  /// **'heure.'**
  String get loginTitleWarm;

  /// No description provided for @loginSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour réserver ou gérer votre salon.'**
  String get loginSubtitle;

  /// No description provided for @loginForgotShort.
  ///
  /// In fr, this message translates to:
  /// **'Oublié ?'**
  String get loginForgotShort;

  /// No description provided for @loginFooterPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau sur GoBarber ?'**
  String get loginFooterPrompt;

  /// No description provided for @loginCreateAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get loginCreateAccount;

  /// No description provided for @signIn.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get createAccount;

  /// No description provided for @fullName.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get fullName;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @password.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get password;

  /// No description provided for @haveAccount.
  ///
  /// In fr, this message translates to:
  /// **'J’ai déjà un compte'**
  String get haveAccount;

  /// No description provided for @newCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau ? Créez un compte'**
  String get newCustomer;

  /// No description provided for @demoAccounts.
  ///
  /// In fr, this message translates to:
  /// **'COMPTES DE DÉMONSTRATION (DEBUG)'**
  String get demoAccounts;

  /// No description provided for @roleCustomer.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get roleCustomer;

  /// No description provided for @roleEmployee.
  ///
  /// In fr, this message translates to:
  /// **'Barbier'**
  String get roleEmployee;

  /// No description provided for @roleOwner.
  ///
  /// In fr, this message translates to:
  /// **'Propriétaire'**
  String get roleOwner;

  /// No description provided for @rolePlatformAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Admin plateforme'**
  String get rolePlatformAdmin;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @languageFr.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFr;

  /// No description provided for @languageAr.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get languageAr;

  /// No description provided for @profileActiveAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte actif'**
  String get profileActiveAccount;

  /// No description provided for @profilePersonalInfo.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get profilePersonalInfo;

  /// No description provided for @profileAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get profileAccount;

  /// No description provided for @profileAccountSalon.
  ///
  /// In fr, this message translates to:
  /// **'Compte & Salon'**
  String get profileAccountSalon;

  /// No description provided for @profileSaveSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Profil mis à jour avec succès.'**
  String get profileSaveSuccess;

  /// No description provided for @copySalonId.
  ///
  /// In fr, this message translates to:
  /// **'Copier l’identifiant du salon'**
  String get copySalonId;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get profileName;

  /// No description provided for @profileEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get profileEmail;

  /// No description provided for @profileRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get profileRole;

  /// No description provided for @profileShop.
  ///
  /// In fr, this message translates to:
  /// **'Salon'**
  String get profileShop;

  /// No description provided for @profilePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter ou modifier la photo de profil'**
  String get profilePhoto;

  /// No description provided for @profilePhotoSaved.
  ///
  /// In fr, this message translates to:
  /// **'Photo de profil mise à jour.'**
  String get profilePhotoSaved;

  /// No description provided for @profileSaved.
  ///
  /// In fr, this message translates to:
  /// **'Profil mis à jour.'**
  String get profileSaved;

  /// No description provided for @profileDemoReadOnly.
  ///
  /// In fr, this message translates to:
  /// **'Les profils de démonstration sont en lecture seule.'**
  String get profileDemoReadOnly;

  /// No description provided for @profileNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un nom de 1 à 80 caractères.'**
  String get profileNameRequired;

  /// No description provided for @completedAppointments.
  ///
  /// In fr, this message translates to:
  /// **'{count} rendez-vous terminés'**
  String completedAppointments(int count);

  /// No description provided for @loyaltyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Programme Fidélité'**
  String get loyaltyTitle;

  /// No description provided for @loyaltyOfferSummary.
  ///
  /// In fr, this message translates to:
  /// **'1 prestation offerte / 50 RDV'**
  String get loyaltyOfferSummary;

  /// No description provided for @loyaltyProgress.
  ///
  /// In fr, this message translates to:
  /// **'{current} / {goal}'**
  String loyaltyProgress(int current, int goal);

  /// No description provided for @loyaltyRemaining.
  ///
  /// In fr, this message translates to:
  /// **'Plus que {count} RDV'**
  String loyaltyRemaining(int count);

  /// No description provided for @loyaltyEarned.
  ///
  /// In fr, this message translates to:
  /// **'{count} prestation(s) offerte(s) débloquée(s)'**
  String loyaltyEarned(int count);

  /// No description provided for @loyaltyNextReward.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine récompense : 1 prestation offerte'**
  String get loyaltyNextReward;

  /// No description provided for @saveChanges.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer les modifications'**
  String get saveChanges;

  /// No description provided for @usersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get usersTitle;

  /// No description provided for @usersSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par nom, e-mail ou rôle…'**
  String get usersSearchHint;

  /// No description provided for @usersEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur trouvé.'**
  String get usersEmpty;

  /// No description provided for @editProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get editProfile;

  /// No description provided for @signOut.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment vous déconnecter ?'**
  String get signOutConfirm;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @errWrongCredentials.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect.'**
  String get errWrongCredentials;

  /// No description provided for @errInvalidInput.
  ///
  /// In fr, this message translates to:
  /// **'Informations invalides ou e-mail déjà utilisé. Vérifiez les champs (e-mail valide, mot de passe de 6 caractères minimum).'**
  String get errInvalidInput;

  /// No description provided for @errBarberNotLinked.
  ///
  /// In fr, this message translates to:
  /// **'Ce coiffeur doit d’abord accepter votre invitation. Pour vous ajouter, utilisez votre propre e-mail.'**
  String get errBarberNotLinked;

  /// No description provided for @errSlotTaken.
  ///
  /// In fr, this message translates to:
  /// **'Ce créneau vient d’être réservé.'**
  String get errSlotTaken;

  /// No description provided for @errUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Veuillez réessayer.'**
  String get errUnknown;

  /// No description provided for @navExplore.
  ///
  /// In fr, this message translates to:
  /// **'Explorer'**
  String get navExplore;

  /// No description provided for @navAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous'**
  String get navAppointments;

  /// No description provided for @navProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @titleAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Mes rendez-vous'**
  String get titleAppointments;

  /// No description provided for @hello.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour, {name}'**
  String hello(String name);

  /// No description provided for @findBarber.
  ///
  /// In fr, this message translates to:
  /// **'Trouvez votre barbier'**
  String get findBarber;

  /// No description provided for @findShops.
  ///
  /// In fr, this message translates to:
  /// **'Découvrez les salons'**
  String get findShops;

  /// No description provided for @exploreHeadlineStart.
  ///
  /// In fr, this message translates to:
  /// **'Trouvez votre coupe, '**
  String get exploreHeadlineStart;

  /// No description provided for @exploreHeadlineEnd.
  ///
  /// In fr, this message translates to:
  /// **'sans attente.'**
  String get exploreHeadlineEnd;

  /// No description provided for @exploreSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Salon, barbier ou quartier...'**
  String get exploreSearchHint;

  /// No description provided for @quickRebook.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre en 1 clic'**
  String get quickRebook;

  /// No description provided for @salonsNearby.
  ///
  /// In fr, this message translates to:
  /// **'Salons autour de vous'**
  String get salonsNearby;

  /// No description provided for @searchShopsHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un salon par nom ou ville...'**
  String get searchShopsHint;

  /// No description provided for @noShops.
  ///
  /// In fr, this message translates to:
  /// **'Aucun salon actif trouvé.'**
  String get noShops;

  /// No description provided for @shopDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails du salon'**
  String get shopDetails;

  /// No description provided for @shopUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Ce salon n’est plus disponible.'**
  String get shopUnavailable;

  /// No description provided for @shopLocationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Adresse et emplacement'**
  String get shopLocationTitle;

  /// No description provided for @shopLocationPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez l\'adresse de votre salon pour aider les clients à le trouver.'**
  String get shopLocationPrompt;

  /// No description provided for @editShopLocation.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’emplacement'**
  String get editShopLocation;

  /// No description provided for @shopAddressLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse complète'**
  String get shopAddressLabel;

  /// No description provided for @shopLocationInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la carte pour placer l\'épingle à l\'emplacement du salon.'**
  String get shopLocationInstructions;

  /// No description provided for @shopLocationRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse et choisissez un emplacement sur la carte.'**
  String get shopLocationRequired;

  /// No description provided for @shopLocationSaved.
  ///
  /// In fr, this message translates to:
  /// **'Adresse du salon enregistrée.'**
  String get shopLocationSaved;

  /// No description provided for @shopDescriptionUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucune description disponible.'**
  String get shopDescriptionUnavailable;

  /// No description provided for @services.
  ///
  /// In fr, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @tariffs.
  ///
  /// In fr, this message translates to:
  /// **'Tarifs'**
  String get tariffs;

  /// No description provided for @barbers.
  ///
  /// In fr, this message translates to:
  /// **'Barbiers'**
  String get barbers;

  /// No description provided for @noActiveServices.
  ///
  /// In fr, this message translates to:
  /// **'Aucun service actif pour le moment.'**
  String get noActiveServices;

  /// No description provided for @noActiveBarbers.
  ///
  /// In fr, this message translates to:
  /// **'Aucun barbier actif pour le moment.'**
  String get noActiveBarbers;

  /// No description provided for @searchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un barbier ou un salon...'**
  String get searchHint;

  /// No description provided for @fromPrice.
  ///
  /// In fr, this message translates to:
  /// **'À partir de {price}'**
  String fromPrice(String price);

  /// No description provided for @nextSlot.
  ///
  /// In fr, this message translates to:
  /// **'Prochain : {when}'**
  String nextSlot(String when);

  /// No description provided for @fullyBooked.
  ///
  /// In fr, this message translates to:
  /// **'Complet cette semaine'**
  String get fullyBooked;

  /// No description provided for @viewSlots.
  ///
  /// In fr, this message translates to:
  /// **'Voir les créneaux'**
  String get viewSlots;

  /// No description provided for @noBarber.
  ///
  /// In fr, this message translates to:
  /// **'Aucun barbier trouvé.'**
  String get noBarber;

  /// No description provided for @rating.
  ///
  /// In fr, this message translates to:
  /// **'★ {rating} ({count} avis)'**
  String rating(String rating, int count);

  /// No description provided for @selectService.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un ou deux services'**
  String get selectService;

  /// No description provided for @serviceSelectionLimit.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez jusqu’à deux services, pour un total de 60 minutes maximum.'**
  String get serviceSelectionLimit;

  /// No description provided for @bookAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Réserver un rendez-vous'**
  String get bookAppointment;

  /// No description provided for @chooseDate.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la date'**
  String get chooseDate;

  /// No description provided for @availableTime.
  ///
  /// In fr, this message translates to:
  /// **'Heures disponibles'**
  String get availableTime;

  /// No description provided for @noOpenings.
  ///
  /// In fr, this message translates to:
  /// **'Aucun créneau libre ce jour-là.'**
  String get noOpenings;

  /// No description provided for @minutesShort.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @pickATime.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une heure'**
  String get pickATime;

  /// No description provided for @confirmBooking.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer • {price} • {when}'**
  String confirmBooking(String price, String when);

  /// No description provided for @booked.
  ///
  /// In fr, this message translates to:
  /// **'Réservé {when} avec {name}'**
  String booked(String when, String name);

  /// No description provided for @tabUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'À venir ({count})'**
  String tabUpcoming(int count);

  /// No description provided for @tabPast.
  ///
  /// In fr, this message translates to:
  /// **'Passés ({count})'**
  String tabPast(int count);

  /// No description provided for @noUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous à venir.'**
  String get noUpcoming;

  /// No description provided for @queueAhead.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Personne n’est arrivé avant vous} =1{1 personne est arrivée avant vous} other{{count} personnes sont arrivées avant vous}}'**
  String queueAhead(int count);

  /// No description provided for @appointmentTimeRemaining.
  ///
  /// In fr, this message translates to:
  /// **'Temps avant le rendez-vous : {hours} h {minutes} min'**
  String appointmentTimeRemaining(int hours, int minutes);

  /// No description provided for @appointmentStarting.
  ///
  /// In fr, this message translates to:
  /// **'Votre rendez-vous devrait commencer maintenant.'**
  String get appointmentStarting;

  /// No description provided for @queueUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La position dans la file est indisponible pour le moment.'**
  String get queueUnavailable;

  /// No description provided for @noHistory.
  ///
  /// In fr, this message translates to:
  /// **'Aucun historique pour le moment.'**
  String get noHistory;

  /// No description provided for @noAppointmentsForFilter.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous ne correspond à ce filtre.'**
  String get noAppointmentsForFilter;

  /// No description provided for @rateShop.
  ///
  /// In fr, this message translates to:
  /// **'Noter le salon'**
  String get rateShop;

  /// No description provided for @rateShopPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Comment s’est passée votre expérience ?'**
  String get rateShopPrompt;

  /// No description provided for @submitRating.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer la note'**
  String get submitRating;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @shopRatingSaved.
  ///
  /// In fr, this message translates to:
  /// **'Merci pour votre évaluation du salon.'**
  String get shopRatingSaved;

  /// No description provided for @yourShopRating.
  ///
  /// In fr, this message translates to:
  /// **'Votre note pour le salon : {rating}/5'**
  String yourShopRating(int rating);

  /// No description provided for @confirmedSession.
  ///
  /// In fr, this message translates to:
  /// **'Rendez-vous confirmé'**
  String get confirmedSession;

  /// No description provided for @sessionDetails.
  ///
  /// In fr, this message translates to:
  /// **'{service} • {minutes} min • {price} (à régler sur place)'**
  String sessionDetails(String service, int minutes, String price);

  /// No description provided for @withBarber.
  ///
  /// In fr, this message translates to:
  /// **'avec {name}'**
  String withBarber(String name);

  /// No description provided for @cancelAppointment.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le rendez-vous'**
  String get cancelAppointment;

  /// No description provided for @rebook.
  ///
  /// In fr, this message translates to:
  /// **'Réserver à nouveau'**
  String get rebook;

  /// No description provided for @mySchedule.
  ///
  /// In fr, this message translates to:
  /// **'Mon planning'**
  String get mySchedule;

  /// No description provided for @statBooked.
  ///
  /// In fr, this message translates to:
  /// **'Réservés'**
  String get statBooked;

  /// No description provided for @statEstDaily.
  ///
  /// In fr, this message translates to:
  /// **'CA estimé'**
  String get statEstDaily;

  /// No description provided for @statOpenings.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux libres'**
  String get statOpenings;

  /// No description provided for @nClients.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun client} =1{1 client} other{{count} clients}}'**
  String nClients(int count);

  /// No description provided for @nextInChair.
  ///
  /// In fr, this message translates to:
  /// **'Prochain sur le fauteuil'**
  String get nextInChair;

  /// No description provided for @inTheChair.
  ///
  /// In fr, this message translates to:
  /// **'Sur le fauteuil'**
  String get inTheChair;

  /// No description provided for @checkIn.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée'**
  String get checkIn;

  /// No description provided for @complete.
  ///
  /// In fr, this message translates to:
  /// **'Terminer'**
  String get complete;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @timeline.
  ///
  /// In fr, this message translates to:
  /// **'Agenda de la journée'**
  String get timeline;

  /// No description provided for @noAppointmentsDay.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rendez-vous ce jour-là.'**
  String get noAppointmentsDay;

  /// No description provided for @noBarberProfile.
  ///
  /// In fr, this message translates to:
  /// **'Aucun profil de barbier n’est lié à ce compte.'**
  String get noBarberProfile;

  /// No description provided for @statusConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get statusConfirmed;

  /// No description provided for @statusCheckedIn.
  ///
  /// In fr, this message translates to:
  /// **'Sur le fauteuil'**
  String get statusCheckedIn;

  /// No description provided for @statusCompleted.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get statusCompleted;

  /// No description provided for @statusPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get statusPending;

  /// No description provided for @statusRejected.
  ///
  /// In fr, this message translates to:
  /// **'Refusé'**
  String get statusRejected;

  /// No description provided for @acceptBooking.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get acceptBooking;

  /// No description provided for @rejectBooking.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get rejectBooking;

  /// No description provided for @bookingRequests.
  ///
  /// In fr, this message translates to:
  /// **'Demandes de réservation ({count})'**
  String bookingRequests(int count);

  /// No description provided for @bookingRequested.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée pour {when} avec {name}'**
  String bookingRequested(String when, String name);

  /// No description provided for @statusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get statusCancelled;

  /// No description provided for @ownerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon salon'**
  String get ownerTitle;

  /// No description provided for @ownerRevenueToday.
  ///
  /// In fr, this message translates to:
  /// **'Revenus du jour'**
  String get ownerRevenueToday;

  /// No description provided for @ownerVsYesterday.
  ///
  /// In fr, this message translates to:
  /// **'vs hier'**
  String get ownerVsYesterday;

  /// No description provided for @ownerCompletedServices.
  ///
  /// In fr, this message translates to:
  /// **'{count} prestations encaissées'**
  String ownerCompletedServices(int count);

  /// No description provided for @ownerLiveSeats.
  ///
  /// In fr, this message translates to:
  /// **'Fauteuils en direct'**
  String get ownerLiveSeats;

  /// No description provided for @ownerTodayQueue.
  ///
  /// In fr, this message translates to:
  /// **'File du jour'**
  String get ownerTodayQueue;

  /// No description provided for @ownerFree.
  ///
  /// In fr, this message translates to:
  /// **'Libre'**
  String get ownerFree;

  /// No description provided for @ownerFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get ownerFilterAll;

  /// No description provided for @agendaSlots.
  ///
  /// In fr, this message translates to:
  /// **'Créneaux'**
  String get agendaSlots;

  /// No description provided for @agendaCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} RDV'**
  String agendaCount(int count);

  /// No description provided for @ownerTeamTitle.
  ///
  /// In fr, this message translates to:
  /// **'Équipe'**
  String get ownerTeamTitle;

  /// No description provided for @ownerActiveBarbers.
  ///
  /// In fr, this message translates to:
  /// **'{count} barbiers actifs'**
  String ownerActiveBarbers(int count);

  /// No description provided for @ownerServiceCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} prestations'**
  String ownerServiceCount(int count);

  /// No description provided for @ownerReservationsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} RDV'**
  String ownerReservationsCount(int count);

  /// No description provided for @ownerAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get ownerAvailable;

  /// No description provided for @ownerBusy.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get ownerBusy;

  /// No description provided for @ownerInviteShort.
  ///
  /// In fr, this message translates to:
  /// **'Inviter'**
  String get ownerInviteShort;

  /// No description provided for @ownerAddServiceShort.
  ///
  /// In fr, this message translates to:
  /// **'Service'**
  String get ownerAddServiceShort;

  /// No description provided for @ownerEditShop.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le salon'**
  String get ownerEditShop;

  /// No description provided for @ownerEditShopSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Photos, adresse et horaires'**
  String get ownerEditShopSubtitle;

  /// No description provided for @ownerShopPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Photos du salon'**
  String get ownerShopPhotos;

  /// No description provided for @ownerPhotoCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} / 6 photos'**
  String ownerPhotoCount(int count);

  /// No description provided for @ownerAddPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get ownerAddPhoto;

  /// No description provided for @ownerShopIdentity.
  ///
  /// In fr, this message translates to:
  /// **'Identité'**
  String get ownerShopIdentity;

  /// No description provided for @ownerShopPresentation.
  ///
  /// In fr, this message translates to:
  /// **'Présentation'**
  String get ownerShopPresentation;

  /// No description provided for @ownerShopAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get ownerShopAddress;

  /// No description provided for @ownerShopHours.
  ///
  /// In fr, this message translates to:
  /// **'Horaires'**
  String get ownerShopHours;

  /// No description provided for @ownerShopOpening.
  ///
  /// In fr, this message translates to:
  /// **'Ouverture'**
  String get ownerShopOpening;

  /// No description provided for @ownerShopClosing.
  ///
  /// In fr, this message translates to:
  /// **'Fermeture'**
  String get ownerShopClosing;

  /// No description provided for @ownerHoursUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Les horaires du salon ne sont pas enregistrés.'**
  String get ownerHoursUnavailable;

  /// No description provided for @ownerShopSaved.
  ///
  /// In fr, this message translates to:
  /// **'Informations du salon mises à jour.'**
  String get ownerShopSaved;

  /// No description provided for @ownerPhotosSaved.
  ///
  /// In fr, this message translates to:
  /// **'Photos du salon mises à jour.'**
  String get ownerPhotosSaved;

  /// No description provided for @ownerPhotoUploadFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’envoyer les photos. Réessayez.'**
  String get ownerPhotoUploadFailed;

  /// No description provided for @navOverview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get navOverview;

  /// No description provided for @navAgenda.
  ///
  /// In fr, this message translates to:
  /// **'Agenda'**
  String get navAgenda;

  /// No description provided for @navPlanning.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get navPlanning;

  /// No description provided for @navPhotos.
  ///
  /// In fr, this message translates to:
  /// **'Photos'**
  String get navPhotos;

  /// No description provided for @employeeProfileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get employeeProfileTitle;

  /// No description provided for @employeePersonalInfo.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get employeePersonalInfo;

  /// No description provided for @employeeAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get employeeAccount;

  /// No description provided for @employeeRoleShop.
  ///
  /// In fr, this message translates to:
  /// **'Barbier • {shopName}'**
  String employeeRoleShop(String shopName);

  /// No description provided for @declineAppointmentConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Refuser ce rendez-vous ?'**
  String get declineAppointmentConfirmation;

  /// No description provided for @previousDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour précédent'**
  String get previousDay;

  /// No description provided for @nextDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour suivant'**
  String get nextDay;

  /// No description provided for @appointmentActions.
  ///
  /// In fr, this message translates to:
  /// **'Options du rendez-vous'**
  String get appointmentActions;

  /// No description provided for @navBarbers.
  ///
  /// In fr, this message translates to:
  /// **'Barbiers'**
  String get navBarbers;

  /// No description provided for @navServices.
  ///
  /// In fr, this message translates to:
  /// **'Services'**
  String get navServices;

  /// No description provided for @navTariffs.
  ///
  /// In fr, this message translates to:
  /// **'Tarifs'**
  String get navTariffs;

  /// No description provided for @statCustomers.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get statCustomers;

  /// No description provided for @statBarbers.
  ///
  /// In fr, this message translates to:
  /// **'Barbiers'**
  String get statBarbers;

  /// No description provided for @statBookings.
  ///
  /// In fr, this message translates to:
  /// **'Réservations'**
  String get statBookings;

  /// No description provided for @statRevenue.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get statRevenue;

  /// No description provided for @latestAppointments.
  ///
  /// In fr, this message translates to:
  /// **'Derniers rendez-vous'**
  String get latestAppointments;

  /// No description provided for @newBarber.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau barbier'**
  String get newBarber;

  /// No description provided for @newService.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau service'**
  String get newService;

  /// No description provided for @editEmployee.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’employé'**
  String get editEmployee;

  /// No description provided for @editService.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le service'**
  String get editService;

  /// No description provided for @editShopSchedule.
  ///
  /// In fr, this message translates to:
  /// **'Horaires du salon'**
  String get editShopSchedule;

  /// No description provided for @editDayOff.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le jour de repos'**
  String get editDayOff;

  /// No description provided for @dayOffPolicy.
  ///
  /// In fr, this message translates to:
  /// **'Jour de repos'**
  String get dayOffPolicy;

  /// No description provided for @dayOffAllShop.
  ///
  /// In fr, this message translates to:
  /// **'Le même jour pour tout le salon'**
  String get dayOffAllShop;

  /// No description provided for @dayOffPerBarber.
  ///
  /// In fr, this message translates to:
  /// **'Un jour par barbier'**
  String get dayOffPerBarber;

  /// No description provided for @fieldOpenTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure d’ouverture'**
  String get fieldOpenTime;

  /// No description provided for @fieldCloseTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure de fermeture'**
  String get fieldCloseTime;

  /// No description provided for @fieldDayOff.
  ///
  /// In fr, this message translates to:
  /// **'Jour de repos hebdomadaire'**
  String get fieldDayOff;

  /// No description provided for @noDayOff.
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get noDayOff;

  /// No description provided for @invalidSchedule.
  ///
  /// In fr, this message translates to:
  /// **'L’heure de fermeture doit être après l’ouverture.'**
  String get invalidSchedule;

  /// No description provided for @fieldName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get fieldName;

  /// No description provided for @fieldSpecialty.
  ///
  /// In fr, this message translates to:
  /// **'Spécialité'**
  String get fieldSpecialty;

  /// No description provided for @fieldShop.
  ///
  /// In fr, this message translates to:
  /// **'Salon'**
  String get fieldShop;

  /// No description provided for @fieldMinutes.
  ///
  /// In fr, this message translates to:
  /// **'Durée (minutes)'**
  String get fieldMinutes;

  /// No description provided for @fieldPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix (DT)'**
  String get fieldPrice;

  /// No description provided for @add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get add;

  /// No description provided for @platformTitle.
  ///
  /// In fr, this message translates to:
  /// **'Administration de la plateforme'**
  String get platformTitle;

  /// No description provided for @platformSoon.
  ///
  /// In fr, this message translates to:
  /// **'Les outils de la plateforme (validation des salons, modération, statistiques) arriveront dans une prochaine phase.'**
  String get platformSoon;

  /// No description provided for @whenToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui, {time}'**
  String whenToday(String time);

  /// No description provided for @whenTomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain, {time}'**
  String whenTomorrow(String time);

  /// No description provided for @whenOther.
  ///
  /// In fr, this message translates to:
  /// **'{date}, {time}'**
  String whenOther(String date, String time);

  /// No description provided for @forgotPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgotPassword;

  /// No description provided for @resetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser le mot de passe'**
  String get resetTitle;

  /// No description provided for @resetIntro.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre e-mail. Nous vous enverrons un lien pour choisir un nouveau mot de passe.'**
  String get resetIntro;

  /// No description provided for @resetSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le lien'**
  String get resetSend;

  /// No description provided for @resetSent.
  ///
  /// In fr, this message translates to:
  /// **'Si un compte existe pour cet e-mail, un lien de réinitialisation vient d’être envoyé. Pensez à vérifier vos courriers indésirables.'**
  String get resetSent;

  /// No description provided for @backToSignIn.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get backToSignIn;

  /// No description provided for @passwordRules.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères, avec une lettre et un chiffre.'**
  String get passwordRules;

  /// No description provided for @fieldRequired.
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire.'**
  String get fieldRequired;

  /// No description provided for @fieldInvalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get fieldInvalidEmail;

  /// No description provided for @fieldNameShort.
  ///
  /// In fr, this message translates to:
  /// **'Nom trop court.'**
  String get fieldNameShort;

  /// No description provided for @fieldPasswordShort.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères minimum.'**
  String get fieldPasswordShort;

  /// No description provided for @fieldPasswordWeak.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez au moins une lettre et un chiffre.'**
  String get fieldPasswordWeak;

  /// No description provided for @errInvalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide.'**
  String get errInvalidEmail;

  /// No description provided for @errWeakPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop faible : 8 caractères minimum, avec une lettre et un chiffre.'**
  String get errWeakPassword;

  /// No description provided for @errEmailInUse.
  ///
  /// In fr, this message translates to:
  /// **'Un compte existe déjà avec cet e-mail.'**
  String get errEmailInUse;

  /// No description provided for @errNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Problème de connexion. Vérifiez votre réseau.'**
  String get errNetwork;

  /// No description provided for @errTooMany.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives. Réessayez plus tard.'**
  String get errTooMany;

  /// No description provided for @errUserDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte est désactivé.'**
  String get errUserDisabled;

  /// No description provided for @errUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La connexion n’est pas disponible sur cette plateforme.'**
  String get errUnavailable;

  /// No description provided for @verifyBanner.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre e-mail ({email}) pour sécuriser votre compte.'**
  String verifyBanner(String email);

  /// No description provided for @verifyResend.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer l’e-mail'**
  String get verifyResend;

  /// No description provided for @verifyRefresh.
  ///
  /// In fr, this message translates to:
  /// **'J’ai vérifié'**
  String get verifyRefresh;

  /// No description provided for @verifySent.
  ///
  /// In fr, this message translates to:
  /// **'E-mail de vérification envoyé.'**
  String get verifySent;

  /// No description provided for @verifyNotYet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore vérifié.'**
  String get verifyNotYet;

  /// No description provided for @ownerRegisterLink.
  ///
  /// In fr, this message translates to:
  /// **'Vous gérez un salon ? Inscrivez-le'**
  String get ownerRegisterLink;

  /// No description provided for @ownerRegisterTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inscrire mon salon'**
  String get ownerRegisterTitle;

  /// No description provided for @ownerRegisterIntro.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre compte propriétaire. Votre salon sera activé après validation par l’équipe GoBarber.'**
  String get ownerRegisterIntro;

  /// No description provided for @registrationCustomerEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'COMPTE CLIENT'**
  String get registrationCustomerEyebrow;

  /// No description provided for @registrationCustomerHeadlineStart.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre accès'**
  String get registrationCustomerHeadlineStart;

  /// No description provided for @registrationCustomerHeadlineEnd.
  ///
  /// In fr, this message translates to:
  /// **'en 30 secondes.'**
  String get registrationCustomerHeadlineEnd;

  /// No description provided for @registrationCustomerDescription.
  ///
  /// In fr, this message translates to:
  /// **'Réservez votre barbier habituel et suivez vos rendez-vous sans attente.'**
  String get registrationCustomerDescription;

  /// No description provided for @registrationOwnerEyebrow.
  ///
  /// In fr, this message translates to:
  /// **'ESPACE PROPRIÉTAIRE'**
  String get registrationOwnerEyebrow;

  /// No description provided for @registrationOwnerAccountStep.
  ///
  /// In fr, this message translates to:
  /// **'Compte propriétaire'**
  String get registrationOwnerAccountStep;

  /// No description provided for @registrationOwnerShopStep.
  ///
  /// In fr, this message translates to:
  /// **'Votre salon'**
  String get registrationOwnerShopStep;

  /// No description provided for @registrationOwnerApprovalNote.
  ///
  /// In fr, this message translates to:
  /// **'Validation sous 24 h par l’équipe GoBarber.'**
  String get registrationOwnerApprovalNote;

  /// No description provided for @registrationNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Amine Khelifi'**
  String get registrationNameHint;

  /// No description provided for @registrationEmailHint.
  ///
  /// In fr, this message translates to:
  /// **'amine.khelifi@gmail.com'**
  String get registrationEmailHint;

  /// No description provided for @registrationOwnerNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Yassine Ben Amor'**
  String get registrationOwnerNameHint;

  /// No description provided for @registrationOwnerEmailHint.
  ///
  /// In fr, this message translates to:
  /// **'contact@salon-menzah.tn'**
  String get registrationOwnerEmailHint;

  /// No description provided for @registrationShopNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Barber House El Menzah'**
  String get registrationShopNameHint;

  /// No description provided for @registrationCityHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. Tunis, El Menzah 6'**
  String get registrationCityHint;

  /// No description provided for @registrationPhoneHint.
  ///
  /// In fr, this message translates to:
  /// **'+216 54 321 098'**
  String get registrationPhoneHint;

  /// No description provided for @shopName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du salon'**
  String get shopName;

  /// No description provided for @shopCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville'**
  String get shopCity;

  /// No description provided for @shopPhone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get shopPhone;

  /// No description provided for @ownerSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer ma demande'**
  String get ownerSubmit;

  /// No description provided for @ownerPendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande en cours d’examen'**
  String get ownerPendingTitle;

  /// No description provided for @ownerPendingBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre salon sera activé dès sa validation par l’équipe GoBarber. Revenez ici ensuite pour actualiser le statut.'**
  String get ownerPendingBody;

  /// No description provided for @ownerRejectedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée'**
  String get ownerRejectedTitle;

  /// No description provided for @ownerRejectedBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre demande n’a pas été acceptée. Contactez le support pour en savoir plus.'**
  String get ownerRejectedBody;

  /// No description provided for @ownerCheckStatus.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser le statut'**
  String get ownerCheckStatus;

  /// No description provided for @ownerStillPending.
  ///
  /// In fr, this message translates to:
  /// **'Toujours en attente de validation.'**
  String get ownerStillPending;

  /// No description provided for @applicationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demandes de salons'**
  String get applicationsTitle;

  /// No description provided for @applicationsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande en attente.'**
  String get applicationsEmpty;

  /// No description provided for @approve.
  ///
  /// In fr, this message translates to:
  /// **'Approuver'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get reject;

  /// No description provided for @platformDemoNote.
  ///
  /// In fr, this message translates to:
  /// **'Compte de démonstration : aucune demande réelle à examiner.'**
  String get platformDemoNote;

  /// No description provided for @fieldInvalidPhone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone invalide.'**
  String get fieldInvalidPhone;

  /// No description provided for @errPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'Action non autorisée pour ce compte.'**
  String get errPermissionDenied;

  /// No description provided for @errProfileMissing.
  ///
  /// In fr, this message translates to:
  /// **'Le profil de ce compte est introuvable. Vérifiez la configuration du compte.'**
  String get errProfileMissing;

  /// No description provided for @errProfileInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le profil de ce compte est incomplet ou invalide.'**
  String get errProfileInvalid;

  /// No description provided for @errEmployeeMembershipMissing.
  ///
  /// In fr, this message translates to:
  /// **'Aucune adhésion employé active n’a été trouvée pour ce salon.'**
  String get errEmployeeMembershipMissing;

  /// No description provided for @errEmployeeMembershipInactive.
  ///
  /// In fr, this message translates to:
  /// **'L’adhésion employé pour ce salon n’est plus active.'**
  String get errEmployeeMembershipInactive;

  /// No description provided for @errAlreadyApplied.
  ///
  /// In fr, this message translates to:
  /// **'Une demande existe déjà pour ce compte.'**
  String get errAlreadyApplied;

  /// No description provided for @pendingInvitationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Invitations en attente'**
  String get pendingInvitationsTitle;

  /// No description provided for @unlinkedAccountLabel.
  ///
  /// In fr, this message translates to:
  /// **'Sans compte'**
  String get unlinkedAccountLabel;

  /// No description provided for @inviteEmployeeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inviter un employé'**
  String get inviteEmployeeTitle;

  /// No description provided for @inviteEmailHint.
  ///
  /// In fr, this message translates to:
  /// **'E-mail de l’employé'**
  String get inviteEmailHint;

  /// No description provided for @inviteEmployeeType.
  ///
  /// In fr, this message translates to:
  /// **'Type d’employé'**
  String get inviteEmployeeType;

  /// No description provided for @employeeTypeBarber.
  ///
  /// In fr, this message translates to:
  /// **'Barbier'**
  String get employeeTypeBarber;

  /// No description provided for @employeeTypeNonBarber.
  ///
  /// In fr, this message translates to:
  /// **'Non-barbier'**
  String get employeeTypeNonBarber;

  /// No description provided for @employmentInvitation.
  ///
  /// In fr, this message translates to:
  /// **'Invitation d’emploi'**
  String get employmentInvitation;

  /// No description provided for @invitationAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Acceptée'**
  String get invitationAccepted;

  /// No description provided for @invitationNeedsReview.
  ///
  /// In fr, this message translates to:
  /// **'Cette ancienne invitation doit être réémise par le salon.'**
  String get invitationNeedsReview;

  /// No description provided for @inviteSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer l’invitation'**
  String get inviteSend;

  /// No description provided for @inviteSent.
  ///
  /// In fr, this message translates to:
  /// **'Invitation envoyée.'**
  String get inviteSent;

  /// No description provided for @inviteNoShop.
  ///
  /// In fr, this message translates to:
  /// **'Aucun salon n’est associé à ce compte.'**
  String get inviteNoShop;

  /// No description provided for @invStatusPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get invStatusPending;

  /// No description provided for @invStatusAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Acceptée'**
  String get invStatusAccepted;

  /// No description provided for @invStatusRevoked.
  ///
  /// In fr, this message translates to:
  /// **'Révoquée'**
  String get invStatusRevoked;

  /// No description provided for @invStatusExpired.
  ///
  /// In fr, this message translates to:
  /// **'Expirée'**
  String get invStatusExpired;

  /// No description provided for @inviteRevoke.
  ///
  /// In fr, this message translates to:
  /// **'Révoquer'**
  String get inviteRevoke;

  /// No description provided for @invitesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune invitation envoyée.'**
  String get invitesEmpty;

  /// No description provided for @myInvitationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes invitations'**
  String get myInvitationsTitle;

  /// No description provided for @myInvitationsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune invitation en attente.'**
  String get myInvitationsEmpty;

  /// No description provided for @inviteAccept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get inviteAccept;

  /// No description provided for @inviteVerifyFirst.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez d’abord votre e-mail pour voir et accepter vos invitations.'**
  String get inviteVerifyFirst;

  /// No description provided for @bookingUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La réservation en ligne est temporairement désactivée.'**
  String get bookingUnavailable;

  /// No description provided for @errInvitationUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Cette invitation n’est plus disponible.'**
  String get errInvitationUnavailable;

  /// No description provided for @accountTypeQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Comment allez-vous utiliser GoBarber ?'**
  String get accountTypeQuestion;

  /// No description provided for @accountTypeCustomerHint.
  ///
  /// In fr, this message translates to:
  /// **'Je cherche un salon et je réserve.'**
  String get accountTypeCustomerHint;

  /// No description provided for @accountTypeEmployee.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre un salon'**
  String get accountTypeEmployee;

  /// No description provided for @employeeSignupTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre un salon'**
  String get employeeSignupTitle;

  /// No description provided for @accountTypeBarberHint.
  ///
  /// In fr, this message translates to:
  /// **'Créez votre compte, puis acceptez l’invitation du propriétaire du salon.'**
  String get accountTypeBarberHint;

  /// No description provided for @accountTypeOwner.
  ///
  /// In fr, this message translates to:
  /// **'Barbier avec mon salon'**
  String get accountTypeOwner;

  /// No description provided for @accountTypeOwnerHint.
  ///
  /// In fr, this message translates to:
  /// **'J’inscris et je gère mon propre salon.'**
  String get accountTypeOwnerHint;

  /// No description provided for @barberRegisterIntro.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte démarre avec le rôle client. Demandez au propriétaire du salon de vous inviter, vérifiez votre adresse e-mail, puis acceptez l’invitation. Votre compte rejoindra l’équipe avec le type choisi par le propriétaire.'**
  String get barberRegisterIntro;

  /// No description provided for @notifySuccessTitle.
  ///
  /// In fr, this message translates to:
  /// **'C’est fait'**
  String get notifySuccessTitle;

  /// No description provided for @notifyErrorTitle.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get notifyErrorTitle;

  /// No description provided for @notifyWarningTitle.
  ///
  /// In fr, this message translates to:
  /// **'Attention'**
  String get notifyWarningTitle;

  /// No description provided for @notifyInfoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Information'**
  String get notifyInfoTitle;

  /// No description provided for @bookingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réservation'**
  String get bookingTitle;

  /// No description provided for @confirmAction.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirmAction;

  /// No description provided for @bookingDone.
  ///
  /// In fr, this message translates to:
  /// **'C\'est fait'**
  String get bookingDone;

  /// No description provided for @bookingDateTime.
  ///
  /// In fr, this message translates to:
  /// **'Date & heure'**
  String get bookingDateTime;

  /// No description provided for @portfolioTitle.
  ///
  /// In fr, this message translates to:
  /// **'Portfolio'**
  String get portfolioTitle;

  /// No description provided for @reviewsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Avis'**
  String get reviewsTitle;

  /// No description provided for @noPortfolio.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo disponible pour le moment.'**
  String get noPortfolio;

  /// No description provided for @noReviews.
  ///
  /// In fr, this message translates to:
  /// **'Aucun avis disponible pour le moment.'**
  String get noReviews;

  /// No description provided for @appointmentsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivez vos réservations à venir et votre historique'**
  String get appointmentsSubtitle;

  /// No description provided for @payOnSite.
  ///
  /// In fr, this message translates to:
  /// **'(à régler sur place)'**
  String get payOnSite;

  /// No description provided for @waitingIn.
  ///
  /// In fr, this message translates to:
  /// **'Dans'**
  String get waitingIn;

  /// No description provided for @dateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get dateTitle;

  /// No description provided for @todayLabel.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get todayLabel;

  /// No description provided for @tomorrowLabel.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get tomorrowLabel;

  /// No description provided for @hoursShort.
  ///
  /// In fr, this message translates to:
  /// **'h'**
  String get hoursShort;

  /// No description provided for @personAhead.
  ///
  /// In fr, this message translates to:
  /// **'personne avant vous'**
  String get personAhead;

  /// No description provided for @peopleAhead.
  ///
  /// In fr, this message translates to:
  /// **'personnes avant vous'**
  String get peopleAhead;

  /// No description provided for @chooseTimePrompt.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une heure'**
  String get chooseTimePrompt;

  /// No description provided for @barberReserveTab.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get barberReserveTab;

  /// No description provided for @barberCutsTab.
  ///
  /// In fr, this message translates to:
  /// **'Coupes'**
  String get barberCutsTab;

  /// No description provided for @barberServicesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Prestations'**
  String get barberServicesTitle;

  /// No description provided for @barberDayTitle.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get barberDayTitle;

  /// No description provided for @barberScheduleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Horaire'**
  String get barberScheduleTitle;

  /// No description provided for @serviceSelectionHint.
  ///
  /// In fr, this message translates to:
  /// **'2 au maximum'**
  String get serviceSelectionHint;

  /// No description provided for @portfolioMine.
  ///
  /// In fr, this message translates to:
  /// **'Mes réalisations'**
  String get portfolioMine;

  /// No description provided for @portfolioAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get portfolioAll;

  /// No description provided for @portfolioFade.
  ///
  /// In fr, this message translates to:
  /// **'Dégradé'**
  String get portfolioFade;

  /// No description provided for @portfolioBeard.
  ///
  /// In fr, this message translates to:
  /// **'Barbe'**
  String get portfolioBeard;

  /// No description provided for @portfolioCut.
  ///
  /// In fr, this message translates to:
  /// **'Coupe'**
  String get portfolioCut;

  /// No description provided for @portfolioAddTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo de votre travail'**
  String get portfolioAddTitle;

  /// No description provided for @portfolioAddHint.
  ///
  /// In fr, this message translates to:
  /// **'Vos clients la verront sur votre profil.'**
  String get portfolioAddHint;

  /// No description provided for @portfolioImport.
  ///
  /// In fr, this message translates to:
  /// **'Importer une photo'**
  String get portfolioImport;

  /// No description provided for @portfolioPhotoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get portfolioPhotoTitle;

  /// No description provided for @portfolioDuration.
  ///
  /// In fr, this message translates to:
  /// **'Durée en minutes (facultatif)'**
  String get portfolioDuration;

  /// No description provided for @portfolioSave.
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get portfolioSave;

  /// No description provided for @portfolioDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get portfolioDelete;

  /// No description provided for @portfolioDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette photo ?'**
  String get portfolioDeleteConfirm;

  /// No description provided for @portfolioUploadFailed.
  ///
  /// In fr, this message translates to:
  /// **'La photo n’a pas pu être envoyée.'**
  String get portfolioUploadFailed;

  /// No description provided for @portfolioDeleteFailed.
  ///
  /// In fr, this message translates to:
  /// **'La photo n’a pas pu être supprimée.'**
  String get portfolioDeleteFailed;

  /// No description provided for @portfolioLoadFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les photos.'**
  String get portfolioLoadFailed;

  /// No description provided for @portfolioNoCard.
  ///
  /// In fr, this message translates to:
  /// **'Votre fiche barbier n’est pas encore créée par le salon.'**
  String get portfolioNoCard;

  /// No description provided for @scheduleSettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get scheduleSettings;

  /// No description provided for @scheduleOpening.
  ///
  /// In fr, this message translates to:
  /// **'Ouverture'**
  String get scheduleOpening;

  /// No description provided for @scheduleClosing.
  ///
  /// In fr, this message translates to:
  /// **'Fermeture'**
  String get scheduleClosing;

  /// No description provided for @scheduleWholeShop.
  ///
  /// In fr, this message translates to:
  /// **'Tout le salon'**
  String get scheduleWholeShop;

  /// No description provided for @scheduleWholeShopHint.
  ///
  /// In fr, this message translates to:
  /// **'Même jour fixe'**
  String get scheduleWholeShopHint;

  /// No description provided for @scheduleByBarber.
  ///
  /// In fr, this message translates to:
  /// **'Par barbier'**
  String get scheduleByBarber;

  /// No description provided for @scheduleByBarberHint.
  ///
  /// In fr, this message translates to:
  /// **'Rotation équipe'**
  String get scheduleByBarberHint;

  /// No description provided for @scheduleNoDay.
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get scheduleNoDay;

  /// No description provided for @scheduleSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get scheduleSave;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
