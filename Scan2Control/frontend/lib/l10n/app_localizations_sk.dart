// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class AppLocalizationsSk extends AppLocalizations {
  AppLocalizationsSk([String locale = 'sk']) : super(locale);

  @override
  String get appTitle => 'Scan2Control';

  @override
  String get plcManagement => 'Správa PLC zariadení';

  @override
  String get login => 'Prihlásenie';

  @override
  String get loginButton => 'Prihlásiť sa';

  @override
  String get loggingIn => 'Prihlasujem…';

  @override
  String get email => 'E-mail';

  @override
  String get emailRequired => 'E-mail je povinný';

  @override
  String get emailInvalid => 'Zadaj platný e-mail';

  @override
  String get password => 'Heslo';

  @override
  String get passwordRequired => 'Heslo je povinné';

  @override
  String get invalidCredentials => 'Neplatné údaje';

  @override
  String get noAccount => 'Nemáš účet? Zaregistruj sa';

  @override
  String get registration => 'Registrácia';

  @override
  String get register => 'Vytvoriť účet';

  @override
  String get registering => 'Registrujem…';

  @override
  String get name => 'Meno';

  @override
  String get nameRequired => 'Meno je povinné';

  @override
  String get surname => 'Priezvisko';

  @override
  String get surnameRequired => 'Priezvisko je povinné';

  @override
  String get passwordMin6 => 'Heslo (min 6 znakov)';

  @override
  String get passwordTooShort => 'Heslo musí mať aspoň 6 znakov';

  @override
  String get accountCreated => 'Účet vytvorený — prihlás sa.';

  @override
  String get registrationFailed => 'Registrácia zlyhala';

  @override
  String get hasAccount => 'Máš účet? Prihlásiť sa';

  @override
  String get logout => 'Odhlásiť sa';

  @override
  String get logoutConfirm => 'Odhlásiť sa?';

  @override
  String get logoutMessage => 'Naozaj sa chceš odhlásiť?';

  @override
  String get logoutButton => 'Odhlásiť';

  @override
  String get cancel => 'Zrušiť';

  @override
  String get arucoScanner => 'ArUco Skener';

  @override
  String get arucoScannerDesc =>
      'Identifikácia PLC zariadení pomocou ArUco identifikátorov';

  @override
  String get devices => 'Zariadenia';

  @override
  String get devicesDesc => 'Zoznam registrovaných PLC zariadení';

  @override
  String get aboutApp => 'O aplikácii';

  @override
  String get aboutDescription =>
      'Mobilná aplikácia na správu a ovládanie PLC zariadení pomocou ArUco identifikátorov.';

  @override
  String get thesis => 'Diplomová práca';

  @override
  String get serverOnline => 'Server dostupný';

  @override
  String get serverOffline => 'Server nedostupný';

  @override
  String serverUnreachable(String url) {
    return 'Server $url nedostupný';
  }

  @override
  String get pointAtAruco => 'Namier na ArUco identifikátor (5x5). ';

  @override
  String found(int count) {
    return 'Nájdené: $count';
  }

  @override
  String get noArucoDetected => 'Žiadny ArUco identifikátor nebol rozpoznaný';

  @override
  String get selectDevice => 'Vyberte zariadenie:';

  @override
  String get detectedDevice => 'Rozpoznané zariadenie:';

  @override
  String get closest => 'Najbližšie (najväčšie)';

  @override
  String get arucoRecognized => 'ArUco identifikátor rozpoznaný';

  @override
  String openPlcQuestion(int id) {
    return 'ID zariadenia: $id\n\nChcete otvoriť ovládanie tohto PLC?';
  }

  @override
  String get open => 'Otvoriť';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get control => 'Ovládanie';

  @override
  String get pump => 'Čerpadlo (Pump)';

  @override
  String get pumpOn => 'Zapnuté';

  @override
  String get pumpOff => 'Vypnuté';

  @override
  String commandSent(String cmd) {
    return 'Príkaz \"$cmd\" odoslaný';
  }

  @override
  String get commandError => 'Chyba pri odosielaní príkazu';

  @override
  String get connectionError => 'Nepodarilo sa pripojiť k serveru';

  @override
  String get tryAgain => 'Skúsiť znova';

  @override
  String deviceNotRegistered(int id) {
    return 'Zariadenie s ArUco ID $id\nnie je registrované';
  }

  @override
  String get backToDashboard => 'Späť na dashboard';

  @override
  String get noDevicesYet => 'Zatiaľ žiadne zariadenia';

  @override
  String serverError(int code) {
    return 'Chyba servera: $code';
  }

  @override
  String get plcSubtitle => 'Ovládanie PLC zariadení';

  @override
  String get noCamera => 'Žiadna kamera nie je dostupná';

  @override
  String cameraError(String error) {
    return 'Chyba kamery: $error';
  }

  @override
  String selectedArucoId(int id) {
    return 'Vybrané ArUco ID: $id';
  }

  @override
  String get continueBtn => 'Pokračovať';

  @override
  String get arucoIdLabel => 'ArUco ID';

  @override
  String get descriptionLabel => 'Popis';

  @override
  String get locationLabel => 'Umiestnenie';

  @override
  String markerSize(String size) {
    return 'Veľkosť: $size px²';
  }

  @override
  String get checkingDevice => 'Overujem zariadenie…';

  @override
  String get deviceFoundNavigating => 'Zariadenie nájdené, otváram ovládanie…';

  @override
  String get roleOperator => 'Operátor';

  @override
  String get roleAdmin => 'Administrátor';

  @override
  String get roleManager => 'Manažér';

  @override
  String get roleMaintenance => 'Údržba';

  @override
  String get noPermission => 'Na túto akciu nemáte oprávnenie';

  @override
  String get userManagement => 'Správa používateľov';

  @override
  String get userManagementDesc => 'Schvaľovanie a správa účtov';

  @override
  String get pendingApproval => 'Čakajúce na schválenie';

  @override
  String get approvedUsers => 'Schválení používatelia';

  @override
  String get approve => 'Schváliť';

  @override
  String get reject => 'Zamietnuť';

  @override
  String get selectRole => 'Zvoľte rolu';

  @override
  String get userApproved => 'Používateľ schválený';

  @override
  String get userRejected => 'Používateľ zamietnutý';

  @override
  String get noPendingUsers => 'Žiadne čakajúce žiadosti';

  @override
  String get accountPendingApproval =>
      'Účet čaká na schválenie administrátorom';

  @override
  String get registrationSent => 'Registrácia odoslaná, čakajte na schválenie';

  @override
  String get deviceFree => 'Zariadenie je voľné';

  @override
  String get loginToDevice => 'Prihlásiť sa na zariadenie';

  @override
  String loginToDeviceConfirm(String name, int id) {
    return 'Chcete sa prihlásiť na zariadenie $name (ArUco $id)?';
  }

  @override
  String get deviceOccupied => 'Zariadenie je obsadené';

  @override
  String deviceOccupiedBy(String email, String role) {
    return 'Na zariadení je prihlásený:\n$email ($role)';
  }

  @override
  String get overrideSession => 'Prevziať zariadenie';

  @override
  String get maintenanceLocked =>
      'Zariadenie je uzamknuté používateľom údržby a nemôže byť prevzaté';

  @override
  String get logoutFromDevice => 'Odhlásiť sa zo zariadenia';

  @override
  String get logoutFromDeviceConfirm =>
      'Naozaj sa chcete odhlásiť zo zariadenia?';

  @override
  String get logoutFromDeviceSuccess => 'Odhlásenie zo zariadenia úspešné';

  @override
  String get loginToDeviceSuccess => 'Prihlásenie na zariadenie úspešné';

  @override
  String get loginToDeviceFailed => 'Prihlásenie na zariadenie zlyhalo';

  @override
  String get settings => 'Nastavenia';

  @override
  String get settingsDesc => 'Jazyk, pripojenie k serveru';

  @override
  String get language => 'Jazyk';

  @override
  String get slovak => 'Slovenčina';

  @override
  String get english => 'Angličtina';

  @override
  String get backendUrl => 'Adresa servera';

  @override
  String get backendUrlHint => 'http://192.168.1.142:8000';

  @override
  String get save => 'Uložiť';

  @override
  String get saved => 'Uložené';

  @override
  String get backendUrlSaved =>
      'Adresa servera uložená. Reštartujte aplikáciu.';

  @override
  String get invalidUrl => 'Zadajte platnú URL adresu (http://...)';

  @override
  String get addUser => 'Pridať používateľa';

  @override
  String get editRole => 'Zmeniť rolu';

  @override
  String get deleteUser => 'Odstrániť používateľa';

  @override
  String deleteUserConfirm(String email) {
    return 'Naozaj chcete odstrániť používateľa $email?';
  }

  @override
  String get delete => 'Odstrániť';

  @override
  String get userDeleted => 'Používateľ odstránený';

  @override
  String get userCreated => 'Používateľ vytvorený';

  @override
  String get roleChanged => 'Rola zmenená';

  @override
  String get userAlreadyExists => 'Používateľ s týmto e-mailom už existuje';

  @override
  String get resetPassword => 'Resetovať heslo';

  @override
  String resetPasswordConfirm(String email) {
    return 'Zadajte nové dočasné heslo pre $email. Používateľ si bude musieť heslo zmeniť pri ďalšom prihlásení.';
  }

  @override
  String get newPassword => 'Nové heslo';

  @override
  String get passwordReset => 'Heslo bolo resetované';

  @override
  String get changePassword => 'Zmena hesla';

  @override
  String get changePasswordMessage =>
      'Vaše heslo bolo resetované administrátorom. Zadajte si nové heslo.';

  @override
  String get newPasswordRequired => 'Nové heslo je povinné';

  @override
  String get newPasswordTooShort => 'Heslo musí mať aspoň 6 znakov';

  @override
  String get passwordChanged => 'Heslo bolo zmenené';

  @override
  String get passwordChangeFailed => 'Zmena hesla zlyhala';

  @override
  String get welcome => 'Vitajte';

  @override
  String get editUser => 'Upraviť používateľa';

  @override
  String get userUpdated => 'Používateľ aktualizovaný';

  @override
  String get oldPassword => 'Aktuálne heslo';

  @override
  String get oldPasswordRequired => 'Aktuálne heslo je povinné';

  @override
  String get oldPasswordIncorrect => 'Aktuálne heslo nie je správne';

  @override
  String get confirmPassword => 'Potvrdenie nového hesla';

  @override
  String get confirmPasswordRequired => 'Potvrdenie hesla je povinné';

  @override
  String get passwordsDoNotMatch => 'Heslá sa nezhodujú';

  @override
  String get conveyorBelt => 'Dopravníkový pás';

  @override
  String get beltStatus => 'Stav pásu';

  @override
  String get runningForward => 'Beží vpred';

  @override
  String get runningBackward => 'Beží vzad';

  @override
  String get stopped => 'Zastavený';

  @override
  String get sensors => 'Senzory';

  @override
  String get sensor1 => 'Senzor 1';

  @override
  String get sensor2 => 'Senzor 2';

  @override
  String get sensorFree => 'Voľný';

  @override
  String get sensorBlocked => 'Prerušený';

  @override
  String get startForward => 'Štart vpred';

  @override
  String get startBackward => 'Štart vzad';

  @override
  String get stop => 'Stop';

  @override
  String get modeAuto => 'Automatický';

  @override
  String get modeManual => 'Manuálny';

  @override
  String get mode => 'Režim';

  @override
  String get stopActive => 'STOP AKTÍVNY';

  @override
  String get startCycle => 'Štart cyklu';

  @override
  String get manualControl => 'Manuálne ovládanie';

  @override
  String get stateIdle => 'Čakám';

  @override
  String get stateForward => 'Vpred';

  @override
  String get stateDwell => 'Pauza';

  @override
  String get stateBackward => 'Vzad';

  @override
  String get stateEject => 'Vysúvanie';

  @override
  String get stateUnknown => 'Neznámy';

  @override
  String get autoState => 'Stav';

  @override
  String get forward => 'Vpred';

  @override
  String get backward => 'Vzad';

  @override
  String get assistant => 'Asistent';

  @override
  String get assistantWelcome => 'Ahoj! Ako ti môžem pomôcť?';

  @override
  String get assistantHint => 'Napíš správu…';

  @override
  String get plexoIntro =>
      'Ahoj! Som **PLEXO**, tvoj priemyselný asistent pre Scan2Control.\n\nMôžem ti pomôcť s:\n- Otázkami o zariadeniach a ich aktuálnom stave\n- Riešením porúch a odstraňovaním závad\n- Postupmi údržby\n- Technickou dokumentáciou\n\nAko ti môžem dnes pomôcť?';

  @override
  String get knowledgeBase => 'Databáza vedomostí';

  @override
  String get knowledgeBaseDesc => 'Správa vedomostí pre asistenta';

  @override
  String get kbAddEntry => 'Pridať záznam';

  @override
  String get kbEditEntry => 'Upraviť záznam';

  @override
  String get kbDeleteEntry => 'Odstrániť záznam';

  @override
  String kbDeleteConfirm(String title) {
    return 'Naozaj chcete odstrániť záznam \"$title\"?';
  }

  @override
  String get kbTitle => 'Názov';

  @override
  String get kbContent => 'Obsah';

  @override
  String get kbDevice => 'Zariadenie (linka)';

  @override
  String get kbAllDevices => 'Všetky zariadenia';

  @override
  String get kbUploadTxt => 'Nahrať .txt súbor';

  @override
  String get kbEntrySaved => 'Záznam uložený';

  @override
  String get kbEntryDeleted => 'Záznam odstránený';

  @override
  String get kbEmpty => 'Zatiaľ žiadne záznamy';

  @override
  String get addDevice => 'Pridať zariadenie';

  @override
  String get addDeviceScanTitle => 'Naskenujte ArUco identifikátor';

  @override
  String get addDeviceScanDesc =>
      'Naskenujte ArUco identifikátor, ktorý bude priradený novému zariadeniu';

  @override
  String get addDeviceFormTitle => 'Nové zariadenie';

  @override
  String get addDeviceName => 'Názov zariadenia';

  @override
  String get addDeviceNameRequired => 'Názov je povinný';

  @override
  String get addDeviceDescription => 'Popis';

  @override
  String get addDeviceLocation => 'Umiestnenie';

  @override
  String addDeviceArucoAssigned(int id) {
    return 'ArUco ID: $id';
  }

  @override
  String get addDeviceCreated => 'Zariadenie bolo vytvorené';

  @override
  String get addDeviceFailed => 'Nepodarilo sa vytvoriť zariadenie';

  @override
  String addDeviceArucoTaken(int id) {
    return 'ArUco ID $id je už priradené inému zariadeniu';
  }

  @override
  String get unregisteredDevice => 'Neregistrované zariadenie';

  @override
  String get noVariablesConfigured =>
      'Pre toto zariadenie nie sú nakonfigurované premenné';

  @override
  String get addDeviceVarsTitle => 'Konfigurácia premenných';

  @override
  String get addDeviceVarsDesc => 'Definujte vstupy a výstupy zariadenia';

  @override
  String get addVariable => 'Pridať premennú';

  @override
  String get editVariable => 'Upraviť premennú';

  @override
  String get variableName => 'Názov premennej (MQTT)';

  @override
  String get variableNameHint => 'napr. temperature';

  @override
  String get variableNameRequired => 'Názov premennej je povinný';

  @override
  String get variableLabel => 'Zobrazovaný názov';

  @override
  String get variableLabelRequired => 'Názov je povinný';

  @override
  String get variableType => 'Typ';

  @override
  String get variableGroup => 'Skupina';

  @override
  String get variableGroupHint => 'napr. sensors, control';

  @override
  String get variableUnit => 'Jednotka';

  @override
  String get variableUnitHint => 'napr. °C, RPM, bar';

  @override
  String get variableMin => 'Min hodnota';

  @override
  String get variableMax => 'Max hodnota';

  @override
  String get variableCommandName => 'Názov príkazu';

  @override
  String get variableCommandHint => 'MQTT príkaz (voliteľné)';

  @override
  String get variableEnumValues => 'Hodnoty enumu';

  @override
  String get variableEnumKey => 'Kľúč';

  @override
  String get variableEnumLabel => 'Popis';

  @override
  String get addEnumValue => 'Pridať hodnotu';

  @override
  String get typeBoolInput => 'Booleovský indikátor';

  @override
  String get typeBoolOutput => 'Booleovský prepínač';

  @override
  String get typeFloatInput => 'Číselný displej';

  @override
  String get typeIntOutput => 'Číselné ovládanie';

  @override
  String get typeEnumInput => 'Stavový indikátor';

  @override
  String get typeEnumOutput => 'Výberový zoznam';

  @override
  String get skipVariables => 'Preskočiť (nastaviť neskôr)';

  @override
  String get nextStep => 'Ďalej';

  @override
  String get manualEntry => 'Zadať ID ručne';

  @override
  String get generateCode => 'Generovať identifikátor';

  @override
  String get generatingCode => 'Hľadám voľné ID…';

  @override
  String arucoGeneratedId(int id) {
    return 'Vygenerované ArUco ID: $id';
  }

  @override
  String get downloadPng => 'Stiahnuť PNG';

  @override
  String get downloadStl => 'Stiahnuť STL (3D)';

  @override
  String get useThisCode => 'Použiť tento identifikátor';

  @override
  String fileSaved(String path) {
    return 'Uložené: $path';
  }

  @override
  String get savedToGallery => 'PNG uložené do galérie';

  @override
  String savedToDownloads(String filename) {
    return 'STL uložené do Stiahnutých: $filename';
  }

  @override
  String get downloadFailed => 'Stiahnutie zlyhalo';

  @override
  String get noIdAvailable => 'Všetky ArUco ID (0–249) sú obsadené';

  @override
  String get manualEntryTitle => 'Zadajte ArUco ID';

  @override
  String get manualEntryHint => 'ArUco ID (0–249)';

  @override
  String get manualEntryInvalid => 'Zadajte číslo od 0 do 249';

  @override
  String get confirm => 'Potvrdiť';

  @override
  String get commandLogs => 'Logy príkazov';

  @override
  String get commandLogsDesc => 'História príkazov odoslaných na zariadenia';

  @override
  String get commandLogsEmpty => 'Zatiaľ žiadne logy príkazov';

  @override
  String get commandLogsDevice => 'Zariadenie';

  @override
  String get commandLogsUser => 'Používateľ';

  @override
  String get commandLogsCommand => 'Príkaz';

  @override
  String get commandLogsTime => 'Čas';

  @override
  String get commandLogsPeriod => 'Obdobie';

  @override
  String get commandLogsPeriodAll => 'Celé obdobie';

  @override
  String get commandLogsPeriod1h => '1 hodina';

  @override
  String get commandLogsPeriod6h => '6 hodín';

  @override
  String get commandLogsPeriod12h => '12 hodín';

  @override
  String get commandLogsPeriod1d => '1 deň';

  @override
  String get commandLogsPeriod3d => '3 dni';

  @override
  String get commandLogsPeriod7d => '7 dní';

  @override
  String get commandLogsPeriod14d => '14 dní';

  @override
  String get commandLogsPeriod30d => '30 dní';

  @override
  String get commandLogsSource => 'Zdroj';

  @override
  String get commandLogsSuccess => 'Úspešný';

  @override
  String get commandLogsFailed => 'Neúspešný';

  @override
  String get commandLogsAllDevices => 'Všetky zariadenia';

  @override
  String get trueLabelField => 'Popis pre TRUE';

  @override
  String get falseLabelField => 'Popis pre FALSE';

  @override
  String get editDeviceSettings => 'Nastavenia zariadenia';

  @override
  String get deleteDevice => 'Odstrániť zariadenie';

  @override
  String deleteDeviceConfirm(String name) {
    return 'Naozaj chcete odstrániť zariadenie \"$name\"? Táto akcia je nevratná.';
  }

  @override
  String get deviceDeleted => 'Zariadenie odstránené';

  @override
  String get deviceDeleteFailed => 'Nepodarilo sa odstrániť zariadenie';

  @override
  String get assistantUrl => 'URL adresa asistenta';

  @override
  String get assistantUrlHint => 'http://192.168.1.142:8100';

  @override
  String requestFailed(int code) {
    return 'Požiadavka zlyhala: $code';
  }

  @override
  String get statsMachines => 'Zariadenia';

  @override
  String get statsUsers => 'Používatelia';

  @override
  String get statsOnline => 'online';

  @override
  String get statsOffline => 'offline';

  @override
  String activeUser(String name) {
    return 'Aktívny: $name';
  }

  @override
  String get profile => 'Profil';

  @override
  String get profileSaved => 'Profil uložený';

  @override
  String get groupMode => 'Režim';

  @override
  String get groupStatus => 'Stav';

  @override
  String get groupBelt => 'Pás';

  @override
  String get groupSensors => 'Senzory';

  @override
  String get groupControl => 'Ovládanie';
}
