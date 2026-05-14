// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Scan2Control';

  @override
  String get plcManagement => 'PLC Device Management';

  @override
  String get login => 'Login';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loggingIn => 'Signing in…';

  @override
  String get email => 'E-mail';

  @override
  String get emailRequired => 'E-mail is required';

  @override
  String get emailInvalid => 'Enter a valid e-mail';

  @override
  String get password => 'Password';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get invalidCredentials => 'Invalid credentials';

  @override
  String get noAccount => 'Don\'t have an account? Register';

  @override
  String get registration => 'Registration';

  @override
  String get register => 'Create account';

  @override
  String get registering => 'Registering…';

  @override
  String get name => 'First name';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get surname => 'Last name';

  @override
  String get surnameRequired => 'Last name is required';

  @override
  String get passwordMin6 => 'Password (min 6 chars)';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters';

  @override
  String get accountCreated => 'Account created — please sign in.';

  @override
  String get registrationFailed => 'Registration failed';

  @override
  String get hasAccount => 'Already have an account? Sign in';

  @override
  String get logout => 'Sign out';

  @override
  String get logoutConfirm => 'Sign out?';

  @override
  String get logoutMessage => 'Are you sure you want to sign out?';

  @override
  String get logoutButton => 'Sign out';

  @override
  String get cancel => 'Cancel';

  @override
  String get arucoScanner => 'ArUco Scanner';

  @override
  String get arucoScannerDesc => 'Identify PLC devices using ArUco identifiers';

  @override
  String get devices => 'Devices';

  @override
  String get devicesDesc => 'List of registered PLC devices';

  @override
  String get aboutApp => 'About';

  @override
  String get aboutDescription =>
      'Mobile application for managing and controlling PLC devices using ArUco identifiers.';

  @override
  String get thesis => 'Diploma Thesis';

  @override
  String get serverOnline => 'Server online';

  @override
  String get serverOffline => 'Server offline';

  @override
  String serverUnreachable(String url) {
    return 'Server $url unreachable';
  }

  @override
  String get pointAtAruco => 'Point at an ArUco identifier (5x5). ';

  @override
  String found(int count) {
    return 'Found: $count';
  }

  @override
  String get noArucoDetected => 'No ArUco identifier detected';

  @override
  String get selectDevice => 'Select device:';

  @override
  String get detectedDevice => 'Detected device:';

  @override
  String get closest => 'Closest (largest)';

  @override
  String get arucoRecognized => 'ArUco identifier recognized';

  @override
  String openPlcQuestion(int id) {
    return 'Device ID: $id\n\nDo you want to open this PLC control?';
  }

  @override
  String get open => 'Open';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get control => 'Control';

  @override
  String get pump => 'Pump';

  @override
  String get pumpOn => 'On';

  @override
  String get pumpOff => 'Off';

  @override
  String commandSent(String cmd) {
    return 'Command \"$cmd\" sent';
  }

  @override
  String get commandError => 'Error sending command';

  @override
  String get connectionError => 'Could not connect to server';

  @override
  String get tryAgain => 'Try again';

  @override
  String deviceNotRegistered(int id) {
    return 'Device with ArUco ID $id\nis not registered';
  }

  @override
  String get backToDashboard => 'Back to dashboard';

  @override
  String get noDevicesYet => 'No devices yet';

  @override
  String serverError(int code) {
    return 'Server error: $code';
  }

  @override
  String get plcSubtitle => 'PLC Device Control';

  @override
  String get noCamera => 'No camera available';

  @override
  String cameraError(String error) {
    return 'Camera error: $error';
  }

  @override
  String selectedArucoId(int id) {
    return 'Selected ArUco ID: $id';
  }

  @override
  String get continueBtn => 'Continue';

  @override
  String get arucoIdLabel => 'ArUco ID';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get locationLabel => 'Location';

  @override
  String markerSize(String size) {
    return 'Size: $size px²';
  }

  @override
  String get checkingDevice => 'Checking device…';

  @override
  String get deviceFoundNavigating => 'Device found, opening control…';

  @override
  String get roleOperator => 'Operator';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleMaintenance => 'Maintenance';

  @override
  String get noPermission => 'You don\'t have permission for this action';

  @override
  String get userManagement => 'User Management';

  @override
  String get userManagementDesc => 'Approve and manage accounts';

  @override
  String get pendingApproval => 'Pending Approval';

  @override
  String get approvedUsers => 'Approved Users';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get selectRole => 'Select role';

  @override
  String get userApproved => 'User approved';

  @override
  String get userRejected => 'User rejected';

  @override
  String get noPendingUsers => 'No pending requests';

  @override
  String get accountPendingApproval =>
      'Account is pending administrator approval';

  @override
  String get registrationSent => 'Registration submitted, wait for approval';

  @override
  String get deviceFree => 'Device is free';

  @override
  String get loginToDevice => 'Login to device';

  @override
  String loginToDeviceConfirm(String name, int id) {
    return 'Do you want to login to device $name (ArUco $id)?';
  }

  @override
  String get deviceOccupied => 'Device is occupied';

  @override
  String deviceOccupiedBy(String email, String role) {
    return 'Currently logged in:\n$email ($role)';
  }

  @override
  String get overrideSession => 'Override session';

  @override
  String get maintenanceLocked =>
      'Device is locked by a maintenance user and cannot be overridden';

  @override
  String get logoutFromDevice => 'Logout from device';

  @override
  String get logoutFromDeviceConfirm =>
      'Are you sure you want to logout from this device?';

  @override
  String get logoutFromDeviceSuccess => 'Successfully logged out from device';

  @override
  String get loginToDeviceSuccess => 'Successfully logged in to device';

  @override
  String get loginToDeviceFailed => 'Failed to login to device';

  @override
  String get settings => 'Settings';

  @override
  String get settingsDesc => 'Language, server connection';

  @override
  String get language => 'Language';

  @override
  String get slovak => 'Slovak';

  @override
  String get english => 'English';

  @override
  String get backendUrl => 'Server address';

  @override
  String get backendUrlHint => 'http://192.168.1.142:8000';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get backendUrlSaved =>
      'Server address saved. Restart the application.';

  @override
  String get invalidUrl => 'Enter a valid URL (http://...)';

  @override
  String get addUser => 'Add user';

  @override
  String get editRole => 'Change role';

  @override
  String get deleteUser => 'Delete user';

  @override
  String deleteUserConfirm(String email) {
    return 'Are you sure you want to delete user $email?';
  }

  @override
  String get delete => 'Delete';

  @override
  String get userDeleted => 'User deleted';

  @override
  String get userCreated => 'User created';

  @override
  String get roleChanged => 'Role changed';

  @override
  String get userAlreadyExists => 'User with this email already exists';

  @override
  String get resetPassword => 'Reset password';

  @override
  String resetPasswordConfirm(String email) {
    return 'Enter a new temporary password for $email. The user will need to change it on next login.';
  }

  @override
  String get newPassword => 'New password';

  @override
  String get passwordReset => 'Password has been reset';

  @override
  String get changePassword => 'Change password';

  @override
  String get changePasswordMessage =>
      'Your password was reset by an administrator. Please set a new password.';

  @override
  String get newPasswordRequired => 'New password is required';

  @override
  String get newPasswordTooShort => 'Password must be at least 6 characters';

  @override
  String get passwordChanged => 'Password changed successfully';

  @override
  String get passwordChangeFailed => 'Failed to change password';

  @override
  String get welcome => 'Welcome';

  @override
  String get editUser => 'Edit user';

  @override
  String get userUpdated => 'User updated';

  @override
  String get oldPassword => 'Current password';

  @override
  String get oldPasswordRequired => 'Current password is required';

  @override
  String get oldPasswordIncorrect => 'Current password is incorrect';

  @override
  String get confirmPassword => 'Confirm new password';

  @override
  String get confirmPasswordRequired => 'Password confirmation is required';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get conveyorBelt => 'Conveyor belt';

  @override
  String get beltStatus => 'Belt status';

  @override
  String get runningForward => 'Running forward';

  @override
  String get runningBackward => 'Running backward';

  @override
  String get stopped => 'Stopped';

  @override
  String get sensors => 'Sensors';

  @override
  String get sensor1 => 'Sensor 1';

  @override
  String get sensor2 => 'Sensor 2';

  @override
  String get sensorFree => 'Free';

  @override
  String get sensorBlocked => 'Blocked';

  @override
  String get startForward => 'Start forward';

  @override
  String get startBackward => 'Start backward';

  @override
  String get stop => 'Stop';

  @override
  String get modeAuto => 'Automatic';

  @override
  String get modeManual => 'Manual';

  @override
  String get mode => 'Mode';

  @override
  String get stopActive => 'STOP ACTIVE';

  @override
  String get startCycle => 'Start cycle';

  @override
  String get manualControl => 'Manual control';

  @override
  String get stateIdle => 'Idle';

  @override
  String get stateForward => 'Forward';

  @override
  String get stateDwell => 'Dwell';

  @override
  String get stateBackward => 'Backward';

  @override
  String get stateEject => 'Eject';

  @override
  String get stateUnknown => 'Unknown';

  @override
  String get autoState => 'State';

  @override
  String get forward => 'Forward';

  @override
  String get backward => 'Backward';

  @override
  String get assistant => 'Assistant';

  @override
  String get assistantWelcome => 'Hi! How can I help you?';

  @override
  String get assistantHint => 'Write a message…';

  @override
  String get plexoIntro =>
      'Hello! I\'m **PLEXO**, your industrial assistant for Scan2Control.\n\nI can help you with:\n- Questions about devices and their current status\n- Troubleshooting and fault resolution\n- Maintenance procedures\n- Technical documentation\n\nHow can I help you today?';

  @override
  String get knowledgeBase => 'Knowledge Base';

  @override
  String get knowledgeBaseDesc => 'Manage assistant knowledge';

  @override
  String get kbAddEntry => 'Add entry';

  @override
  String get kbEditEntry => 'Edit entry';

  @override
  String get kbDeleteEntry => 'Delete entry';

  @override
  String kbDeleteConfirm(String title) {
    return 'Are you sure you want to delete \"$title\"?';
  }

  @override
  String get kbTitle => 'Title';

  @override
  String get kbContent => 'Content';

  @override
  String get kbDevice => 'Device (line)';

  @override
  String get kbAllDevices => 'All devices';

  @override
  String get kbUploadTxt => 'Upload .txt file';

  @override
  String get kbEntrySaved => 'Entry saved';

  @override
  String get kbEntryDeleted => 'Entry deleted';

  @override
  String get kbEmpty => 'No entries yet';

  @override
  String get addDevice => 'Add device';

  @override
  String get addDeviceScanTitle => 'Scan ArUco identifier';

  @override
  String get addDeviceScanDesc =>
      'Scan the ArUco identifier that will be assigned to the new device';

  @override
  String get addDeviceFormTitle => 'New device';

  @override
  String get addDeviceName => 'Device name';

  @override
  String get addDeviceNameRequired => 'Name is required';

  @override
  String get addDeviceDescription => 'Description';

  @override
  String get addDeviceLocation => 'Location';

  @override
  String addDeviceArucoAssigned(int id) {
    return 'ArUco ID: $id';
  }

  @override
  String get addDeviceCreated => 'Device created';

  @override
  String get addDeviceFailed => 'Failed to create device';

  @override
  String addDeviceArucoTaken(int id) {
    return 'ArUco ID $id is already assigned to another device';
  }

  @override
  String get unregisteredDevice => 'Unregistered device';

  @override
  String get noVariablesConfigured => 'No variables configured for this device';

  @override
  String get addDeviceVarsTitle => 'Configure variables';

  @override
  String get addDeviceVarsDesc => 'Define inputs and outputs for this device';

  @override
  String get addVariable => 'Add variable';

  @override
  String get editVariable => 'Edit variable';

  @override
  String get variableName => 'Variable name (MQTT)';

  @override
  String get variableNameHint => 'e.g. temperature';

  @override
  String get variableNameRequired => 'Variable name is required';

  @override
  String get variableLabel => 'Display label';

  @override
  String get variableLabelRequired => 'Label is required';

  @override
  String get variableType => 'Type';

  @override
  String get variableGroup => 'Group';

  @override
  String get variableGroupHint => 'e.g. sensors, control';

  @override
  String get variableUnit => 'Unit';

  @override
  String get variableUnitHint => 'e.g. °C, RPM, bar';

  @override
  String get variableMin => 'Min value';

  @override
  String get variableMax => 'Max value';

  @override
  String get variableCommandName => 'Command name';

  @override
  String get variableCommandHint => 'MQTT command (optional)';

  @override
  String get variableEnumValues => 'Enum values';

  @override
  String get variableEnumKey => 'Key';

  @override
  String get variableEnumLabel => 'Label';

  @override
  String get addEnumValue => 'Add value';

  @override
  String get typeBoolInput => 'Boolean indicator';

  @override
  String get typeBoolOutput => 'Boolean switch';

  @override
  String get typeFloatInput => 'Numeric display';

  @override
  String get typeIntOutput => 'Numeric control';

  @override
  String get typeEnumInput => 'Status indicator';

  @override
  String get typeEnumOutput => 'Dropdown select';

  @override
  String get skipVariables => 'Skip (configure later)';

  @override
  String get nextStep => 'Next';

  @override
  String get manualEntry => 'Enter ID manually';

  @override
  String get generateCode => 'Generate identifier';

  @override
  String get generatingCode => 'Finding available ID…';

  @override
  String arucoGeneratedId(int id) {
    return 'Generated ArUco ID: $id';
  }

  @override
  String get downloadPng => 'Download PNG';

  @override
  String get downloadStl => 'Download STL (3D)';

  @override
  String get useThisCode => 'Use this identifier';

  @override
  String fileSaved(String path) {
    return 'Saved: $path';
  }

  @override
  String get savedToGallery => 'PNG saved to gallery';

  @override
  String savedToDownloads(String filename) {
    return 'STL saved to Downloads: $filename';
  }

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get noIdAvailable => 'All ArUco IDs (0–249) are already in use';

  @override
  String get manualEntryTitle => 'Enter ArUco ID';

  @override
  String get manualEntryHint => 'ArUco ID (0–249)';

  @override
  String get manualEntryInvalid => 'Enter a number between 0 and 249';

  @override
  String get confirm => 'Confirm';

  @override
  String get commandLogs => 'Command Logs';

  @override
  String get commandLogsDesc => 'History of commands sent to devices';

  @override
  String get commandLogsEmpty => 'No command logs yet';

  @override
  String get commandLogsDevice => 'Device';

  @override
  String get commandLogsUser => 'User';

  @override
  String get commandLogsCommand => 'Command';

  @override
  String get commandLogsTime => 'Time';

  @override
  String get commandLogsPeriod => 'Period';

  @override
  String get commandLogsPeriodAll => 'All time';

  @override
  String get commandLogsPeriod1h => '1 hour';

  @override
  String get commandLogsPeriod6h => '6 hours';

  @override
  String get commandLogsPeriod12h => '12 hours';

  @override
  String get commandLogsPeriod1d => '1 day';

  @override
  String get commandLogsPeriod3d => '3 days';

  @override
  String get commandLogsPeriod7d => '7 days';

  @override
  String get commandLogsPeriod14d => '14 days';

  @override
  String get commandLogsPeriod30d => '30 days';

  @override
  String get commandLogsSource => 'Source';

  @override
  String get commandLogsSuccess => 'Success';

  @override
  String get commandLogsFailed => 'Failed';

  @override
  String get commandLogsAllDevices => 'All devices';

  @override
  String get trueLabelField => 'Label for TRUE';

  @override
  String get falseLabelField => 'Label for FALSE';

  @override
  String get editDeviceSettings => 'Device settings';

  @override
  String get deleteDevice => 'Delete device';

  @override
  String deleteDeviceConfirm(String name) {
    return 'Are you sure you want to delete device \"$name\"? This action cannot be undone.';
  }

  @override
  String get deviceDeleted => 'Device deleted';

  @override
  String get deviceDeleteFailed => 'Failed to delete device';

  @override
  String get assistantUrl => 'Assistant URL';

  @override
  String get assistantUrlHint => 'http://192.168.1.142:8100';

  @override
  String requestFailed(int code) {
    return 'Request failed: $code';
  }

  @override
  String get statsMachines => 'Devices';

  @override
  String get statsUsers => 'Users';

  @override
  String get statsOnline => 'online';

  @override
  String get statsOffline => 'offline';

  @override
  String activeUser(String name) {
    return 'Active: $name';
  }

  @override
  String get profile => 'Profile';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get groupMode => 'Mode';

  @override
  String get groupStatus => 'Status';

  @override
  String get groupBelt => 'Belt';

  @override
  String get groupSensors => 'Sensors';

  @override
  String get groupControl => 'Control';
}
