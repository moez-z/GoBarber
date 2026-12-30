// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get welcomeTitle =>
      'Votre prochain rendez-vous beauté à portée de main.';

  @override
  String get welcomeAction => 'Prendre rendez-vous';

  @override
  String get poweredBy => 'Propulsé par';

  @override
  String get chooseShopTitle => 'Choisissez un salon';

  @override
  String get shopMapTab => 'Carte';

  @override
  String get shopListTab => 'Liste';

  @override
  String get shopMapNoLocations =>
      'Aucun salon n’a encore indiqué son emplacement. Vous pouvez les consulter dans la liste.';

  @override
  String get shopMapUnlocated => 'Salons sans emplacement sur la carte';

  @override
  String get shopMapFitAll => 'Afficher tous les emplacements';

  @override
  String get shopMapOpenShop => 'Voir le salon';

  @override
  String get mapChooseSalon => 'Choisir un salon';

  @override
  String get mapOnMap => 'Sur la carte';

  @override
  String get mapNearby => 'À proximité';

  @override
  String get mapLocationOff =>
      'Activez la localisation pour voir les salons autour de vous.';

  @override
  String get mapSettings => 'Paramètres';

  @override
  String get mapMyPosition => 'Ma position';

  @override
  String get nearbyShops => 'Salons à proximité';

  @override
  String get view => 'Voir';

  @override
  String get reserve => 'Réserver';

  @override
  String get salonsLabel => 'salons';

  @override
  String get barbersLabel => 'barbiers';

  @override
  String get tagline => 'Réservez votre fauteuil. Gérez votre journée.';

  @override
  String get loginEyebrow => 'TUNIS • RÉSERVATION';

  @override
  String get loginPromise => 'Votre fauteuil, à l’heure.';

  @override
  String get loginTitleStart => 'Votre fauteuil, ';

  @override
  String get loginTitleGreen => 'à l’';

  @override
  String get loginTitleWarm => 'heure.';

  @override
  String get loginSubtitle =>
      'Connectez-vous pour réserver ou gérer votre salon.';

  @override
  String get loginForgotShort => 'Oublié ?';

  @override
  String get loginFooterPrompt => 'Nouveau sur GoBarber ?';

  @override
  String get loginCreateAccount => 'Créer un compte';

  @override
  String get signIn => 'Se connecter';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get fullName => 'Nom complet';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get haveAccount => 'J’ai déjà un compte';

  @override
  String get newCustomer => 'Nouveau ? Créez un compte';

  @override
  String get demoAccounts => 'COMPTES DE DÉMONSTRATION (DEBUG)';

  @override
  String get roleCustomer => 'Client';

  @override
  String get roleEmployee => 'Barbier';

  @override
  String get roleOwner => 'Propriétaire';

  @override
  String get rolePlatformAdmin => 'Admin plateforme';

  @override
  String get language => 'Langue';

  @override
  String get languageFr => 'Français';

  @override
  String get languageAr => 'العربية';

  @override
  String get profileActiveAccount => 'Compte actif';

  @override
  String get profilePersonalInfo => 'Informations personnelles';

  @override
  String get profileAccount => 'Compte';

  @override
  String get profileAccountSalon => 'Compte & Salon';

  @override
  String get profileSaveSuccess => 'Profil mis à jour avec succès.';

  @override
  String get copySalonId => 'Copier l’identifiant du salon';

  @override
  String get profileTitle => 'Mon profil';

  @override
  String get profileName => 'Nom complet';

  @override
  String get profileEmail => 'E-mail';

  @override
  String get profileRole => 'Rôle';

  @override
  String get profileShop => 'Salon';

  @override
  String get profilePhoto => 'Ajouter ou modifier la photo de profil';

  @override
  String get profilePhotoSaved => 'Photo de profil mise à jour.';

  @override
  String get profileSaved => 'Profil mis à jour.';

  @override
  String get profileDemoReadOnly =>
      'Les profils de démonstration sont en lecture seule.';

  @override
  String get profileNameRequired => 'Saisissez un nom de 1 à 80 caractères.';

  @override
  String completedAppointments(int count) {
    return '$count rendez-vous terminés';
  }

  @override
  String get loyaltyTitle => 'Programme Fidélité';

  @override
  String get loyaltyOfferSummary => '1 prestation offerte / 50 RDV';

  @override
  String loyaltyProgress(int current, int goal) {
    return '$current / $goal';
  }

  @override
  String loyaltyRemaining(int count) {
    return 'Plus que $count RDV';
  }

  @override
  String loyaltyEarned(int count) {
    return '$count prestation(s) offerte(s) débloquée(s)';
  }

  @override
  String get loyaltyNextReward => 'Prochaine récompense : 1 prestation offerte';

  @override
  String get saveChanges => 'Enregistrer les modifications';

  @override
  String get usersTitle => 'Utilisateurs';

  @override
  String get usersSearchHint => 'Rechercher par nom, e-mail ou rôle…';

  @override
  String get usersEmpty => 'Aucun utilisateur trouvé.';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String get signOut => 'Déconnexion';

  @override
  String get signOutConfirm => 'Voulez-vous vraiment vous déconnecter ?';

  @override
  String get retry => 'Réessayer';

  @override
  String get errWrongCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get errInvalidInput =>
      'Informations invalides ou e-mail déjà utilisé. Vérifiez les champs (e-mail valide, mot de passe de 6 caractères minimum).';

  @override
  String get errBarberNotLinked =>
      'Ce coiffeur doit d’abord accepter votre invitation. Pour vous ajouter, utilisez votre propre e-mail.';

  @override
  String get errSlotTaken => 'Ce créneau vient d’être réservé.';

  @override
  String get errUnknown => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get navExplore => 'Explorer';

  @override
  String get navAppointments => 'Rendez-vous';

  @override
  String get navProfile => 'Profil';

  @override
  String get titleAppointments => 'Mes rendez-vous';

  @override
  String hello(String name) {
    return 'Bonjour, $name';
  }

  @override
  String get findBarber => 'Trouvez votre barbier';

  @override
  String get findShops => 'Découvrez les salons';

  @override
  String get exploreHeadlineStart => 'Trouvez votre coupe, ';

  @override
  String get exploreHeadlineEnd => 'sans attente.';

  @override
  String get exploreSearchHint => 'Salon, barbier ou quartier...';

  @override
  String get quickRebook => 'Reprendre en 1 clic';

  @override
  String get salonsNearby => 'Salons autour de vous';

  @override
  String get searchShopsHint => 'Rechercher un salon par nom ou ville...';

  @override
  String get noShops => 'Aucun salon actif trouvé.';

  @override
  String get shopDetails => 'Détails du salon';

  @override
  String get shopUnavailable => 'Ce salon n’est plus disponible.';

  @override
  String get shopLocationTitle => 'Adresse et emplacement';

  @override
  String get shopLocationPrompt =>
      'Ajoutez l\'adresse de votre salon pour aider les clients à le trouver.';

  @override
  String get editShopLocation => 'Modifier l’emplacement';

  @override
  String get shopAddressLabel => 'Adresse complète';

  @override
  String get shopLocationInstructions =>
      'Touchez la carte pour placer l\'épingle à l\'emplacement du salon.';

  @override
  String get shopLocationRequired =>
      'Saisissez une adresse et choisissez un emplacement sur la carte.';

  @override
  String get shopLocationSaved => 'Adresse du salon enregistrée.';

  @override
  String get shopDescriptionUnavailable => 'Aucune description disponible.';

  @override
  String get services => 'Services';

  @override
  String get tariffs => 'Tarifs';

  @override
  String get barbers => 'Barbiers';

  @override
  String get noActiveServices => 'Aucun service actif pour le moment.';

  @override
  String get noActiveBarbers => 'Aucun barbier actif pour le moment.';

  @override
  String get searchHint => 'Rechercher un barbier ou un salon...';

  @override
  String fromPrice(String price) {
    return 'À partir de $price';
  }

  @override
  String nextSlot(String when) {
    return 'Prochain : $when';
  }

  @override
  String get fullyBooked => 'Complet cette semaine';

  @override
  String get viewSlots => 'Voir les créneaux';

  @override
  String get noBarber => 'Aucun barbier trouvé.';

  @override
  String rating(String rating, int count) {
    return '★ $rating ($count avis)';
  }

  @override
  String get selectService => 'Choisir un ou deux services';

  @override
  String get serviceSelectionLimit =>
      'Choisissez jusqu’à deux services, pour un total de 60 minutes maximum.';

  @override
  String get bookAppointment => 'Réserver un rendez-vous';

  @override
  String get chooseDate => 'Choisir la date';

  @override
  String get availableTime => 'Heures disponibles';

  @override
  String get noOpenings => 'Aucun créneau libre ce jour-là.';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String get pickATime => 'Choisir une heure';

  @override
  String confirmBooking(String price, String when) {
    return 'Confirmer • $price • $when';
  }

  @override
  String booked(String when, String name) {
    return 'Réservé $when avec $name';
  }

  @override
  String tabUpcoming(int count) {
    return 'À venir ($count)';
  }

  @override
  String tabPast(int count) {
    return 'Passés ($count)';
  }

  @override
  String get noUpcoming => 'Aucun rendez-vous à venir.';

  @override
  String queueAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes sont arrivées avant vous',
      one: '1 personne est arrivée avant vous',
      zero: 'Personne n’est arrivé avant vous',
    );
    return '$_temp0';
  }

  @override
  String appointmentTimeRemaining(int hours, int minutes) {
    return 'Temps avant le rendez-vous : $hours h $minutes min';
  }

  @override
  String get appointmentStarting =>
      'Votre rendez-vous devrait commencer maintenant.';

  @override
  String get queueUnavailable =>
      'La position dans la file est indisponible pour le moment.';

  @override
  String get noHistory => 'Aucun historique pour le moment.';

  @override
  String get noAppointmentsForFilter =>
      'Aucun rendez-vous ne correspond à ce filtre.';

  @override
  String get rateShop => 'Noter le salon';

  @override
  String get rateShopPrompt => 'Comment s’est passée votre expérience ?';

  @override
  String get submitRating => 'Envoyer la note';

  @override
  String get close => 'Fermer';

  @override
  String get shopRatingSaved => 'Merci pour votre évaluation du salon.';

  @override
  String yourShopRating(int rating) {
    return 'Votre note pour le salon : $rating/5';
  }

  @override
  String get confirmedSession => 'Rendez-vous confirmé';

  @override
  String sessionDetails(String service, int minutes, String price) {
    return '$service • $minutes min • $price (à régler sur place)';
  }

  @override
  String withBarber(String name) {
    return 'avec $name';
  }

  @override
  String get cancelAppointment => 'Annuler le rendez-vous';

  @override
  String get rebook => 'Réserver à nouveau';

  @override
  String get mySchedule => 'Mon planning';

  @override
  String get statBooked => 'Réservés';

  @override
  String get statEstDaily => 'CA estimé';

  @override
  String get statOpenings => 'Créneaux libres';

  @override
  String nClients(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clients',
      one: '1 client',
      zero: 'Aucun client',
    );
    return '$_temp0';
  }

  @override
  String get nextInChair => 'Prochain sur le fauteuil';

  @override
  String get inTheChair => 'Sur le fauteuil';

  @override
  String get checkIn => 'Arrivée';

  @override
  String get complete => 'Terminer';

  @override
  String get cancel => 'Annuler';

  @override
  String get timeline => 'Agenda de la journée';

  @override
  String get noAppointmentsDay => 'Aucun rendez-vous ce jour-là.';

  @override
  String get noBarberProfile =>
      'Aucun profil de barbier n’est lié à ce compte.';

  @override
  String get statusConfirmed => 'Confirmé';

  @override
  String get statusCheckedIn => 'Sur le fauteuil';

  @override
  String get statusCompleted => 'Terminé';

  @override
  String get statusPending => 'En attente';

  @override
  String get statusRejected => 'Refusé';

  @override
  String get acceptBooking => 'Accepter';

  @override
  String get rejectBooking => 'Refuser';

  @override
  String bookingRequests(int count) {
    return 'Demandes de réservation ($count)';
  }

  @override
  String bookingRequested(String when, String name) {
    return 'Demande envoyée pour $when avec $name';
  }

  @override
  String get statusCancelled => 'Annulé';

  @override
  String get ownerTitle => 'Mon salon';

  @override
  String get ownerRevenueToday => 'Revenus du jour';

  @override
  String get ownerVsYesterday => 'vs hier';

  @override
  String ownerCompletedServices(int count) {
    return '$count prestations encaissées';
  }

  @override
  String get ownerLiveSeats => 'Fauteuils en direct';

  @override
  String get ownerTodayQueue => 'File du jour';

  @override
  String get ownerFree => 'Libre';

  @override
  String get ownerFilterAll => 'Tous';

  @override
  String get agendaSlots => 'Créneaux';

  @override
  String agendaCount(int count) {
    return '$count RDV';
  }

  @override
  String get ownerTeamTitle => 'Équipe';

  @override
  String ownerActiveBarbers(int count) {
    return '$count barbiers actifs';
  }

  @override
  String ownerServiceCount(int count) {
    return '$count prestations';
  }

  @override
  String ownerReservationsCount(int count) {
    return '$count RDV';
  }

  @override
  String get ownerAvailable => 'Disponible';

  @override
  String get ownerBusy => 'En pause';

  @override
  String get ownerInviteShort => 'Inviter';

  @override
  String get ownerAddServiceShort => 'Service';

  @override
  String get ownerEditShop => 'Modifier le salon';

  @override
  String get ownerEditShopSubtitle => 'Photos, adresse et horaires';

  @override
  String get ownerShopPhotos => 'Photos du salon';

  @override
  String ownerPhotoCount(int count) {
    return '$count / 6 photos';
  }

  @override
  String get ownerAddPhoto => 'Ajouter';

  @override
  String get ownerShopIdentity => 'Identité';

  @override
  String get ownerShopPresentation => 'Présentation';

  @override
  String get ownerShopAddress => 'Adresse';

  @override
  String get ownerShopHours => 'Horaires';

  @override
  String get ownerShopOpening => 'Ouverture';

  @override
  String get ownerShopClosing => 'Fermeture';

  @override
  String get ownerHoursUnavailable =>
      'Les horaires du salon ne sont pas enregistrés.';

  @override
  String get ownerShopSaved => 'Informations du salon mises à jour.';

  @override
  String get ownerPhotosSaved => 'Photos du salon mises à jour.';

  @override
  String get ownerPhotoUploadFailed =>
      'Impossible d’envoyer les photos. Réessayez.';

  @override
  String get navOverview => 'Aperçu';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navPlanning => 'Planning';

  @override
  String get navPhotos => 'Photos';

  @override
  String get employeeProfileTitle => 'Mon profil';

  @override
  String get employeePersonalInfo => 'Informations personnelles';

  @override
  String get employeeAccount => 'Compte';

  @override
  String employeeRoleShop(String shopName) {
    return 'Barbier • $shopName';
  }

  @override
  String get declineAppointmentConfirmation => 'Refuser ce rendez-vous ?';

  @override
  String get previousDay => 'Jour précédent';

  @override
  String get nextDay => 'Jour suivant';

  @override
  String get appointmentActions => 'Options du rendez-vous';

  @override
  String get navBarbers => 'Barbiers';

  @override
  String get navServices => 'Services';

  @override
  String get navTariffs => 'Tarifs';

  @override
  String get statCustomers => 'Clients';

  @override
  String get statBarbers => 'Barbiers';

  @override
  String get statBookings => 'Réservations';

  @override
  String get statRevenue => 'Revenus';

  @override
  String get latestAppointments => 'Derniers rendez-vous';

  @override
  String get newBarber => 'Nouveau barbier';

  @override
  String get newService => 'Nouveau service';

  @override
  String get editEmployee => 'Modifier l’employé';

  @override
  String get editService => 'Modifier le service';

  @override
  String get editShopSchedule => 'Horaires du salon';

  @override
  String get editDayOff => 'Modifier le jour de repos';

  @override
  String get dayOffPolicy => 'Jour de repos';

  @override
  String get dayOffAllShop => 'Le même jour pour tout le salon';

  @override
  String get dayOffPerBarber => 'Un jour par barbier';

  @override
  String get fieldOpenTime => 'Heure d’ouverture';

  @override
  String get fieldCloseTime => 'Heure de fermeture';

  @override
  String get fieldDayOff => 'Jour de repos hebdomadaire';

  @override
  String get noDayOff => 'Aucun';

  @override
  String get invalidSchedule =>
      'L’heure de fermeture doit être après l’ouverture.';

  @override
  String get fieldName => 'Nom';

  @override
  String get fieldSpecialty => 'Spécialité';

  @override
  String get fieldShop => 'Salon';

  @override
  String get fieldMinutes => 'Durée (minutes)';

  @override
  String get fieldPrice => 'Prix (DT)';

  @override
  String get add => 'Ajouter';

  @override
  String get platformTitle => 'Administration de la plateforme';

  @override
  String get platformSoon =>
      'Les outils de la plateforme (validation des salons, modération, statistiques) arriveront dans une prochaine phase.';

  @override
  String whenToday(String time) {
    return 'Aujourd’hui, $time';
  }

  @override
  String whenTomorrow(String time) {
    return 'Demain, $time';
  }

  @override
  String whenOther(String date, String time) {
    return '$date, $time';
  }

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get resetTitle => 'Réinitialiser le mot de passe';

  @override
  String get resetIntro =>
      'Saisissez votre e-mail. Nous vous enverrons un lien pour choisir un nouveau mot de passe.';

  @override
  String get resetSend => 'Envoyer le lien';

  @override
  String get resetSent =>
      'Si un compte existe pour cet e-mail, un lien de réinitialisation vient d’être envoyé. Pensez à vérifier vos courriers indésirables.';

  @override
  String get backToSignIn => 'Retour à la connexion';

  @override
  String get passwordRules =>
      'Au moins 8 caractères, avec une lettre et un chiffre.';

  @override
  String get fieldRequired => 'Champ obligatoire.';

  @override
  String get fieldInvalidEmail => 'Adresse e-mail invalide.';

  @override
  String get fieldNameShort => 'Nom trop court.';

  @override
  String get fieldPasswordShort => '8 caractères minimum.';

  @override
  String get fieldPasswordWeak => 'Ajoutez au moins une lettre et un chiffre.';

  @override
  String get errInvalidEmail => 'Adresse e-mail invalide.';

  @override
  String get errWeakPassword =>
      'Mot de passe trop faible : 8 caractères minimum, avec une lettre et un chiffre.';

  @override
  String get errEmailInUse => 'Un compte existe déjà avec cet e-mail.';

  @override
  String get errNetwork => 'Problème de connexion. Vérifiez votre réseau.';

  @override
  String get errTooMany => 'Trop de tentatives. Réessayez plus tard.';

  @override
  String get errUserDisabled => 'Ce compte est désactivé.';

  @override
  String get errUnavailable =>
      'La connexion n’est pas disponible sur cette plateforme.';

  @override
  String verifyBanner(String email) {
    return 'Vérifiez votre e-mail ($email) pour sécuriser votre compte.';
  }

  @override
  String get verifyResend => 'Renvoyer l’e-mail';

  @override
  String get verifyRefresh => 'J’ai vérifié';

  @override
  String get verifySent => 'E-mail de vérification envoyé.';

  @override
  String get verifyNotYet => 'Pas encore vérifié.';

  @override
  String get ownerRegisterLink => 'Vous gérez un salon ? Inscrivez-le';

  @override
  String get ownerRegisterTitle => 'Inscrire mon salon';

  @override
  String get ownerRegisterIntro =>
      'Créez votre compte propriétaire. Votre salon sera activé après validation par l’équipe GoBarber.';

  @override
  String get registrationCustomerEyebrow => 'COMPTE CLIENT';

  @override
  String get registrationCustomerHeadlineStart => 'Créez votre accès';

  @override
  String get registrationCustomerHeadlineEnd => 'en 30 secondes.';

  @override
  String get registrationCustomerDescription =>
      'Réservez votre barbier habituel et suivez vos rendez-vous sans attente.';

  @override
  String get registrationOwnerEyebrow => 'ESPACE PROPRIÉTAIRE';

  @override
  String get registrationOwnerAccountStep => 'Compte propriétaire';

  @override
  String get registrationOwnerShopStep => 'Votre salon';

  @override
  String get registrationOwnerApprovalNote =>
      'Validation sous 24 h par l’équipe GoBarber.';

  @override
  String get registrationNameHint => 'Ex. Amine Khelifi';

  @override
  String get registrationEmailHint => 'amine.khelifi@gmail.com';

  @override
  String get registrationOwnerNameHint => 'Ex. Yassine Ben Amor';

  @override
  String get registrationOwnerEmailHint => 'contact@salon-menzah.tn';

  @override
  String get registrationShopNameHint => 'Ex. Barber House El Menzah';

  @override
  String get registrationCityHint => 'Ex. Tunis, El Menzah 6';

  @override
  String get registrationPhoneHint => '+216 54 321 098';

  @override
  String get shopName => 'Nom du salon';

  @override
  String get shopCity => 'Ville';

  @override
  String get shopPhone => 'Téléphone';

  @override
  String get ownerSubmit => 'Envoyer ma demande';

  @override
  String get ownerPendingTitle => 'Demande en cours d’examen';

  @override
  String get ownerPendingBody =>
      'Votre salon sera activé dès sa validation par l’équipe GoBarber. Revenez ici ensuite pour actualiser le statut.';

  @override
  String get ownerRejectedTitle => 'Demande refusée';

  @override
  String get ownerRejectedBody =>
      'Votre demande n’a pas été acceptée. Contactez le support pour en savoir plus.';

  @override
  String get ownerCheckStatus => 'Actualiser le statut';

  @override
  String get ownerStillPending => 'Toujours en attente de validation.';

  @override
  String get applicationsTitle => 'Demandes de salons';

  @override
  String get applicationsEmpty => 'Aucune demande en attente.';

  @override
  String get approve => 'Approuver';

  @override
  String get reject => 'Refuser';

  @override
  String get platformDemoNote =>
      'Compte de démonstration : aucune demande réelle à examiner.';

  @override
  String get fieldInvalidPhone => 'Numéro de téléphone invalide.';

  @override
  String get errPermissionDenied => 'Action non autorisée pour ce compte.';

  @override
  String get errProfileMissing =>
      'Le profil de ce compte est introuvable. Vérifiez la configuration du compte.';

  @override
  String get errProfileInvalid =>
      'Le profil de ce compte est incomplet ou invalide.';

  @override
  String get errEmployeeMembershipMissing =>
      'Aucune adhésion employé active n’a été trouvée pour ce salon.';

  @override
  String get errEmployeeMembershipInactive =>
      'L’adhésion employé pour ce salon n’est plus active.';

  @override
  String get errAlreadyApplied => 'Une demande existe déjà pour ce compte.';

  @override
  String get pendingInvitationsTitle => 'Invitations en attente';

  @override
  String get unlinkedAccountLabel => 'Sans compte';

  @override
  String get inviteEmployeeTitle => 'Inviter un employé';

  @override
  String get inviteEmailHint => 'E-mail de l’employé';

  @override
  String get inviteEmployeeType => 'Type d’employé';

  @override
  String get employeeTypeBarber => 'Barbier';

  @override
  String get employeeTypeNonBarber => 'Non-barbier';

  @override
  String get employmentInvitation => 'Invitation d’emploi';

  @override
  String get invitationAccepted => 'Acceptée';

  @override
  String get invitationNeedsReview =>
      'Cette ancienne invitation doit être réémise par le salon.';

  @override
  String get inviteSend => 'Envoyer l’invitation';

  @override
  String get inviteSent => 'Invitation envoyée.';

  @override
  String get inviteNoShop => 'Aucun salon n’est associé à ce compte.';

  @override
  String get invStatusPending => 'En attente';

  @override
  String get invStatusAccepted => 'Acceptée';

  @override
  String get invStatusRevoked => 'Révoquée';

  @override
  String get invStatusExpired => 'Expirée';

  @override
  String get inviteRevoke => 'Révoquer';

  @override
  String get invitesEmpty => 'Aucune invitation envoyée.';

  @override
  String get myInvitationsTitle => 'Mes invitations';

  @override
  String get myInvitationsEmpty => 'Aucune invitation en attente.';

  @override
  String get inviteAccept => 'Accepter';

  @override
  String get inviteVerifyFirst =>
      'Vérifiez d’abord votre e-mail pour voir et accepter vos invitations.';

  @override
  String get bookingUnavailable =>
      'La réservation en ligne est temporairement désactivée.';

  @override
  String get errInvitationUnavailable =>
      'Cette invitation n’est plus disponible.';

  @override
  String get accountTypeQuestion => 'Comment allez-vous utiliser GoBarber ?';

  @override
  String get accountTypeCustomerHint => 'Je cherche un salon et je réserve.';

  @override
  String get accountTypeEmployee => 'Rejoindre un salon';

  @override
  String get employeeSignupTitle => 'Rejoindre un salon';

  @override
  String get accountTypeBarberHint =>
      'Créez votre compte, puis acceptez l’invitation du propriétaire du salon.';

  @override
  String get accountTypeOwner => 'Barbier avec mon salon';

  @override
  String get accountTypeOwnerHint => 'J’inscris et je gère mon propre salon.';

  @override
  String get barberRegisterIntro =>
      'Votre compte démarre avec le rôle client. Demandez au propriétaire du salon de vous inviter, vérifiez votre adresse e-mail, puis acceptez l’invitation. Votre compte rejoindra l’équipe avec le type choisi par le propriétaire.';

  @override
  String get notifySuccessTitle => 'C’est fait';

  @override
  String get notifyErrorTitle => 'Erreur';

  @override
  String get notifyWarningTitle => 'Attention';

  @override
  String get notifyInfoTitle => 'Information';

  @override
  String get bookingTitle => 'Réservation';

  @override
  String get confirmAction => 'Confirmer';

  @override
  String get bookingDone => 'C\'est fait';

  @override
  String get bookingDateTime => 'Date & heure';

  @override
  String get portfolioTitle => 'Portfolio';

  @override
  String get reviewsTitle => 'Avis';

  @override
  String get noPortfolio => 'Aucune photo disponible pour le moment.';

  @override
  String get noReviews => 'Aucun avis disponible pour le moment.';

  @override
  String get appointmentsSubtitle =>
      'Suivez vos réservations à venir et votre historique';

  @override
  String get payOnSite => '(à régler sur place)';

  @override
  String get waitingIn => 'Dans';

  @override
  String get dateTitle => 'Date';

  @override
  String get todayLabel => 'Aujourd\'hui';

  @override
  String get tomorrowLabel => 'Demain';

  @override
  String get hoursShort => 'h';

  @override
  String get personAhead => 'personne avant vous';

  @override
  String get peopleAhead => 'personnes avant vous';

  @override
  String get chooseTimePrompt => 'Choisissez une heure';

  @override
  String get barberReserveTab => 'Réserver';

  @override
  String get barberCutsTab => 'Coupes';

  @override
  String get barberServicesTitle => 'Prestations';

  @override
  String get barberDayTitle => 'Jour';

  @override
  String get barberScheduleTitle => 'Horaire';

  @override
  String get serviceSelectionHint => '2 au maximum';

  @override
  String get portfolioMine => 'Mes réalisations';

  @override
  String get portfolioAll => 'Toutes';

  @override
  String get portfolioFade => 'Dégradé';

  @override
  String get portfolioBeard => 'Barbe';

  @override
  String get portfolioCut => 'Coupe';

  @override
  String get portfolioAddTitle => 'Ajouter une photo de votre travail';

  @override
  String get portfolioAddHint => 'Vos clients la verront sur votre profil.';

  @override
  String get portfolioImport => 'Importer une photo';

  @override
  String get portfolioPhotoTitle => 'Titre';

  @override
  String get portfolioDuration => 'Durée en minutes (facultatif)';

  @override
  String get portfolioSave => 'Publier';

  @override
  String get portfolioDelete => 'Supprimer';

  @override
  String get portfolioDeleteConfirm => 'Supprimer cette photo ?';

  @override
  String get portfolioUploadFailed => 'La photo n’a pas pu être envoyée.';

  @override
  String get portfolioDeleteFailed => 'La photo n’a pas pu être supprimée.';

  @override
  String get portfolioLoadFailed => 'Impossible de charger les photos.';

  @override
  String get portfolioNoCard =>
      'Votre fiche barbier n’est pas encore créée par le salon.';

  @override
  String get scheduleSettings => 'Paramètres';

  @override
  String get scheduleOpening => 'Ouverture';

  @override
  String get scheduleClosing => 'Fermeture';

  @override
  String get scheduleWholeShop => 'Tout le salon';

  @override
  String get scheduleWholeShopHint => 'Même jour fixe';

  @override
  String get scheduleByBarber => 'Par barbier';

  @override
  String get scheduleByBarberHint => 'Rotation équipe';

  @override
  String get scheduleNoDay => 'Aucun';

  @override
  String get scheduleSave => 'Enregistrer';
}
