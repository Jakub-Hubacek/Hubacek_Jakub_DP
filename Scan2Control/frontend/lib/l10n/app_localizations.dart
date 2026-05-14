import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sk.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sk')
  ];

  /// No description provided for @appTitle.
  ///
  /// In sk, this message translates to:
  /// **'Scan2Control'**
  String get appTitle;

  /// No description provided for @plcManagement.
  ///
  /// In sk, this message translates to:
  /// **'Správa PLC zariadení'**
  String get plcManagement;

  /// No description provided for @login.
  ///
  /// In sk, this message translates to:
  /// **'Prihlásenie'**
  String get login;

  /// No description provided for @loginButton.
  ///
  /// In sk, this message translates to:
  /// **'Prihlásiť sa'**
  String get loginButton;

  /// No description provided for @loggingIn.
  ///
  /// In sk, this message translates to:
  /// **'Prihlasujem…'**
  String get loggingIn;

  /// No description provided for @email.
  ///
  /// In sk, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @emailRequired.
  ///
  /// In sk, this message translates to:
  /// **'E-mail je povinný'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In sk, this message translates to:
  /// **'Zadaj platný e-mail'**
  String get emailInvalid;

  /// No description provided for @password.
  ///
  /// In sk, this message translates to:
  /// **'Heslo'**
  String get password;

  /// No description provided for @passwordRequired.
  ///
  /// In sk, this message translates to:
  /// **'Heslo je povinné'**
  String get passwordRequired;

  /// No description provided for @invalidCredentials.
  ///
  /// In sk, this message translates to:
  /// **'Neplatné údaje'**
  String get invalidCredentials;

  /// No description provided for @noAccount.
  ///
  /// In sk, this message translates to:
  /// **'Nemáš účet? Zaregistruj sa'**
  String get noAccount;

  /// No description provided for @registration.
  ///
  /// In sk, this message translates to:
  /// **'Registrácia'**
  String get registration;

  /// No description provided for @register.
  ///
  /// In sk, this message translates to:
  /// **'Vytvoriť účet'**
  String get register;

  /// No description provided for @registering.
  ///
  /// In sk, this message translates to:
  /// **'Registrujem…'**
  String get registering;

  /// No description provided for @name.
  ///
  /// In sk, this message translates to:
  /// **'Meno'**
  String get name;

  /// No description provided for @nameRequired.
  ///
  /// In sk, this message translates to:
  /// **'Meno je povinné'**
  String get nameRequired;

  /// No description provided for @surname.
  ///
  /// In sk, this message translates to:
  /// **'Priezvisko'**
  String get surname;

  /// No description provided for @surnameRequired.
  ///
  /// In sk, this message translates to:
  /// **'Priezvisko je povinné'**
  String get surnameRequired;

  /// No description provided for @passwordMin6.
  ///
  /// In sk, this message translates to:
  /// **'Heslo (min 6 znakov)'**
  String get passwordMin6;

  /// No description provided for @passwordTooShort.
  ///
  /// In sk, this message translates to:
  /// **'Heslo musí mať aspoň 6 znakov'**
  String get passwordTooShort;

  /// No description provided for @accountCreated.
  ///
  /// In sk, this message translates to:
  /// **'Účet vytvorený — prihlás sa.'**
  String get accountCreated;

  /// No description provided for @registrationFailed.
  ///
  /// In sk, this message translates to:
  /// **'Registrácia zlyhala'**
  String get registrationFailed;

  /// No description provided for @hasAccount.
  ///
  /// In sk, this message translates to:
  /// **'Máš účet? Prihlásiť sa'**
  String get hasAccount;

  /// No description provided for @logout.
  ///
  /// In sk, this message translates to:
  /// **'Odhlásiť sa'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Odhlásiť sa?'**
  String get logoutConfirm;

  /// No description provided for @logoutMessage.
  ///
  /// In sk, this message translates to:
  /// **'Naozaj sa chceš odhlásiť?'**
  String get logoutMessage;

  /// No description provided for @logoutButton.
  ///
  /// In sk, this message translates to:
  /// **'Odhlásiť'**
  String get logoutButton;

  /// No description provided for @cancel.
  ///
  /// In sk, this message translates to:
  /// **'Zrušiť'**
  String get cancel;

  /// No description provided for @arucoScanner.
  ///
  /// In sk, this message translates to:
  /// **'ArUco Skener'**
  String get arucoScanner;

  /// No description provided for @arucoScannerDesc.
  ///
  /// In sk, this message translates to:
  /// **'Identifikácia PLC zariadení pomocou ArUco identifikátorov'**
  String get arucoScannerDesc;

  /// No description provided for @devices.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenia'**
  String get devices;

  /// No description provided for @devicesDesc.
  ///
  /// In sk, this message translates to:
  /// **'Zoznam registrovaných PLC zariadení'**
  String get devicesDesc;

  /// No description provided for @aboutApp.
  ///
  /// In sk, this message translates to:
  /// **'O aplikácii'**
  String get aboutApp;

  /// No description provided for @aboutDescription.
  ///
  /// In sk, this message translates to:
  /// **'Mobilná aplikácia na správu a ovládanie PLC zariadení pomocou ArUco identifikátorov.'**
  String get aboutDescription;

  /// No description provided for @thesis.
  ///
  /// In sk, this message translates to:
  /// **'Diplomová práca'**
  String get thesis;

  /// No description provided for @serverOnline.
  ///
  /// In sk, this message translates to:
  /// **'Server dostupný'**
  String get serverOnline;

  /// No description provided for @serverOffline.
  ///
  /// In sk, this message translates to:
  /// **'Server nedostupný'**
  String get serverOffline;

  /// No description provided for @serverUnreachable.
  ///
  /// In sk, this message translates to:
  /// **'Server {url} nedostupný'**
  String serverUnreachable(String url);

  /// No description provided for @pointAtAruco.
  ///
  /// In sk, this message translates to:
  /// **'Namier na ArUco identifikátor (5x5). '**
  String get pointAtAruco;

  /// No description provided for @found.
  ///
  /// In sk, this message translates to:
  /// **'Nájdené: {count}'**
  String found(int count);

  /// No description provided for @noArucoDetected.
  ///
  /// In sk, this message translates to:
  /// **'Žiadny ArUco identifikátor nebol rozpoznaný'**
  String get noArucoDetected;

  /// No description provided for @selectDevice.
  ///
  /// In sk, this message translates to:
  /// **'Vyberte zariadenie:'**
  String get selectDevice;

  /// No description provided for @detectedDevice.
  ///
  /// In sk, this message translates to:
  /// **'Rozpoznané zariadenie:'**
  String get detectedDevice;

  /// No description provided for @closest.
  ///
  /// In sk, this message translates to:
  /// **'Najbližšie (najväčšie)'**
  String get closest;

  /// No description provided for @arucoRecognized.
  ///
  /// In sk, this message translates to:
  /// **'ArUco identifikátor rozpoznaný'**
  String get arucoRecognized;

  /// No description provided for @openPlcQuestion.
  ///
  /// In sk, this message translates to:
  /// **'ID zariadenia: {id}\n\nChcete otvoriť ovládanie tohto PLC?'**
  String openPlcQuestion(int id);

  /// No description provided for @open.
  ///
  /// In sk, this message translates to:
  /// **'Otvoriť'**
  String get open;

  /// No description provided for @online.
  ///
  /// In sk, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In sk, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @control.
  ///
  /// In sk, this message translates to:
  /// **'Ovládanie'**
  String get control;

  /// No description provided for @pump.
  ///
  /// In sk, this message translates to:
  /// **'Čerpadlo (Pump)'**
  String get pump;

  /// No description provided for @pumpOn.
  ///
  /// In sk, this message translates to:
  /// **'Zapnuté'**
  String get pumpOn;

  /// No description provided for @pumpOff.
  ///
  /// In sk, this message translates to:
  /// **'Vypnuté'**
  String get pumpOff;

  /// No description provided for @commandSent.
  ///
  /// In sk, this message translates to:
  /// **'Príkaz \"{cmd}\" odoslaný'**
  String commandSent(String cmd);

  /// No description provided for @commandError.
  ///
  /// In sk, this message translates to:
  /// **'Chyba pri odosielaní príkazu'**
  String get commandError;

  /// No description provided for @connectionError.
  ///
  /// In sk, this message translates to:
  /// **'Nepodarilo sa pripojiť k serveru'**
  String get connectionError;

  /// No description provided for @tryAgain.
  ///
  /// In sk, this message translates to:
  /// **'Skúsiť znova'**
  String get tryAgain;

  /// No description provided for @deviceNotRegistered.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie s ArUco ID {id}\nnie je registrované'**
  String deviceNotRegistered(int id);

  /// No description provided for @backToDashboard.
  ///
  /// In sk, this message translates to:
  /// **'Späť na dashboard'**
  String get backToDashboard;

  /// No description provided for @noDevicesYet.
  ///
  /// In sk, this message translates to:
  /// **'Zatiaľ žiadne zariadenia'**
  String get noDevicesYet;

  /// No description provided for @serverError.
  ///
  /// In sk, this message translates to:
  /// **'Chyba servera: {code}'**
  String serverError(int code);

  /// No description provided for @plcSubtitle.
  ///
  /// In sk, this message translates to:
  /// **'Ovládanie PLC zariadení'**
  String get plcSubtitle;

  /// No description provided for @noCamera.
  ///
  /// In sk, this message translates to:
  /// **'Žiadna kamera nie je dostupná'**
  String get noCamera;

  /// No description provided for @cameraError.
  ///
  /// In sk, this message translates to:
  /// **'Chyba kamery: {error}'**
  String cameraError(String error);

  /// No description provided for @selectedArucoId.
  ///
  /// In sk, this message translates to:
  /// **'Vybrané ArUco ID: {id}'**
  String selectedArucoId(int id);

  /// No description provided for @continueBtn.
  ///
  /// In sk, this message translates to:
  /// **'Pokračovať'**
  String get continueBtn;

  /// No description provided for @arucoIdLabel.
  ///
  /// In sk, this message translates to:
  /// **'ArUco ID'**
  String get arucoIdLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In sk, this message translates to:
  /// **'Popis'**
  String get descriptionLabel;

  /// No description provided for @locationLabel.
  ///
  /// In sk, this message translates to:
  /// **'Umiestnenie'**
  String get locationLabel;

  /// No description provided for @markerSize.
  ///
  /// In sk, this message translates to:
  /// **'Veľkosť: {size} px²'**
  String markerSize(String size);

  /// No description provided for @checkingDevice.
  ///
  /// In sk, this message translates to:
  /// **'Overujem zariadenie…'**
  String get checkingDevice;

  /// No description provided for @deviceFoundNavigating.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie nájdené, otváram ovládanie…'**
  String get deviceFoundNavigating;

  /// No description provided for @roleOperator.
  ///
  /// In sk, this message translates to:
  /// **'Operátor'**
  String get roleOperator;

  /// No description provided for @roleAdmin.
  ///
  /// In sk, this message translates to:
  /// **'Administrátor'**
  String get roleAdmin;

  /// No description provided for @roleManager.
  ///
  /// In sk, this message translates to:
  /// **'Manažér'**
  String get roleManager;

  /// No description provided for @roleMaintenance.
  ///
  /// In sk, this message translates to:
  /// **'Údržba'**
  String get roleMaintenance;

  /// No description provided for @noPermission.
  ///
  /// In sk, this message translates to:
  /// **'Na túto akciu nemáte oprávnenie'**
  String get noPermission;

  /// No description provided for @userManagement.
  ///
  /// In sk, this message translates to:
  /// **'Správa používateľov'**
  String get userManagement;

  /// No description provided for @userManagementDesc.
  ///
  /// In sk, this message translates to:
  /// **'Schvaľovanie a správa účtov'**
  String get userManagementDesc;

  /// No description provided for @pendingApproval.
  ///
  /// In sk, this message translates to:
  /// **'Čakajúce na schválenie'**
  String get pendingApproval;

  /// No description provided for @approvedUsers.
  ///
  /// In sk, this message translates to:
  /// **'Schválení používatelia'**
  String get approvedUsers;

  /// No description provided for @approve.
  ///
  /// In sk, this message translates to:
  /// **'Schváliť'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In sk, this message translates to:
  /// **'Zamietnuť'**
  String get reject;

  /// No description provided for @selectRole.
  ///
  /// In sk, this message translates to:
  /// **'Zvoľte rolu'**
  String get selectRole;

  /// No description provided for @userApproved.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ schválený'**
  String get userApproved;

  /// No description provided for @userRejected.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ zamietnutý'**
  String get userRejected;

  /// No description provided for @noPendingUsers.
  ///
  /// In sk, this message translates to:
  /// **'Žiadne čakajúce žiadosti'**
  String get noPendingUsers;

  /// No description provided for @accountPendingApproval.
  ///
  /// In sk, this message translates to:
  /// **'Účet čaká na schválenie administrátorom'**
  String get accountPendingApproval;

  /// No description provided for @registrationSent.
  ///
  /// In sk, this message translates to:
  /// **'Registrácia odoslaná, čakajte na schválenie'**
  String get registrationSent;

  /// No description provided for @deviceFree.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie je voľné'**
  String get deviceFree;

  /// No description provided for @loginToDevice.
  ///
  /// In sk, this message translates to:
  /// **'Prihlásiť sa na zariadenie'**
  String get loginToDevice;

  /// No description provided for @loginToDeviceConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Chcete sa prihlásiť na zariadenie {name} (ArUco {id})?'**
  String loginToDeviceConfirm(String name, int id);

  /// No description provided for @deviceOccupied.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie je obsadené'**
  String get deviceOccupied;

  /// No description provided for @deviceOccupiedBy.
  ///
  /// In sk, this message translates to:
  /// **'Na zariadení je prihlásený:\n{email} ({role})'**
  String deviceOccupiedBy(String email, String role);

  /// No description provided for @overrideSession.
  ///
  /// In sk, this message translates to:
  /// **'Prevziať zariadenie'**
  String get overrideSession;

  /// No description provided for @maintenanceLocked.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie je uzamknuté používateľom údržby a nemôže byť prevzaté'**
  String get maintenanceLocked;

  /// No description provided for @logoutFromDevice.
  ///
  /// In sk, this message translates to:
  /// **'Odhlásiť sa zo zariadenia'**
  String get logoutFromDevice;

  /// No description provided for @logoutFromDeviceConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Naozaj sa chcete odhlásiť zo zariadenia?'**
  String get logoutFromDeviceConfirm;

  /// No description provided for @logoutFromDeviceSuccess.
  ///
  /// In sk, this message translates to:
  /// **'Odhlásenie zo zariadenia úspešné'**
  String get logoutFromDeviceSuccess;

  /// No description provided for @loginToDeviceSuccess.
  ///
  /// In sk, this message translates to:
  /// **'Prihlásenie na zariadenie úspešné'**
  String get loginToDeviceSuccess;

  /// No description provided for @loginToDeviceFailed.
  ///
  /// In sk, this message translates to:
  /// **'Prihlásenie na zariadenie zlyhalo'**
  String get loginToDeviceFailed;

  /// No description provided for @settings.
  ///
  /// In sk, this message translates to:
  /// **'Nastavenia'**
  String get settings;

  /// No description provided for @settingsDesc.
  ///
  /// In sk, this message translates to:
  /// **'Jazyk, pripojenie k serveru'**
  String get settingsDesc;

  /// No description provided for @language.
  ///
  /// In sk, this message translates to:
  /// **'Jazyk'**
  String get language;

  /// No description provided for @slovak.
  ///
  /// In sk, this message translates to:
  /// **'Slovenčina'**
  String get slovak;

  /// No description provided for @english.
  ///
  /// In sk, this message translates to:
  /// **'Angličtina'**
  String get english;

  /// No description provided for @backendUrl.
  ///
  /// In sk, this message translates to:
  /// **'Adresa servera'**
  String get backendUrl;

  /// No description provided for @backendUrlHint.
  ///
  /// In sk, this message translates to:
  /// **'http://192.168.1.142:8000'**
  String get backendUrlHint;

  /// No description provided for @save.
  ///
  /// In sk, this message translates to:
  /// **'Uložiť'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In sk, this message translates to:
  /// **'Uložené'**
  String get saved;

  /// No description provided for @backendUrlSaved.
  ///
  /// In sk, this message translates to:
  /// **'Adresa servera uložená. Reštartujte aplikáciu.'**
  String get backendUrlSaved;

  /// No description provided for @invalidUrl.
  ///
  /// In sk, this message translates to:
  /// **'Zadajte platnú URL adresu (http://...)'**
  String get invalidUrl;

  /// No description provided for @addUser.
  ///
  /// In sk, this message translates to:
  /// **'Pridať používateľa'**
  String get addUser;

  /// No description provided for @editRole.
  ///
  /// In sk, this message translates to:
  /// **'Zmeniť rolu'**
  String get editRole;

  /// No description provided for @deleteUser.
  ///
  /// In sk, this message translates to:
  /// **'Odstrániť používateľa'**
  String get deleteUser;

  /// No description provided for @deleteUserConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Naozaj chcete odstrániť používateľa {email}?'**
  String deleteUserConfirm(String email);

  /// No description provided for @delete.
  ///
  /// In sk, this message translates to:
  /// **'Odstrániť'**
  String get delete;

  /// No description provided for @userDeleted.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ odstránený'**
  String get userDeleted;

  /// No description provided for @userCreated.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ vytvorený'**
  String get userCreated;

  /// No description provided for @roleChanged.
  ///
  /// In sk, this message translates to:
  /// **'Rola zmenená'**
  String get roleChanged;

  /// No description provided for @userAlreadyExists.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ s týmto e-mailom už existuje'**
  String get userAlreadyExists;

  /// No description provided for @resetPassword.
  ///
  /// In sk, this message translates to:
  /// **'Resetovať heslo'**
  String get resetPassword;

  /// No description provided for @resetPasswordConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Zadajte nové dočasné heslo pre {email}. Používateľ si bude musieť heslo zmeniť pri ďalšom prihlásení.'**
  String resetPasswordConfirm(String email);

  /// No description provided for @newPassword.
  ///
  /// In sk, this message translates to:
  /// **'Nové heslo'**
  String get newPassword;

  /// No description provided for @passwordReset.
  ///
  /// In sk, this message translates to:
  /// **'Heslo bolo resetované'**
  String get passwordReset;

  /// No description provided for @changePassword.
  ///
  /// In sk, this message translates to:
  /// **'Zmena hesla'**
  String get changePassword;

  /// No description provided for @changePasswordMessage.
  ///
  /// In sk, this message translates to:
  /// **'Vaše heslo bolo resetované administrátorom. Zadajte si nové heslo.'**
  String get changePasswordMessage;

  /// No description provided for @newPasswordRequired.
  ///
  /// In sk, this message translates to:
  /// **'Nové heslo je povinné'**
  String get newPasswordRequired;

  /// No description provided for @newPasswordTooShort.
  ///
  /// In sk, this message translates to:
  /// **'Heslo musí mať aspoň 6 znakov'**
  String get newPasswordTooShort;

  /// No description provided for @passwordChanged.
  ///
  /// In sk, this message translates to:
  /// **'Heslo bolo zmenené'**
  String get passwordChanged;

  /// No description provided for @passwordChangeFailed.
  ///
  /// In sk, this message translates to:
  /// **'Zmena hesla zlyhala'**
  String get passwordChangeFailed;

  /// No description provided for @welcome.
  ///
  /// In sk, this message translates to:
  /// **'Vitajte'**
  String get welcome;

  /// No description provided for @editUser.
  ///
  /// In sk, this message translates to:
  /// **'Upraviť používateľa'**
  String get editUser;

  /// No description provided for @userUpdated.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ aktualizovaný'**
  String get userUpdated;

  /// No description provided for @oldPassword.
  ///
  /// In sk, this message translates to:
  /// **'Aktuálne heslo'**
  String get oldPassword;

  /// No description provided for @oldPasswordRequired.
  ///
  /// In sk, this message translates to:
  /// **'Aktuálne heslo je povinné'**
  String get oldPasswordRequired;

  /// No description provided for @oldPasswordIncorrect.
  ///
  /// In sk, this message translates to:
  /// **'Aktuálne heslo nie je správne'**
  String get oldPasswordIncorrect;

  /// No description provided for @confirmPassword.
  ///
  /// In sk, this message translates to:
  /// **'Potvrdenie nového hesla'**
  String get confirmPassword;

  /// No description provided for @confirmPasswordRequired.
  ///
  /// In sk, this message translates to:
  /// **'Potvrdenie hesla je povinné'**
  String get confirmPasswordRequired;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In sk, this message translates to:
  /// **'Heslá sa nezhodujú'**
  String get passwordsDoNotMatch;

  /// No description provided for @conveyorBelt.
  ///
  /// In sk, this message translates to:
  /// **'Dopravníkový pás'**
  String get conveyorBelt;

  /// No description provided for @beltStatus.
  ///
  /// In sk, this message translates to:
  /// **'Stav pásu'**
  String get beltStatus;

  /// No description provided for @runningForward.
  ///
  /// In sk, this message translates to:
  /// **'Beží vpred'**
  String get runningForward;

  /// No description provided for @runningBackward.
  ///
  /// In sk, this message translates to:
  /// **'Beží vzad'**
  String get runningBackward;

  /// No description provided for @stopped.
  ///
  /// In sk, this message translates to:
  /// **'Zastavený'**
  String get stopped;

  /// No description provided for @sensors.
  ///
  /// In sk, this message translates to:
  /// **'Senzory'**
  String get sensors;

  /// No description provided for @sensor1.
  ///
  /// In sk, this message translates to:
  /// **'Senzor 1'**
  String get sensor1;

  /// No description provided for @sensor2.
  ///
  /// In sk, this message translates to:
  /// **'Senzor 2'**
  String get sensor2;

  /// No description provided for @sensorFree.
  ///
  /// In sk, this message translates to:
  /// **'Voľný'**
  String get sensorFree;

  /// No description provided for @sensorBlocked.
  ///
  /// In sk, this message translates to:
  /// **'Prerušený'**
  String get sensorBlocked;

  /// No description provided for @startForward.
  ///
  /// In sk, this message translates to:
  /// **'Štart vpred'**
  String get startForward;

  /// No description provided for @startBackward.
  ///
  /// In sk, this message translates to:
  /// **'Štart vzad'**
  String get startBackward;

  /// No description provided for @stop.
  ///
  /// In sk, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @modeAuto.
  ///
  /// In sk, this message translates to:
  /// **'Automatický'**
  String get modeAuto;

  /// No description provided for @modeManual.
  ///
  /// In sk, this message translates to:
  /// **'Manuálny'**
  String get modeManual;

  /// No description provided for @mode.
  ///
  /// In sk, this message translates to:
  /// **'Režim'**
  String get mode;

  /// No description provided for @stopActive.
  ///
  /// In sk, this message translates to:
  /// **'STOP AKTÍVNY'**
  String get stopActive;

  /// No description provided for @startCycle.
  ///
  /// In sk, this message translates to:
  /// **'Štart cyklu'**
  String get startCycle;

  /// No description provided for @manualControl.
  ///
  /// In sk, this message translates to:
  /// **'Manuálne ovládanie'**
  String get manualControl;

  /// No description provided for @stateIdle.
  ///
  /// In sk, this message translates to:
  /// **'Čakám'**
  String get stateIdle;

  /// No description provided for @stateForward.
  ///
  /// In sk, this message translates to:
  /// **'Vpred'**
  String get stateForward;

  /// No description provided for @stateDwell.
  ///
  /// In sk, this message translates to:
  /// **'Pauza'**
  String get stateDwell;

  /// No description provided for @stateBackward.
  ///
  /// In sk, this message translates to:
  /// **'Vzad'**
  String get stateBackward;

  /// No description provided for @stateEject.
  ///
  /// In sk, this message translates to:
  /// **'Vysúvanie'**
  String get stateEject;

  /// No description provided for @stateUnknown.
  ///
  /// In sk, this message translates to:
  /// **'Neznámy'**
  String get stateUnknown;

  /// No description provided for @autoState.
  ///
  /// In sk, this message translates to:
  /// **'Stav'**
  String get autoState;

  /// No description provided for @forward.
  ///
  /// In sk, this message translates to:
  /// **'Vpred'**
  String get forward;

  /// No description provided for @backward.
  ///
  /// In sk, this message translates to:
  /// **'Vzad'**
  String get backward;

  /// No description provided for @assistant.
  ///
  /// In sk, this message translates to:
  /// **'Asistent'**
  String get assistant;

  /// No description provided for @assistantWelcome.
  ///
  /// In sk, this message translates to:
  /// **'Ahoj! Ako ti môžem pomôcť?'**
  String get assistantWelcome;

  /// No description provided for @assistantHint.
  ///
  /// In sk, this message translates to:
  /// **'Napíš správu…'**
  String get assistantHint;

  /// No description provided for @plexoIntro.
  ///
  /// In sk, this message translates to:
  /// **'Ahoj! Som **PLEXO**, tvoj priemyselný asistent pre Scan2Control.\n\nMôžem ti pomôcť s:\n- Otázkami o zariadeniach a ich aktuálnom stave\n- Riešením porúch a odstraňovaním závad\n- Postupmi údržby\n- Technickou dokumentáciou\n\nAko ti môžem dnes pomôcť?'**
  String get plexoIntro;

  /// No description provided for @knowledgeBase.
  ///
  /// In sk, this message translates to:
  /// **'Databáza vedomostí'**
  String get knowledgeBase;

  /// No description provided for @knowledgeBaseDesc.
  ///
  /// In sk, this message translates to:
  /// **'Správa vedomostí pre asistenta'**
  String get knowledgeBaseDesc;

  /// No description provided for @kbAddEntry.
  ///
  /// In sk, this message translates to:
  /// **'Pridať záznam'**
  String get kbAddEntry;

  /// No description provided for @kbEditEntry.
  ///
  /// In sk, this message translates to:
  /// **'Upraviť záznam'**
  String get kbEditEntry;

  /// No description provided for @kbDeleteEntry.
  ///
  /// In sk, this message translates to:
  /// **'Odstrániť záznam'**
  String get kbDeleteEntry;

  /// No description provided for @kbDeleteConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Naozaj chcete odstrániť záznam \"{title}\"?'**
  String kbDeleteConfirm(String title);

  /// No description provided for @kbTitle.
  ///
  /// In sk, this message translates to:
  /// **'Názov'**
  String get kbTitle;

  /// No description provided for @kbContent.
  ///
  /// In sk, this message translates to:
  /// **'Obsah'**
  String get kbContent;

  /// No description provided for @kbDevice.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie (linka)'**
  String get kbDevice;

  /// No description provided for @kbAllDevices.
  ///
  /// In sk, this message translates to:
  /// **'Všetky zariadenia'**
  String get kbAllDevices;

  /// No description provided for @kbUploadTxt.
  ///
  /// In sk, this message translates to:
  /// **'Nahrať .txt súbor'**
  String get kbUploadTxt;

  /// No description provided for @kbEntrySaved.
  ///
  /// In sk, this message translates to:
  /// **'Záznam uložený'**
  String get kbEntrySaved;

  /// No description provided for @kbEntryDeleted.
  ///
  /// In sk, this message translates to:
  /// **'Záznam odstránený'**
  String get kbEntryDeleted;

  /// No description provided for @kbEmpty.
  ///
  /// In sk, this message translates to:
  /// **'Zatiaľ žiadne záznamy'**
  String get kbEmpty;

  /// No description provided for @addDevice.
  ///
  /// In sk, this message translates to:
  /// **'Pridať zariadenie'**
  String get addDevice;

  /// No description provided for @addDeviceScanTitle.
  ///
  /// In sk, this message translates to:
  /// **'Naskenujte ArUco identifikátor'**
  String get addDeviceScanTitle;

  /// No description provided for @addDeviceScanDesc.
  ///
  /// In sk, this message translates to:
  /// **'Naskenujte ArUco identifikátor, ktorý bude priradený novému zariadeniu'**
  String get addDeviceScanDesc;

  /// No description provided for @addDeviceFormTitle.
  ///
  /// In sk, this message translates to:
  /// **'Nové zariadenie'**
  String get addDeviceFormTitle;

  /// No description provided for @addDeviceName.
  ///
  /// In sk, this message translates to:
  /// **'Názov zariadenia'**
  String get addDeviceName;

  /// No description provided for @addDeviceNameRequired.
  ///
  /// In sk, this message translates to:
  /// **'Názov je povinný'**
  String get addDeviceNameRequired;

  /// No description provided for @addDeviceDescription.
  ///
  /// In sk, this message translates to:
  /// **'Popis'**
  String get addDeviceDescription;

  /// No description provided for @addDeviceLocation.
  ///
  /// In sk, this message translates to:
  /// **'Umiestnenie'**
  String get addDeviceLocation;

  /// No description provided for @addDeviceArucoAssigned.
  ///
  /// In sk, this message translates to:
  /// **'ArUco ID: {id}'**
  String addDeviceArucoAssigned(int id);

  /// No description provided for @addDeviceCreated.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie bolo vytvorené'**
  String get addDeviceCreated;

  /// No description provided for @addDeviceFailed.
  ///
  /// In sk, this message translates to:
  /// **'Nepodarilo sa vytvoriť zariadenie'**
  String get addDeviceFailed;

  /// No description provided for @addDeviceArucoTaken.
  ///
  /// In sk, this message translates to:
  /// **'ArUco ID {id} je už priradené inému zariadeniu'**
  String addDeviceArucoTaken(int id);

  /// No description provided for @unregisteredDevice.
  ///
  /// In sk, this message translates to:
  /// **'Neregistrované zariadenie'**
  String get unregisteredDevice;

  /// No description provided for @noVariablesConfigured.
  ///
  /// In sk, this message translates to:
  /// **'Pre toto zariadenie nie sú nakonfigurované premenné'**
  String get noVariablesConfigured;

  /// No description provided for @addDeviceVarsTitle.
  ///
  /// In sk, this message translates to:
  /// **'Konfigurácia premenných'**
  String get addDeviceVarsTitle;

  /// No description provided for @addDeviceVarsDesc.
  ///
  /// In sk, this message translates to:
  /// **'Definujte vstupy a výstupy zariadenia'**
  String get addDeviceVarsDesc;

  /// No description provided for @addVariable.
  ///
  /// In sk, this message translates to:
  /// **'Pridať premennú'**
  String get addVariable;

  /// No description provided for @editVariable.
  ///
  /// In sk, this message translates to:
  /// **'Upraviť premennú'**
  String get editVariable;

  /// No description provided for @variableName.
  ///
  /// In sk, this message translates to:
  /// **'Názov premennej (MQTT)'**
  String get variableName;

  /// No description provided for @variableNameHint.
  ///
  /// In sk, this message translates to:
  /// **'napr. temperature'**
  String get variableNameHint;

  /// No description provided for @variableNameRequired.
  ///
  /// In sk, this message translates to:
  /// **'Názov premennej je povinný'**
  String get variableNameRequired;

  /// No description provided for @variableLabel.
  ///
  /// In sk, this message translates to:
  /// **'Zobrazovaný názov'**
  String get variableLabel;

  /// No description provided for @variableLabelRequired.
  ///
  /// In sk, this message translates to:
  /// **'Názov je povinný'**
  String get variableLabelRequired;

  /// No description provided for @variableType.
  ///
  /// In sk, this message translates to:
  /// **'Typ'**
  String get variableType;

  /// No description provided for @variableGroup.
  ///
  /// In sk, this message translates to:
  /// **'Skupina'**
  String get variableGroup;

  /// No description provided for @variableGroupHint.
  ///
  /// In sk, this message translates to:
  /// **'napr. sensors, control'**
  String get variableGroupHint;

  /// No description provided for @variableUnit.
  ///
  /// In sk, this message translates to:
  /// **'Jednotka'**
  String get variableUnit;

  /// No description provided for @variableUnitHint.
  ///
  /// In sk, this message translates to:
  /// **'napr. °C, RPM, bar'**
  String get variableUnitHint;

  /// No description provided for @variableMin.
  ///
  /// In sk, this message translates to:
  /// **'Min hodnota'**
  String get variableMin;

  /// No description provided for @variableMax.
  ///
  /// In sk, this message translates to:
  /// **'Max hodnota'**
  String get variableMax;

  /// No description provided for @variableCommandName.
  ///
  /// In sk, this message translates to:
  /// **'Názov príkazu'**
  String get variableCommandName;

  /// No description provided for @variableCommandHint.
  ///
  /// In sk, this message translates to:
  /// **'MQTT príkaz (voliteľné)'**
  String get variableCommandHint;

  /// No description provided for @variableEnumValues.
  ///
  /// In sk, this message translates to:
  /// **'Hodnoty enumu'**
  String get variableEnumValues;

  /// No description provided for @variableEnumKey.
  ///
  /// In sk, this message translates to:
  /// **'Kľúč'**
  String get variableEnumKey;

  /// No description provided for @variableEnumLabel.
  ///
  /// In sk, this message translates to:
  /// **'Popis'**
  String get variableEnumLabel;

  /// No description provided for @addEnumValue.
  ///
  /// In sk, this message translates to:
  /// **'Pridať hodnotu'**
  String get addEnumValue;

  /// No description provided for @typeBoolInput.
  ///
  /// In sk, this message translates to:
  /// **'Booleovský indikátor'**
  String get typeBoolInput;

  /// No description provided for @typeBoolOutput.
  ///
  /// In sk, this message translates to:
  /// **'Booleovský prepínač'**
  String get typeBoolOutput;

  /// No description provided for @typeFloatInput.
  ///
  /// In sk, this message translates to:
  /// **'Číselný displej'**
  String get typeFloatInput;

  /// No description provided for @typeIntOutput.
  ///
  /// In sk, this message translates to:
  /// **'Číselné ovládanie'**
  String get typeIntOutput;

  /// No description provided for @typeEnumInput.
  ///
  /// In sk, this message translates to:
  /// **'Stavový indikátor'**
  String get typeEnumInput;

  /// No description provided for @typeEnumOutput.
  ///
  /// In sk, this message translates to:
  /// **'Výberový zoznam'**
  String get typeEnumOutput;

  /// No description provided for @skipVariables.
  ///
  /// In sk, this message translates to:
  /// **'Preskočiť (nastaviť neskôr)'**
  String get skipVariables;

  /// No description provided for @nextStep.
  ///
  /// In sk, this message translates to:
  /// **'Ďalej'**
  String get nextStep;

  /// No description provided for @manualEntry.
  ///
  /// In sk, this message translates to:
  /// **'Zadať ID ručne'**
  String get manualEntry;

  /// No description provided for @generateCode.
  ///
  /// In sk, this message translates to:
  /// **'Generovať identifikátor'**
  String get generateCode;

  /// No description provided for @generatingCode.
  ///
  /// In sk, this message translates to:
  /// **'Hľadám voľné ID…'**
  String get generatingCode;

  /// No description provided for @arucoGeneratedId.
  ///
  /// In sk, this message translates to:
  /// **'Vygenerované ArUco ID: {id}'**
  String arucoGeneratedId(int id);

  /// No description provided for @downloadPng.
  ///
  /// In sk, this message translates to:
  /// **'Stiahnuť PNG'**
  String get downloadPng;

  /// No description provided for @downloadStl.
  ///
  /// In sk, this message translates to:
  /// **'Stiahnuť STL (3D)'**
  String get downloadStl;

  /// No description provided for @useThisCode.
  ///
  /// In sk, this message translates to:
  /// **'Použiť tento identifikátor'**
  String get useThisCode;

  /// No description provided for @fileSaved.
  ///
  /// In sk, this message translates to:
  /// **'Uložené: {path}'**
  String fileSaved(String path);

  /// No description provided for @savedToGallery.
  ///
  /// In sk, this message translates to:
  /// **'PNG uložené do galérie'**
  String get savedToGallery;

  /// No description provided for @savedToDownloads.
  ///
  /// In sk, this message translates to:
  /// **'STL uložené do Stiahnutých: {filename}'**
  String savedToDownloads(String filename);

  /// No description provided for @downloadFailed.
  ///
  /// In sk, this message translates to:
  /// **'Stiahnutie zlyhalo'**
  String get downloadFailed;

  /// No description provided for @noIdAvailable.
  ///
  /// In sk, this message translates to:
  /// **'Všetky ArUco ID (0–249) sú obsadené'**
  String get noIdAvailable;

  /// No description provided for @manualEntryTitle.
  ///
  /// In sk, this message translates to:
  /// **'Zadajte ArUco ID'**
  String get manualEntryTitle;

  /// No description provided for @manualEntryHint.
  ///
  /// In sk, this message translates to:
  /// **'ArUco ID (0–249)'**
  String get manualEntryHint;

  /// No description provided for @manualEntryInvalid.
  ///
  /// In sk, this message translates to:
  /// **'Zadajte číslo od 0 do 249'**
  String get manualEntryInvalid;

  /// No description provided for @confirm.
  ///
  /// In sk, this message translates to:
  /// **'Potvrdiť'**
  String get confirm;

  /// No description provided for @commandLogs.
  ///
  /// In sk, this message translates to:
  /// **'Logy príkazov'**
  String get commandLogs;

  /// No description provided for @commandLogsDesc.
  ///
  /// In sk, this message translates to:
  /// **'História príkazov odoslaných na zariadenia'**
  String get commandLogsDesc;

  /// No description provided for @commandLogsEmpty.
  ///
  /// In sk, this message translates to:
  /// **'Zatiaľ žiadne logy príkazov'**
  String get commandLogsEmpty;

  /// No description provided for @commandLogsDevice.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie'**
  String get commandLogsDevice;

  /// No description provided for @commandLogsUser.
  ///
  /// In sk, this message translates to:
  /// **'Používateľ'**
  String get commandLogsUser;

  /// No description provided for @commandLogsCommand.
  ///
  /// In sk, this message translates to:
  /// **'Príkaz'**
  String get commandLogsCommand;

  /// No description provided for @commandLogsTime.
  ///
  /// In sk, this message translates to:
  /// **'Čas'**
  String get commandLogsTime;

  /// No description provided for @commandLogsPeriod.
  ///
  /// In sk, this message translates to:
  /// **'Obdobie'**
  String get commandLogsPeriod;

  /// No description provided for @commandLogsPeriodAll.
  ///
  /// In sk, this message translates to:
  /// **'Celé obdobie'**
  String get commandLogsPeriodAll;

  /// No description provided for @commandLogsPeriod1h.
  ///
  /// In sk, this message translates to:
  /// **'1 hodina'**
  String get commandLogsPeriod1h;

  /// No description provided for @commandLogsPeriod6h.
  ///
  /// In sk, this message translates to:
  /// **'6 hodín'**
  String get commandLogsPeriod6h;

  /// No description provided for @commandLogsPeriod12h.
  ///
  /// In sk, this message translates to:
  /// **'12 hodín'**
  String get commandLogsPeriod12h;

  /// No description provided for @commandLogsPeriod1d.
  ///
  /// In sk, this message translates to:
  /// **'1 deň'**
  String get commandLogsPeriod1d;

  /// No description provided for @commandLogsPeriod3d.
  ///
  /// In sk, this message translates to:
  /// **'3 dni'**
  String get commandLogsPeriod3d;

  /// No description provided for @commandLogsPeriod7d.
  ///
  /// In sk, this message translates to:
  /// **'7 dní'**
  String get commandLogsPeriod7d;

  /// No description provided for @commandLogsPeriod14d.
  ///
  /// In sk, this message translates to:
  /// **'14 dní'**
  String get commandLogsPeriod14d;

  /// No description provided for @commandLogsPeriod30d.
  ///
  /// In sk, this message translates to:
  /// **'30 dní'**
  String get commandLogsPeriod30d;

  /// No description provided for @commandLogsSource.
  ///
  /// In sk, this message translates to:
  /// **'Zdroj'**
  String get commandLogsSource;

  /// No description provided for @commandLogsSuccess.
  ///
  /// In sk, this message translates to:
  /// **'Úspešný'**
  String get commandLogsSuccess;

  /// No description provided for @commandLogsFailed.
  ///
  /// In sk, this message translates to:
  /// **'Neúspešný'**
  String get commandLogsFailed;

  /// No description provided for @commandLogsAllDevices.
  ///
  /// In sk, this message translates to:
  /// **'Všetky zariadenia'**
  String get commandLogsAllDevices;

  /// No description provided for @trueLabelField.
  ///
  /// In sk, this message translates to:
  /// **'Popis pre TRUE'**
  String get trueLabelField;

  /// No description provided for @falseLabelField.
  ///
  /// In sk, this message translates to:
  /// **'Popis pre FALSE'**
  String get falseLabelField;

  /// No description provided for @editDeviceSettings.
  ///
  /// In sk, this message translates to:
  /// **'Nastavenia zariadenia'**
  String get editDeviceSettings;

  /// No description provided for @deleteDevice.
  ///
  /// In sk, this message translates to:
  /// **'Odstrániť zariadenie'**
  String get deleteDevice;

  /// No description provided for @deleteDeviceConfirm.
  ///
  /// In sk, this message translates to:
  /// **'Naozaj chcete odstrániť zariadenie \"{name}\"? Táto akcia je nevratná.'**
  String deleteDeviceConfirm(String name);

  /// No description provided for @deviceDeleted.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenie odstránené'**
  String get deviceDeleted;

  /// No description provided for @deviceDeleteFailed.
  ///
  /// In sk, this message translates to:
  /// **'Nepodarilo sa odstrániť zariadenie'**
  String get deviceDeleteFailed;

  /// No description provided for @assistantUrl.
  ///
  /// In sk, this message translates to:
  /// **'URL adresa asistenta'**
  String get assistantUrl;

  /// No description provided for @assistantUrlHint.
  ///
  /// In sk, this message translates to:
  /// **'http://192.168.1.142:8100'**
  String get assistantUrlHint;

  /// No description provided for @requestFailed.
  ///
  /// In sk, this message translates to:
  /// **'Požiadavka zlyhala: {code}'**
  String requestFailed(int code);

  /// No description provided for @statsMachines.
  ///
  /// In sk, this message translates to:
  /// **'Zariadenia'**
  String get statsMachines;

  /// No description provided for @statsUsers.
  ///
  /// In sk, this message translates to:
  /// **'Používatelia'**
  String get statsUsers;

  /// No description provided for @statsOnline.
  ///
  /// In sk, this message translates to:
  /// **'online'**
  String get statsOnline;

  /// No description provided for @statsOffline.
  ///
  /// In sk, this message translates to:
  /// **'offline'**
  String get statsOffline;

  /// No description provided for @activeUser.
  ///
  /// In sk, this message translates to:
  /// **'Aktívny: {name}'**
  String activeUser(String name);

  /// No description provided for @profile.
  ///
  /// In sk, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @profileSaved.
  ///
  /// In sk, this message translates to:
  /// **'Profil uložený'**
  String get profileSaved;

  /// No description provided for @groupMode.
  ///
  /// In sk, this message translates to:
  /// **'Režim'**
  String get groupMode;

  /// No description provided for @groupStatus.
  ///
  /// In sk, this message translates to:
  /// **'Stav'**
  String get groupStatus;

  /// No description provided for @groupBelt.
  ///
  /// In sk, this message translates to:
  /// **'Pás'**
  String get groupBelt;

  /// No description provided for @groupSensors.
  ///
  /// In sk, this message translates to:
  /// **'Senzory'**
  String get groupSensors;

  /// No description provided for @groupControl.
  ///
  /// In sk, this message translates to:
  /// **'Ovládanie'**
  String get groupControl;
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
      <String>['en', 'sk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'sk':
      return AppLocalizationsSk();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
