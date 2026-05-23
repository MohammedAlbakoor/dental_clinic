import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.g.dart';
import 'app_localizations_en.g.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.g.dart';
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Dental Clinic ERP'**
  String get appTitle;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @patients.
  ///
  /// In en, this message translates to:
  /// **'Patients'**
  String get patients;

  /// No description provided for @appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get appointments;

  /// No description provided for @visits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get visits;

  /// No description provided for @dentalChart.
  ///
  /// In en, this message translates to:
  /// **'Dental Chart'**
  String get dentalChart;

  /// No description provided for @treatmentPlans.
  ///
  /// In en, this message translates to:
  /// **'Treatment Plans'**
  String get treatmentPlans;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @accounting.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get accounting;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @suppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliers;

  /// No description provided for @labWorks.
  ///
  /// In en, this message translates to:
  /// **'Lab Works'**
  String get labWorks;

  /// No description provided for @doctors.
  ///
  /// In en, this message translates to:
  /// **'Doctors'**
  String get doctors;

  /// No description provided for @employees.
  ///
  /// In en, this message translates to:
  /// **'Employees'**
  String get employees;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get assets;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @roles.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get roles;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @globalSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search patients, visits, invoices'**
  String get globalSearchHint;

  /// No description provided for @globalSearchMinChars.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters to search.'**
  String get globalSearchMinChars;

  /// No description provided for @globalSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching records found.'**
  String get globalSearchNoResults;

  /// No description provided for @syncOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get syncPending;

  /// No description provided for @syncUnknown.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get syncUnknown;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get quickAdd;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @mainBranch.
  ///
  /// In en, this message translates to:
  /// **'Main Branch'**
  String get mainBranch;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @toggleNavigation.
  ///
  /// In en, this message translates to:
  /// **'Toggle navigation'**
  String get toggleNavigation;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @userMenu.
  ///
  /// In en, this message translates to:
  /// **'User menu'**
  String get userMenu;

  /// No description provided for @foundationReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Foundation ready'**
  String get foundationReadyTitle;

  /// No description provided for @foundationReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'The app shell, routing, theme, localization, API, connectivity, secure storage, and business navigation are active.'**
  String get foundationReadyMessage;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'The requested route is not registered in the foundation router.'**
  String get notFoundMessage;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the clinic'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your clinic account to access the workspace.'**
  String get loginSubtitle;

  /// No description provided for @emailOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Email or phone'**
  String get emailOrPhone;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Password recovery'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and the system will send a password reset link if the account exists.'**
  String get forgotPasswordMessage;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address from the reset link and choose a new strong password.'**
  String get resetPasswordMessage;

  /// No description provided for @resetToken.
  ///
  /// In en, this message translates to:
  /// **'Reset token'**
  String get resetToken;

  /// No description provided for @resetPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordAction;

  /// No description provided for @passwordReset.
  ///
  /// In en, this message translates to:
  /// **'Password reset'**
  String get passwordReset;

  /// No description provided for @passwordResetSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'You can now sign in with the new password.'**
  String get passwordResetSuccessMessage;

  /// No description provided for @passwordConfirmationMismatch.
  ///
  /// In en, this message translates to:
  /// **'Password confirmation does not match.'**
  String get passwordConfirmationMismatch;

  /// No description provided for @passwordStrongRequirement.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters with uppercase, lowercase, a number, and a symbol.'**
  String get passwordStrongRequirement;

  /// No description provided for @passwordMustBeDifferent.
  ///
  /// In en, this message translates to:
  /// **'The new password must be different from the current password.'**
  String get passwordMustBeDifferent;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get backToLogin;

  /// No description provided for @offlineSessionActive.
  ///
  /// In en, this message translates to:
  /// **'Offline session'**
  String get offlineSessionActive;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get loginFailed;

  /// No description provided for @accessDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Access denied'**
  String get accessDeniedTitle;

  /// No description provided for @accessDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account does not have permission to open this screen.'**
  String get accessDeniedMessage;

  /// No description provided for @noVisiblePermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No available workspace'**
  String get noVisiblePermissionsTitle;

  /// No description provided for @noVisiblePermissionsMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account is active, but it does not have permission to open any workspace page. Contact an administrator to assign a role or permissions.'**
  String get noVisiblePermissionsMessage;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blocked;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @addUser.
  ///
  /// In en, this message translates to:
  /// **'Add user'**
  String get addUser;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get editUser;

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get deleteUser;

  /// No description provided for @deleteUserMessage.
  ///
  /// In en, this message translates to:
  /// **'This user will be disabled from future sign-ins after deletion.'**
  String get deleteUserMessage;

  /// No description provided for @addRole.
  ///
  /// In en, this message translates to:
  /// **'Add role'**
  String get addRole;

  /// No description provided for @editRole.
  ///
  /// In en, this message translates to:
  /// **'Edit role'**
  String get editRole;

  /// No description provided for @deleteRole.
  ///
  /// In en, this message translates to:
  /// **'Delete role'**
  String get deleteRole;

  /// No description provided for @deleteRoleMessage.
  ///
  /// In en, this message translates to:
  /// **'This role will be removed from users that depend on it.'**
  String get deleteRoleMessage;

  /// No description provided for @systemRole.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemRole;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @permissionMatrix.
  ///
  /// In en, this message translates to:
  /// **'Permission matrix'**
  String get permissionMatrix;

  /// No description provided for @permissionKey.
  ///
  /// In en, this message translates to:
  /// **'Permission key'**
  String get permissionKey;

  /// No description provided for @permissionGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get permissionGroup;

  /// No description provided for @assignedRoles.
  ///
  /// In en, this message translates to:
  /// **'Assigned roles'**
  String get assignedRoles;

  /// No description provided for @noRole.
  ///
  /// In en, this message translates to:
  /// **'No role'**
  String get noRole;

  /// No description provided for @optionalPassword.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get optionalPassword;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get passwordMinLength;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @operationFailed.
  ///
  /// In en, this message translates to:
  /// **'Operation failed'**
  String get operationFailed;

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get updated;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @sessionOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get sessionOffline;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @avatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get avatar;

  /// No description provided for @fileNumber.
  ///
  /// In en, this message translates to:
  /// **'File number'**
  String get fileNumber;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Birth date'**
  String get birthDate;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @vip.
  ///
  /// In en, this message translates to:
  /// **'VIP'**
  String get vip;

  /// No description provided for @pendingSync.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get pendingSync;

  /// No description provided for @addPatient.
  ///
  /// In en, this message translates to:
  /// **'Add patient'**
  String get addPatient;

  /// No description provided for @editPatient.
  ///
  /// In en, this message translates to:
  /// **'Edit patient'**
  String get editPatient;

  /// No description provided for @noPatientsTitle.
  ///
  /// In en, this message translates to:
  /// **'No patients'**
  String get noPatientsTitle;

  /// No description provided for @noPatientsMessage.
  ///
  /// In en, this message translates to:
  /// **'Create the first patient profile to start the clinical workflow.'**
  String get noPatientsMessage;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchPatientsHint.
  ///
  /// In en, this message translates to:
  /// **'Name, phone, WhatsApp, or file number'**
  String get searchPatientsHint;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @branchId.
  ///
  /// In en, this message translates to:
  /// **'Branch ID'**
  String get branchId;

  /// No description provided for @doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get doctor;

  /// No description provided for @doctorId.
  ///
  /// In en, this message translates to:
  /// **'Doctor ID'**
  String get doctorId;

  /// No description provided for @inactiveDays.
  ///
  /// In en, this message translates to:
  /// **'Inactive days'**
  String get inactiveDays;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @newest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get newest;

  /// No description provided for @lastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit'**
  String get lastVisit;

  /// No description provided for @nextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next appointment'**
  String get nextAppointment;

  /// No description provided for @debtAmount.
  ///
  /// In en, this message translates to:
  /// **'Debt amount'**
  String get debtAmount;

  /// No description provided for @hasDebt.
  ///
  /// In en, this message translates to:
  /// **'Has debt'**
  String get hasDebt;

  /// No description provided for @tableView.
  ///
  /// In en, this message translates to:
  /// **'Table view'**
  String get tableView;

  /// No description provided for @cardView.
  ///
  /// In en, this message translates to:
  /// **'Card view'**
  String get cardView;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @autoGeneratedOffline.
  ///
  /// In en, this message translates to:
  /// **'Auto-generated if empty'**
  String get autoGeneratedOffline;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @imagesAndXrays.
  ///
  /// In en, this message translates to:
  /// **'Images & X-rays'**
  String get imagesAndXrays;

  /// No description provided for @prescriptions.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions'**
  String get prescriptions;

  /// No description provided for @consentForms.
  ///
  /// In en, this message translates to:
  /// **'Consent Forms'**
  String get consentForms;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @addVisit.
  ///
  /// In en, this message translates to:
  /// **'Add visit'**
  String get addVisit;

  /// No description provided for @addAppointment.
  ///
  /// In en, this message translates to:
  /// **'Add appointment'**
  String get addAppointment;

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get addPayment;

  /// No description provided for @uploadFile.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get uploadFile;

  /// No description provided for @medicalAlerts.
  ///
  /// In en, this message translates to:
  /// **'Medical alerts'**
  String get medicalAlerts;

  /// No description provided for @noMedicalAlerts.
  ///
  /// In en, this message translates to:
  /// **'No medical alerts recorded.'**
  String get noMedicalAlerts;

  /// No description provided for @currentTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current treatment plan'**
  String get currentTreatmentPlan;

  /// No description provided for @financialSummary.
  ///
  /// In en, this message translates to:
  /// **'Financial summary'**
  String get financialSummary;

  /// No description provided for @recentImages.
  ///
  /// In en, this message translates to:
  /// **'Recent images'**
  String get recentImages;

  /// No description provided for @medicalHistory.
  ///
  /// In en, this message translates to:
  /// **'Medical history'**
  String get medicalHistory;

  /// No description provided for @allergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get allergies;

  /// No description provided for @chronicDiseases.
  ///
  /// In en, this message translates to:
  /// **'Chronic diseases'**
  String get chronicDiseases;

  /// No description provided for @currentMedications.
  ///
  /// In en, this message translates to:
  /// **'Current medications'**
  String get currentMedications;

  /// No description provided for @previousSurgeries.
  ///
  /// In en, this message translates to:
  /// **'Previous surgeries'**
  String get previousSurgeries;

  /// No description provided for @diabetes.
  ///
  /// In en, this message translates to:
  /// **'Diabetes'**
  String get diabetes;

  /// No description provided for @hypertension.
  ///
  /// In en, this message translates to:
  /// **'Hypertension'**
  String get hypertension;

  /// No description provided for @heartDisease.
  ///
  /// In en, this message translates to:
  /// **'Heart disease'**
  String get heartDisease;

  /// No description provided for @smoker.
  ///
  /// In en, this message translates to:
  /// **'Smoker'**
  String get smoker;

  /// No description provided for @medicalNotes.
  ///
  /// In en, this message translates to:
  /// **'Medical notes'**
  String get medicalNotes;

  /// No description provided for @saveMedicalHistory.
  ///
  /// In en, this message translates to:
  /// **'Save medical history'**
  String get saveMedicalHistory;

  /// No description provided for @noTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'No timeline events'**
  String get noTimelineTitle;

  /// No description provided for @noTimelineMessage.
  ///
  /// In en, this message translates to:
  /// **'Patient activity will appear here as modules create events.'**
  String get noTimelineMessage;

  /// No description provided for @permanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get permanent;

  /// No description provided for @deciduous.
  ///
  /// In en, this message translates to:
  /// **'Deciduous'**
  String get deciduous;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get allStatuses;

  /// No description provided for @current.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get planned;

  /// No description provided for @inProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get inProgress;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @historical.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get historical;

  /// No description provided for @showHistory.
  ///
  /// In en, this message translates to:
  /// **'Show history'**
  String get showHistory;

  /// No description provided for @addDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'Add diagnosis'**
  String get addDiagnosis;

  /// No description provided for @addTreatment.
  ///
  /// In en, this message translates to:
  /// **'Add treatment'**
  String get addTreatment;

  /// No description provided for @printExport.
  ///
  /// In en, this message translates to:
  /// **'Print/export'**
  String get printExport;

  /// No description provided for @selectToothTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a tooth'**
  String get selectToothTitle;

  /// No description provided for @selectToothMessage.
  ///
  /// In en, this message translates to:
  /// **'Select one or more teeth on the odontogram before adding chart data.'**
  String get selectToothMessage;

  /// No description provided for @tooth.
  ///
  /// In en, this message translates to:
  /// **'Tooth'**
  String get tooth;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'selected'**
  String get selected;

  /// No description provided for @currentStatus.
  ///
  /// In en, this message translates to:
  /// **'Current status'**
  String get currentStatus;

  /// No description provided for @healthyNoRecords.
  ///
  /// In en, this message translates to:
  /// **'Healthy, no chart records.'**
  String get healthyNoRecords;

  /// No description provided for @currentProblems.
  ///
  /// In en, this message translates to:
  /// **'Current problems'**
  String get currentProblems;

  /// No description provided for @noCurrentProblems.
  ///
  /// In en, this message translates to:
  /// **'No current problems.'**
  String get noCurrentProblems;

  /// No description provided for @plannedTreatments.
  ///
  /// In en, this message translates to:
  /// **'Diagnoses in treatment plan'**
  String get plannedTreatments;

  /// No description provided for @noPlannedTreatments.
  ///
  /// In en, this message translates to:
  /// **'No diagnoses linked to a treatment plan.'**
  String get noPlannedTreatments;

  /// No description provided for @previousTreatments.
  ///
  /// In en, this message translates to:
  /// **'Previous/closed diagnoses'**
  String get previousTreatments;

  /// No description provided for @noPreviousTreatments.
  ///
  /// In en, this message translates to:
  /// **'No previous or closed diagnoses.'**
  String get noPreviousTreatments;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @addProblem.
  ///
  /// In en, this message translates to:
  /// **'Add problem'**
  String get addProblem;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @markCompleted.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get markCompleted;

  /// No description provided for @addImageXray.
  ///
  /// In en, this message translates to:
  /// **'Add image/X-ray'**
  String get addImageXray;

  /// No description provided for @addToTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Add to treatment plan'**
  String get addToTreatmentPlan;

  /// No description provided for @createInvoiceItem.
  ///
  /// In en, this message translates to:
  /// **'Create invoice item'**
  String get createInvoiceItem;

  /// No description provided for @conditionList.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis list'**
  String get conditionList;

  /// No description provided for @toothTimeline.
  ///
  /// In en, this message translates to:
  /// **'Tooth timeline'**
  String get toothTimeline;

  /// No description provided for @surface.
  ///
  /// In en, this message translates to:
  /// **'Surface'**
  String get surface;

  /// No description provided for @syncConflict.
  ///
  /// In en, this message translates to:
  /// **'Sync conflict'**
  String get syncConflict;

  /// No description provided for @syncConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'This tooth was changed on another device. Review the server version before syncing.'**
  String get syncConflictMessage;

  /// No description provided for @syncConflictRequiresReview.
  ///
  /// In en, this message translates to:
  /// **'Sync conflict requires review'**
  String get syncConflictRequiresReview;

  /// No description provided for @noToothTimeline.
  ///
  /// In en, this message translates to:
  /// **'No tooth events yet.'**
  String get noToothTimeline;

  /// No description provided for @relatedVisits.
  ///
  /// In en, this message translates to:
  /// **'Related visits'**
  String get relatedVisits;

  /// No description provided for @relatedFiles.
  ///
  /// In en, this message translates to:
  /// **'Files/images'**
  String get relatedFiles;

  /// No description provided for @relatedPlans.
  ///
  /// In en, this message translates to:
  /// **'Treatment plans'**
  String get relatedPlans;

  /// No description provided for @toothFinancialSummary.
  ///
  /// In en, this message translates to:
  /// **'Tooth finance'**
  String get toothFinancialSummary;

  /// No description provided for @relatedAppointmentsVisits.
  ///
  /// In en, this message translates to:
  /// **'Appointments and visits'**
  String get relatedAppointmentsVisits;

  /// No description provided for @previousDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'Previous diagnoses'**
  String get previousDiagnoses;

  /// No description provided for @performedProcedures.
  ///
  /// In en, this message translates to:
  /// **'Performed procedures'**
  String get performedProcedures;

  /// No description provided for @toothNotes.
  ///
  /// In en, this message translates to:
  /// **'Tooth notes'**
  String get toothNotes;

  /// No description provided for @noNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes recorded.'**
  String get noNotes;

  /// No description provided for @condition.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get condition;

  /// No description provided for @severity.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get severity;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @urgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get urgent;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @noDataTitle.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noDataTitle;

  /// No description provided for @noDataMessage.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to show yet.'**
  String get noDataMessage;

  /// No description provided for @noQuickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No quick actions'**
  String get noQuickActionsTitle;

  /// No description provided for @noQuickActionsMessage.
  ///
  /// In en, this message translates to:
  /// **'Quick actions will be configured by later modules.'**
  String get noQuickActionsMessage;

  /// No description provided for @patient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get patient;

  /// No description provided for @chair.
  ///
  /// In en, this message translates to:
  /// **'Chair'**
  String get chair;

  /// No description provided for @chairId.
  ///
  /// In en, this message translates to:
  /// **'Chair ID'**
  String get chairId;

  /// No description provided for @calendarView.
  ///
  /// In en, this message translates to:
  /// **'Calendar view'**
  String get calendarView;

  /// No description provided for @dayView.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get dayView;

  /// No description provided for @weekView.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get weekView;

  /// No description provided for @monthView.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthView;

  /// No description provided for @groupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get groupBy;

  /// No description provided for @noGrouping.
  ///
  /// In en, this message translates to:
  /// **'No grouping'**
  String get noGrouping;

  /// No description provided for @doctorColumns.
  ///
  /// In en, this message translates to:
  /// **'Doctor columns'**
  String get doctorColumns;

  /// No description provided for @chairColumns.
  ///
  /// In en, this message translates to:
  /// **'Chair columns'**
  String get chairColumns;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @showWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Show waiting list'**
  String get showWaitingList;

  /// No description provided for @waitingList.
  ///
  /// In en, this message translates to:
  /// **'Waiting list'**
  String get waitingList;

  /// No description provided for @waitingListItem.
  ///
  /// In en, this message translates to:
  /// **'Waiting list item'**
  String get waitingListItem;

  /// No description provided for @noWaitingListTitle.
  ///
  /// In en, this message translates to:
  /// **'No waiting list'**
  String get noWaitingListTitle;

  /// No description provided for @noWaitingListMessage.
  ///
  /// In en, this message translates to:
  /// **'Patients waiting for an opening will appear here.'**
  String get noWaitingListMessage;

  /// No description provided for @noAppointmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No appointments'**
  String get noAppointmentsTitle;

  /// No description provided for @noAppointmentsMessage.
  ///
  /// In en, this message translates to:
  /// **'Double-click a calendar slot or create an appointment to start scheduling.'**
  String get noAppointmentsMessage;

  /// No description provided for @appointmentDetails.
  ///
  /// In en, this message translates to:
  /// **'Appointment details'**
  String get appointmentDetails;

  /// No description provided for @createAppointment.
  ///
  /// In en, this message translates to:
  /// **'Create appointment'**
  String get createAppointment;

  /// No description provided for @editAppointment.
  ///
  /// In en, this message translates to:
  /// **'Edit appointment'**
  String get editAppointment;

  /// No description provided for @appointmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointment title'**
  String get appointmentTitle;

  /// No description provided for @appointmentType.
  ///
  /// In en, this message translates to:
  /// **'Appointment type'**
  String get appointmentType;

  /// No description provided for @consultation.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get consultation;

  /// No description provided for @treatment.
  ///
  /// In en, this message translates to:
  /// **'Treatment'**
  String get treatment;

  /// No description provided for @followUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get followUp;

  /// No description provided for @emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergency;

  /// No description provided for @hygiene.
  ///
  /// In en, this message translates to:
  /// **'Hygiene'**
  String get hygiene;

  /// No description provided for @patientUuid.
  ///
  /// In en, this message translates to:
  /// **'Patient UUID'**
  String get patientUuid;

  /// No description provided for @patientName.
  ///
  /// In en, this message translates to:
  /// **'Patient name'**
  String get patientName;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get endTime;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @repeatRule.
  ///
  /// In en, this message translates to:
  /// **'Repeat rule'**
  String get repeatRule;

  /// No description provided for @internalNotes.
  ///
  /// In en, this message translates to:
  /// **'Internal notes'**
  String get internalNotes;

  /// No description provided for @emergencyAppointment.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyAppointment;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @confirmAppointment.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAppointment;

  /// No description provided for @cancelAppointment.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment'**
  String get cancelAppointment;

  /// No description provided for @cancelAppointmentMessage.
  ///
  /// In en, this message translates to:
  /// **'This appointment will be marked as cancelled.'**
  String get cancelAppointmentMessage;

  /// No description provided for @deleteAppointmentMessage.
  ///
  /// In en, this message translates to:
  /// **'This appointment will be archived and removed from active calendar views. Its history remains available for audit.'**
  String get deleteAppointmentMessage;

  /// No description provided for @appointmentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Appointment cancelled'**
  String get appointmentCancelled;

  /// No description provided for @appointmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Appointment archived'**
  String get appointmentDeleted;

  /// No description provided for @appointmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Appointment saved'**
  String get appointmentSaved;

  /// No description provided for @reschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get reschedule;

  /// No description provided for @rescheduleAppointment.
  ///
  /// In en, this message translates to:
  /// **'Reschedule appointment'**
  String get rescheduleAppointment;

  /// No description provided for @appointmentRescheduled.
  ///
  /// In en, this message translates to:
  /// **'Appointment rescheduled'**
  String get appointmentRescheduled;

  /// No description provided for @conflictDetected.
  ///
  /// In en, this message translates to:
  /// **'Conflict detected'**
  String get conflictDetected;

  /// No description provided for @conflictDetectedMessage.
  ///
  /// In en, this message translates to:
  /// **'This slot overlaps another booking for the same doctor or chair. Continue and let the server validate it?'**
  String get conflictDetectedMessage;

  /// No description provided for @endAfterStartMessage.
  ///
  /// In en, this message translates to:
  /// **'The end time must be after the start time.'**
  String get endAfterStartMessage;

  /// No description provided for @whatsappShortcut.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsappShortcut;

  /// No description provided for @whatsappShortcutMessage.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp reminder shortcuts will connect to notifications in the later module.'**
  String get whatsappShortcutMessage;

  /// No description provided for @createVisit.
  ///
  /// In en, this message translates to:
  /// **'Create visit'**
  String get createVisit;

  /// No description provided for @editVisit.
  ///
  /// In en, this message translates to:
  /// **'Edit visit'**
  String get editVisit;

  /// No description provided for @visitDetails.
  ///
  /// In en, this message translates to:
  /// **'Visit details'**
  String get visitDetails;

  /// No description provided for @visitDate.
  ///
  /// In en, this message translates to:
  /// **'Visit date'**
  String get visitDate;

  /// No description provided for @appointmentUuid.
  ///
  /// In en, this message translates to:
  /// **'Appointment UUID'**
  String get appointmentUuid;

  /// No description provided for @chiefComplaint.
  ///
  /// In en, this message translates to:
  /// **'Chief complaint'**
  String get chiefComplaint;

  /// No description provided for @diagnosis.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get diagnosis;

  /// No description provided for @treatmentDone.
  ///
  /// In en, this message translates to:
  /// **'Treatment done'**
  String get treatmentDone;

  /// No description provided for @clinicalNotes.
  ///
  /// In en, this message translates to:
  /// **'Clinical notes'**
  String get clinicalNotes;

  /// No description provided for @nextVisitRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Next appointment notes'**
  String get nextVisitRecommendation;

  /// No description provided for @nextVisitDate.
  ///
  /// In en, this message translates to:
  /// **'Suggested next appointment date'**
  String get nextVisitDate;

  /// No description provided for @nextVisitRecommendationPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Choose a date, or write a short follow-up recommendation.'**
  String get nextVisitRecommendationPlaceholder;

  /// No description provided for @teethInvolved.
  ///
  /// In en, this message translates to:
  /// **'Teeth involved'**
  String get teethInvolved;

  /// No description provided for @surfacesInvolved.
  ///
  /// In en, this message translates to:
  /// **'Surfaces involved'**
  String get surfacesInvolved;

  /// No description provided for @surfaceCount.
  ///
  /// In en, this message translates to:
  /// **'Surface count'**
  String get surfaceCount;

  /// No description provided for @materialType.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get materialType;

  /// No description provided for @treatmentCode.
  ///
  /// In en, this message translates to:
  /// **'Treatment service'**
  String get treatmentCode;

  /// No description provided for @conditionBefore.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis before treatment'**
  String get conditionBefore;

  /// No description provided for @conditionAfter.
  ///
  /// In en, this message translates to:
  /// **'Result after treatment'**
  String get conditionAfter;

  /// No description provided for @conditionBeforeHelp.
  ///
  /// In en, this message translates to:
  /// **'Select diagnosis before treatment'**
  String get conditionBeforeHelp;

  /// No description provided for @conditionAfterHelp.
  ///
  /// In en, this message translates to:
  /// **'Select result after treatment'**
  String get conditionAfterHelp;

  /// No description provided for @clinicalVisitInvoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Clinical visit'**
  String get clinicalVisitInvoiceDescription;

  /// No description provided for @toothTreatmentInvoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Tooth treatment'**
  String get toothTreatmentInvoiceDescription;

  /// No description provided for @selectTeeth.
  ///
  /// In en, this message translates to:
  /// **'Select teeth'**
  String get selectTeeth;

  /// No description provided for @noTeethSelected.
  ///
  /// In en, this message translates to:
  /// **'No teeth selected.'**
  String get noTeethSelected;

  /// No description provided for @completeVisit.
  ///
  /// In en, this message translates to:
  /// **'Complete visit'**
  String get completeVisit;

  /// No description provided for @startVisit.
  ///
  /// In en, this message translates to:
  /// **'Start visit'**
  String get startVisit;

  /// No description provided for @visitSaved.
  ///
  /// In en, this message translates to:
  /// **'Visit saved'**
  String get visitSaved;

  /// No description provided for @visitCompleted.
  ///
  /// In en, this message translates to:
  /// **'Visit completed'**
  String get visitCompleted;

  /// No description provided for @visitDeleted.
  ///
  /// In en, this message translates to:
  /// **'Visit deleted'**
  String get visitDeleted;

  /// No description provided for @deleteVisitMessage.
  ///
  /// In en, this message translates to:
  /// **'This visit will be removed from the clinical record.'**
  String get deleteVisitMessage;

  /// No description provided for @noVisitsTitle.
  ///
  /// In en, this message translates to:
  /// **'No visits'**
  String get noVisitsTitle;

  /// No description provided for @noVisitsMessage.
  ///
  /// In en, this message translates to:
  /// **'Clinical reviews will appear here after a visit is created.'**
  String get noVisitsMessage;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @syncStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get syncStatus;

  /// No description provided for @clinicalTimeline.
  ///
  /// In en, this message translates to:
  /// **'Clinical timeline'**
  String get clinicalTimeline;

  /// No description provided for @addPrescription.
  ///
  /// In en, this message translates to:
  /// **'Add prescription'**
  String get addPrescription;

  /// No description provided for @addInvoiceItem.
  ///
  /// In en, this message translates to:
  /// **'Add invoice item'**
  String get addInvoiceItem;

  /// No description provided for @invoiceItems.
  ///
  /// In en, this message translates to:
  /// **'Invoice items'**
  String get invoiceItems;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @createInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create invoice'**
  String get createInvoice;

  /// No description provided for @editInvoice.
  ///
  /// In en, this message translates to:
  /// **'Edit invoice'**
  String get editInvoice;

  /// No description provided for @invoiceDetails.
  ///
  /// In en, this message translates to:
  /// **'Invoice details'**
  String get invoiceDetails;

  /// No description provided for @invoiceAttachments.
  ///
  /// In en, this message translates to:
  /// **'Invoice attachments'**
  String get invoiceAttachments;

  /// No description provided for @attachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachments;

  /// No description provided for @addAttachments.
  ///
  /// In en, this message translates to:
  /// **'Add attachments'**
  String get addAttachments;

  /// No description provided for @attachmentsUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Some attachments were not uploaded'**
  String get attachmentsUploadFailed;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get invoiceNumber;

  /// No description provided for @invoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Invoice date'**
  String get invoiceDate;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @discountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get discountType;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @priceOverrideReason.
  ///
  /// In en, this message translates to:
  /// **'Price override reason'**
  String get priceOverrideReason;

  /// No description provided for @service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get service;

  /// No description provided for @percentageDiscountCannotExceed100.
  ///
  /// In en, this message translates to:
  /// **'Percentage discount cannot be greater than 100%.'**
  String get percentageDiscountCannotExceed100;

  /// No description provided for @invoiceDiscountCannotExceedSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Invoice discount cannot be greater than the subtotal.'**
  String get invoiceDiscountCannotExceedSubtotal;

  /// No description provided for @lineDiscountCannotExceedSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Line discount cannot be greater than the line subtotal.'**
  String get lineDiscountCannotExceedSubtotal;

  /// No description provided for @discountExceedsLineSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Discount exceeds line subtotal.'**
  String get discountExceedsLineSubtotal;

  /// No description provided for @paymentCannotExceedInvoiceRemaining.
  ///
  /// In en, this message translates to:
  /// **'Payment cannot be greater than the invoice remaining amount.'**
  String get paymentCannotExceedInvoiceRemaining;

  /// No description provided for @tax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get tax;

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid amount'**
  String get paidAmount;

  /// No description provided for @remaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remaining;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @partiallyPaid.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get partiallyPaid;

  /// No description provided for @refunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get refunded;

  /// No description provided for @receivePayment.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get receivePayment;

  /// No description provided for @paymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get paymentReceived;

  /// No description provided for @refundPayment.
  ///
  /// In en, this message translates to:
  /// **'Refund payment'**
  String get refundPayment;

  /// No description provided for @refundPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'This will create a reversing payment, update the linked invoice balance, and move money out of the original cashbox or bank account.'**
  String get refundPaymentMessage;

  /// No description provided for @paymentRefunded.
  ///
  /// In en, this message translates to:
  /// **'Payment refunded'**
  String get paymentRefunded;

  /// No description provided for @paymentDate.
  ///
  /// In en, this message translates to:
  /// **'Payment date'**
  String get paymentDate;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get paymentMethod;

  /// No description provided for @referenceNumber.
  ///
  /// In en, this message translates to:
  /// **'Reference number'**
  String get referenceNumber;

  /// No description provided for @cashboxUuid.
  ///
  /// In en, this message translates to:
  /// **'Cashbox UUID'**
  String get cashboxUuid;

  /// No description provided for @bankAccountUuid.
  ///
  /// In en, this message translates to:
  /// **'Bank account UUID'**
  String get bankAccountUuid;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @unitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get unitPrice;

  /// No description provided for @fixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get fixed;

  /// No description provided for @percentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get percentage;

  /// No description provided for @invoiceSaved.
  ///
  /// In en, this message translates to:
  /// **'Invoice saved'**
  String get invoiceSaved;

  /// No description provided for @invoiceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Invoice cancelled'**
  String get invoiceDeleted;

  /// No description provided for @cancelInvoice.
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice'**
  String get cancelInvoice;

  /// No description provided for @deleteInvoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'This will cancel the invoice, keep the financial history, and reverse open accounting effects where allowed.'**
  String get deleteInvoiceMessage;

  /// No description provided for @noInvoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'No invoices'**
  String get noInvoicesTitle;

  /// No description provided for @noInvoicesMessage.
  ///
  /// In en, this message translates to:
  /// **'Create an invoice to start tracking patient debt and payments.'**
  String get noInvoicesMessage;

  /// No description provided for @noPaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No payments'**
  String get noPaymentsTitle;

  /// No description provided for @noPaymentsMessage.
  ///
  /// In en, this message translates to:
  /// **'Received payments and receipts will appear here.'**
  String get noPaymentsMessage;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @expenseCategory.
  ///
  /// In en, this message translates to:
  /// **'Expense category'**
  String get expenseCategory;

  /// No description provided for @expenseDate.
  ///
  /// In en, this message translates to:
  /// **'Expense date'**
  String get expenseDate;

  /// No description provided for @expenseSaved.
  ///
  /// In en, this message translates to:
  /// **'Expense saved'**
  String get expenseSaved;

  /// No description provided for @noExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'No expenses'**
  String get noExpensesTitle;

  /// No description provided for @noExpensesMessage.
  ///
  /// In en, this message translates to:
  /// **'Clinic expenses will appear here.'**
  String get noExpensesMessage;

  /// No description provided for @cashboxes.
  ///
  /// In en, this message translates to:
  /// **'Cashboxes'**
  String get cashboxes;

  /// No description provided for @cashboxBalance.
  ///
  /// In en, this message translates to:
  /// **'Cashbox balance'**
  String get cashboxBalance;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @bankAccounts.
  ///
  /// In en, this message translates to:
  /// **'Bank accounts'**
  String get bankAccounts;

  /// No description provided for @bankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name'**
  String get bankName;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountName;

  /// No description provided for @accountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumber;

  /// No description provided for @bankBalance.
  ///
  /// In en, this message translates to:
  /// **'Bank balance'**
  String get bankBalance;

  /// No description provided for @todayIncome.
  ///
  /// In en, this message translates to:
  /// **'Today income'**
  String get todayIncome;

  /// No description provided for @todayExpenses.
  ///
  /// In en, this message translates to:
  /// **'Today expenses'**
  String get todayExpenses;

  /// No description provided for @netProfit.
  ///
  /// In en, this message translates to:
  /// **'Net profit'**
  String get netProfit;

  /// No description provided for @pendingDebts.
  ///
  /// In en, this message translates to:
  /// **'Pending debts'**
  String get pendingDebts;

  /// No description provided for @monthlyRevenue.
  ///
  /// In en, this message translates to:
  /// **'Monthly revenue'**
  String get monthlyRevenue;

  /// No description provided for @doctorCommissionsDue.
  ///
  /// In en, this message translates to:
  /// **'Doctor commissions due'**
  String get doctorCommissionsDue;

  /// No description provided for @financialCharts.
  ///
  /// In en, this message translates to:
  /// **'Financial charts'**
  String get financialCharts;

  /// No description provided for @revenueVsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Revenue vs expenses'**
  String get revenueVsExpenses;

  /// No description provided for @paymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get paymentMethods;

  /// No description provided for @topServices.
  ///
  /// In en, this message translates to:
  /// **'Top services'**
  String get topServices;

  /// No description provided for @serviceCatalog.
  ///
  /// In en, this message translates to:
  /// **'Service catalog'**
  String get serviceCatalog;

  /// No description provided for @doctorRevenue.
  ///
  /// In en, this message translates to:
  /// **'Doctor revenue'**
  String get doctorRevenue;

  /// No description provided for @financialReports.
  ///
  /// In en, this message translates to:
  /// **'Financial reports'**
  String get financialReports;

  /// No description provided for @profitLoss.
  ///
  /// In en, this message translates to:
  /// **'Profit & loss'**
  String get profitLoss;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @patientBalances.
  ///
  /// In en, this message translates to:
  /// **'Patient balances'**
  String get patientBalances;

  /// No description provided for @invoiceCount.
  ///
  /// In en, this message translates to:
  /// **'Invoice count'**
  String get invoiceCount;

  /// No description provided for @doctorCommissions.
  ///
  /// In en, this message translates to:
  /// **'Doctor commissions'**
  String get doctorCommissions;

  /// No description provided for @commissionRate.
  ///
  /// In en, this message translates to:
  /// **'Commission rate'**
  String get commissionRate;

  /// No description provided for @commissionDue.
  ///
  /// In en, this message translates to:
  /// **'Commission due'**
  String get commissionDue;

  /// No description provided for @printInvoicePdf.
  ///
  /// In en, this message translates to:
  /// **'Print invoice PDF'**
  String get printInvoicePdf;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @exportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get exportExcel;

  /// No description provided for @exportQueuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Export generation is queued for the reporting service.'**
  String get exportQueuedMessage;

  /// No description provided for @inventoryDashboard.
  ///
  /// In en, this message translates to:
  /// **'Inventory dashboard'**
  String get inventoryDashboard;

  /// No description provided for @totalItems.
  ///
  /// In en, this message translates to:
  /// **'Total items'**
  String get totalItems;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// No description provided for @expiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get expiringSoon;

  /// No description provided for @stockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get stockValue;

  /// No description provided for @activeItems.
  ///
  /// In en, this message translates to:
  /// **'Active items'**
  String get activeItems;

  /// No description provided for @addInventoryItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addInventoryItem;

  /// No description provided for @editInventoryItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editInventoryItem;

  /// No description provided for @inventoryDetails.
  ///
  /// In en, this message translates to:
  /// **'Inventory item'**
  String get inventoryDetails;

  /// No description provided for @itemSaved.
  ///
  /// In en, this message translates to:
  /// **'Item saved'**
  String get itemSaved;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Item archived'**
  String get itemDeleted;

  /// No description provided for @deleteInventoryItemMessage.
  ///
  /// In en, this message translates to:
  /// **'This inventory item will be archived and removed from active stock lists. Existing stock movement history remains available.'**
  String get deleteInventoryItemMessage;

  /// No description provided for @noInventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No inventory items'**
  String get noInventoryTitle;

  /// No description provided for @noInventoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Add materials to start tracking stock, expiry dates, and valuation.'**
  String get noInventoryMessage;

  /// No description provided for @sku.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get sku;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @quantityOnHand.
  ///
  /// In en, this message translates to:
  /// **'Quantity on hand'**
  String get quantityOnHand;

  /// No description provided for @minimumQuantity.
  ///
  /// In en, this message translates to:
  /// **'Minimum quantity'**
  String get minimumQuantity;

  /// No description provided for @expiryDate.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get expiryDate;

  /// No description provided for @purchasePrice.
  ///
  /// In en, this message translates to:
  /// **'Purchase price'**
  String get purchasePrice;

  /// No description provided for @sellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price'**
  String get sellingPrice;

  /// No description provided for @storageLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get storageLocation;

  /// No description provided for @stockMovements.
  ///
  /// In en, this message translates to:
  /// **'Stock movements'**
  String get stockMovements;

  /// No description provided for @adjustStock.
  ///
  /// In en, this message translates to:
  /// **'Adjust stock'**
  String get adjustStock;

  /// No description provided for @transferStock.
  ///
  /// In en, this message translates to:
  /// **'Transfer stock'**
  String get transferStock;

  /// No description provided for @quantityChange.
  ///
  /// In en, this message translates to:
  /// **'Quantity change'**
  String get quantityChange;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @fromBranch.
  ///
  /// In en, this message translates to:
  /// **'From branch'**
  String get fromBranch;

  /// No description provided for @toBranch.
  ///
  /// In en, this message translates to:
  /// **'To branch'**
  String get toBranch;

  /// No description provided for @movementType.
  ///
  /// In en, this message translates to:
  /// **'Movement type'**
  String get movementType;

  /// No description provided for @balanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance after'**
  String get balanceAfter;

  /// No description provided for @opening.
  ///
  /// In en, this message translates to:
  /// **'Opening'**
  String get opening;

  /// No description provided for @purchaseMovement.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchaseMovement;

  /// No description provided for @adjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get adjustment;

  /// No description provided for @transferOut.
  ///
  /// In en, this message translates to:
  /// **'Transfer out'**
  String get transferOut;

  /// No description provided for @transferIn.
  ///
  /// In en, this message translates to:
  /// **'Transfer in'**
  String get transferIn;

  /// No description provided for @usage.
  ///
  /// In en, this message translates to:
  /// **'Usage'**
  String get usage;

  /// No description provided for @addSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get addSupplier;

  /// No description provided for @editSupplier.
  ///
  /// In en, this message translates to:
  /// **'Edit supplier'**
  String get editSupplier;

  /// No description provided for @supplierDetails.
  ///
  /// In en, this message translates to:
  /// **'Supplier details'**
  String get supplierDetails;

  /// No description provided for @supplierSaved.
  ///
  /// In en, this message translates to:
  /// **'Supplier saved'**
  String get supplierSaved;

  /// No description provided for @noSuppliersTitle.
  ///
  /// In en, this message translates to:
  /// **'No suppliers'**
  String get noSuppliersTitle;

  /// No description provided for @noSuppliersMessage.
  ///
  /// In en, this message translates to:
  /// **'Supplier balances and purchase history will appear here.'**
  String get noSuppliersMessage;

  /// No description provided for @contactName.
  ///
  /// In en, this message translates to:
  /// **'Contact name'**
  String get contactName;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @taxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax number'**
  String get taxNumber;

  /// No description provided for @debit.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debit;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @balanceEffect.
  ///
  /// In en, this message translates to:
  /// **'Balance effect'**
  String get balanceEffect;

  /// No description provided for @createPurchase.
  ///
  /// In en, this message translates to:
  /// **'Create purchase'**
  String get createPurchase;

  /// No description provided for @purchaseSaved.
  ///
  /// In en, this message translates to:
  /// **'Purchase saved'**
  String get purchaseSaved;

  /// No description provided for @purchaseDetails.
  ///
  /// In en, this message translates to:
  /// **'Purchase details'**
  String get purchaseDetails;

  /// No description provided for @purchaseNumber.
  ///
  /// In en, this message translates to:
  /// **'Purchase number'**
  String get purchaseNumber;

  /// No description provided for @supplierInvoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Supplier invoice number'**
  String get supplierInvoiceNumber;

  /// No description provided for @purchaseDate.
  ///
  /// In en, this message translates to:
  /// **'Purchase date'**
  String get purchaseDate;

  /// No description provided for @purchaseItems.
  ///
  /// In en, this message translates to:
  /// **'Purchase items'**
  String get purchaseItems;

  /// No description provided for @supplierPayments.
  ///
  /// In en, this message translates to:
  /// **'Supplier payments'**
  String get supplierPayments;

  /// No description provided for @purchaseLocked.
  ///
  /// In en, this message translates to:
  /// **'Purchase is locked'**
  String get purchaseLocked;

  /// No description provided for @purchaseAlreadyCancelled.
  ///
  /// In en, this message translates to:
  /// **'This purchase is already cancelled.'**
  String get purchaseAlreadyCancelled;

  /// No description provided for @purchaseHasSupplierPaymentsLock.
  ///
  /// In en, this message translates to:
  /// **'This purchase has supplier payments; edit or void payments before changing the purchase.'**
  String get purchaseHasSupplierPaymentsLock;

  /// No description provided for @cancelPurchase.
  ///
  /// In en, this message translates to:
  /// **'Cancel purchase'**
  String get cancelPurchase;

  /// No description provided for @cancelPurchaseMessage.
  ///
  /// In en, this message translates to:
  /// **'This will reverse the purchase inventory and supplier balance. This action is only allowed before supplier payments exist.'**
  String get cancelPurchaseMessage;

  /// No description provided for @purchaseCancelled.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled'**
  String get purchaseCancelled;

  /// No description provided for @cancelledFromPurchaseDetails.
  ///
  /// In en, this message translates to:
  /// **'Cancelled from purchase details'**
  String get cancelledFromPurchaseDetails;

  /// No description provided for @purchaseInvoice.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice'**
  String get purchaseInvoice;

  /// No description provided for @generalSupplierAccount.
  ///
  /// In en, this message translates to:
  /// **'General supplier account'**
  String get generalSupplierAccount;

  /// No description provided for @noSupplierPaymentsRecorded.
  ///
  /// In en, this message translates to:
  /// **'No supplier payments recorded.'**
  String get noSupplierPaymentsRecorded;

  /// No description provided for @voidSupplierPayment.
  ///
  /// In en, this message translates to:
  /// **'Void supplier payment'**
  String get voidSupplierPayment;

  /// No description provided for @voidSupplierPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'This will reverse the supplier balance, cash or bank movement, and linked purchase payment status.'**
  String get voidSupplierPaymentMessage;

  /// No description provided for @voidedFromSupplierDetails.
  ///
  /// In en, this message translates to:
  /// **'Voided from supplier details'**
  String get voidedFromSupplierDetails;

  /// No description provided for @supplierPaymentVoided.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment voided'**
  String get supplierPaymentVoided;

  /// No description provided for @editSupplierPayment.
  ///
  /// In en, this message translates to:
  /// **'Edit supplier payment'**
  String get editSupplierPayment;

  /// No description provided for @supplierPayment.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment'**
  String get supplierPayment;

  /// No description provided for @supplierPaymentUpdated.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment updated'**
  String get supplierPaymentUpdated;

  /// No description provided for @supplierPaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment recorded'**
  String get supplierPaymentRecorded;

  /// No description provided for @negativeAmountsNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Negative amounts are not allowed.'**
  String get negativeAmountsNotAllowed;

  /// No description provided for @paidAmountCannotExceedPurchaseTotal.
  ///
  /// In en, this message translates to:
  /// **'Paid amount cannot exceed purchase total.'**
  String get paidAmountCannotExceedPurchaseTotal;

  /// No description provided for @selectCashboxOrBankAccount.
  ///
  /// In en, this message translates to:
  /// **'Select either cashbox or bank account, not both.'**
  String get selectCashboxOrBankAccount;

  /// No description provided for @amountGreaterThanZeroRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get amountGreaterThanZeroRequired;

  /// No description provided for @invoiceServiceMissingPrice.
  ///
  /// In en, this message translates to:
  /// **'The selected service has no price. Set a service price before saving the invoice.'**
  String get invoiceServiceMissingPrice;

  /// No description provided for @supplierPaymentCannotExceedPurchaseRemaining.
  ///
  /// In en, this message translates to:
  /// **'Payment cannot exceed purchase remaining amount.'**
  String get supplierPaymentCannotExceedPurchaseRemaining;

  /// No description provided for @noPurchasesTitle.
  ///
  /// In en, this message translates to:
  /// **'No purchases'**
  String get noPurchasesTitle;

  /// No description provided for @noPurchasesMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoices will appear here after materials are received.'**
  String get noPurchasesMessage;

  /// No description provided for @addPurchaseItem.
  ///
  /// In en, this message translates to:
  /// **'Add purchase item'**
  String get addPurchaseItem;

  /// No description provided for @assetsDashboard.
  ///
  /// In en, this message translates to:
  /// **'Assets dashboard'**
  String get assetsDashboard;

  /// No description provided for @totalAssets.
  ///
  /// In en, this message translates to:
  /// **'Total assets'**
  String get totalAssets;

  /// No description provided for @activeAssets.
  ///
  /// In en, this message translates to:
  /// **'Active assets'**
  String get activeAssets;

  /// No description provided for @maintenanceAssets.
  ///
  /// In en, this message translates to:
  /// **'In maintenance'**
  String get maintenanceAssets;

  /// No description provided for @brokenAssets.
  ///
  /// In en, this message translates to:
  /// **'Broken assets'**
  String get brokenAssets;

  /// No description provided for @totalValue.
  ///
  /// In en, this message translates to:
  /// **'Total value'**
  String get totalValue;

  /// No description provided for @maintenanceDue.
  ///
  /// In en, this message translates to:
  /// **'Maintenance due'**
  String get maintenanceDue;

  /// No description provided for @addAsset.
  ///
  /// In en, this message translates to:
  /// **'Add asset'**
  String get addAsset;

  /// No description provided for @editAsset.
  ///
  /// In en, this message translates to:
  /// **'Edit asset'**
  String get editAsset;

  /// No description provided for @assetDetails.
  ///
  /// In en, this message translates to:
  /// **'Asset details'**
  String get assetDetails;

  /// No description provided for @assetSaved.
  ///
  /// In en, this message translates to:
  /// **'Asset saved'**
  String get assetSaved;

  /// No description provided for @assetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Asset archived'**
  String get assetDeleted;

  /// No description provided for @deleteAssetMessage.
  ///
  /// In en, this message translates to:
  /// **'This asset will be archived and removed from the active asset register. Maintenance and depreciation history remains available.'**
  String get deleteAssetMessage;

  /// No description provided for @serialNumber.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get serialNumber;

  /// No description provided for @purchaseDateAsset.
  ///
  /// In en, this message translates to:
  /// **'Purchase date'**
  String get purchaseDateAsset;

  /// No description provided for @warrantyUntil.
  ///
  /// In en, this message translates to:
  /// **'Warranty until'**
  String get warrantyUntil;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @annualDepreciation.
  ///
  /// In en, this message translates to:
  /// **'Annual depreciation'**
  String get annualDepreciation;

  /// No description provided for @bookValue.
  ///
  /// In en, this message translates to:
  /// **'Book value'**
  String get bookValue;

  /// No description provided for @maintenanceCalendar.
  ///
  /// In en, this message translates to:
  /// **'Maintenance calendar'**
  String get maintenanceCalendar;

  /// No description provided for @scheduleMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Schedule maintenance'**
  String get scheduleMaintenance;

  /// No description provided for @scheduledDate.
  ///
  /// In en, this message translates to:
  /// **'Scheduled date'**
  String get scheduledDate;

  /// No description provided for @completedDate.
  ///
  /// In en, this message translates to:
  /// **'Completed date'**
  String get completedDate;

  /// No description provided for @maintenanceCost.
  ///
  /// In en, this message translates to:
  /// **'Maintenance cost'**
  String get maintenanceCost;

  /// No description provided for @maintenanceReports.
  ///
  /// In en, this message translates to:
  /// **'Maintenance reports'**
  String get maintenanceReports;

  /// No description provided for @noAssetsTitle.
  ///
  /// In en, this message translates to:
  /// **'No assets'**
  String get noAssetsTitle;

  /// No description provided for @noAssetsMessage.
  ///
  /// In en, this message translates to:
  /// **'Clinic equipment, warranties, maintenance, and depreciation will appear here.'**
  String get noAssetsMessage;

  /// No description provided for @addDoctor.
  ///
  /// In en, this message translates to:
  /// **'Add doctor'**
  String get addDoctor;

  /// No description provided for @doctorProfile.
  ///
  /// In en, this message translates to:
  /// **'Doctor profile'**
  String get doctorProfile;

  /// No description provided for @doctorSaved.
  ///
  /// In en, this message translates to:
  /// **'Doctor saved'**
  String get doctorSaved;

  /// No description provided for @specialty.
  ///
  /// In en, this message translates to:
  /// **'Specialty'**
  String get specialty;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @commissionType.
  ///
  /// In en, this message translates to:
  /// **'Commission type'**
  String get commissionType;

  /// No description provided for @commissionValue.
  ///
  /// In en, this message translates to:
  /// **'Commission value'**
  String get commissionValue;

  /// No description provided for @doctorSchedule.
  ///
  /// In en, this message translates to:
  /// **'Doctor schedule'**
  String get doctorSchedule;

  /// No description provided for @noDoctorsTitle.
  ///
  /// In en, this message translates to:
  /// **'No doctors'**
  String get noDoctorsTitle;

  /// No description provided for @noDoctorsMessage.
  ///
  /// In en, this message translates to:
  /// **'Doctor profiles, schedules, and commission settings will appear here.'**
  String get noDoctorsMessage;

  /// No description provided for @addEmployee.
  ///
  /// In en, this message translates to:
  /// **'Add employee'**
  String get addEmployee;

  /// No description provided for @employeeProfile.
  ///
  /// In en, this message translates to:
  /// **'Employee profile'**
  String get employeeProfile;

  /// No description provided for @employeeSaved.
  ///
  /// In en, this message translates to:
  /// **'Employee saved'**
  String get employeeSaved;

  /// No description provided for @jobTitle.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get jobTitle;

  /// No description provided for @salary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get salary;

  /// No description provided for @hireDate.
  ///
  /// In en, this message translates to:
  /// **'Hire date'**
  String get hireDate;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @recordAttendance.
  ///
  /// In en, this message translates to:
  /// **'Record attendance'**
  String get recordAttendance;

  /// No description provided for @attendanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Attendance saved'**
  String get attendanceSaved;

  /// No description provided for @attendanceDate.
  ///
  /// In en, this message translates to:
  /// **'Attendance date'**
  String get attendanceDate;

  /// No description provided for @checkIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkIn;

  /// No description provided for @checkOut.
  ///
  /// In en, this message translates to:
  /// **'Check out'**
  String get checkOut;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @employee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get employee;

  /// No description provided for @leaveRequests.
  ///
  /// In en, this message translates to:
  /// **'Leave requests'**
  String get leaveRequests;

  /// No description provided for @requestLeave.
  ///
  /// In en, this message translates to:
  /// **'Request leave'**
  String get requestLeave;

  /// No description provided for @leaveRequestSaved.
  ///
  /// In en, this message translates to:
  /// **'Leave request saved'**
  String get leaveRequestSaved;

  /// No description provided for @leaveType.
  ///
  /// In en, this message translates to:
  /// **'Leave type'**
  String get leaveType;

  /// No description provided for @selectEmployee.
  ///
  /// In en, this message translates to:
  /// **'Select employee'**
  String get selectEmployee;

  /// No description provided for @annualLeave.
  ///
  /// In en, this message translates to:
  /// **'Annual'**
  String get annualLeave;

  /// No description provided for @sickLeave.
  ///
  /// In en, this message translates to:
  /// **'Sick'**
  String get sickLeave;

  /// No description provided for @unpaidLeave.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaidLeave;

  /// No description provided for @emergencyLeave.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyLeave;

  /// No description provided for @otherLeave.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherLeave;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Validation error'**
  String get validationError;

  /// No description provided for @leaveValidationMessage.
  ///
  /// In en, this message translates to:
  /// **'Select an employee and enter a valid leave date range.'**
  String get leaveValidationMessage;

  /// No description provided for @noLeaveRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'No leave requests'**
  String get noLeaveRequestsTitle;

  /// No description provided for @noLeaveRequestsMessage.
  ///
  /// In en, this message translates to:
  /// **'Employee leave requests and approval status will appear here.'**
  String get noLeaveRequestsMessage;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get late;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @present.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get present;

  /// No description provided for @payroll.
  ///
  /// In en, this message translates to:
  /// **'Payroll'**
  String get payroll;

  /// No description provided for @createPayroll.
  ///
  /// In en, this message translates to:
  /// **'Create payroll'**
  String get createPayroll;

  /// No description provided for @payrollSaved.
  ///
  /// In en, this message translates to:
  /// **'Payroll saved'**
  String get payrollSaved;

  /// No description provided for @grossTotal.
  ///
  /// In en, this message translates to:
  /// **'Gross total'**
  String get grossTotal;

  /// No description provided for @deductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get deductions;

  /// No description provided for @advances.
  ///
  /// In en, this message translates to:
  /// **'Advances'**
  String get advances;

  /// No description provided for @netTotal.
  ///
  /// In en, this message translates to:
  /// **'Net total'**
  String get netTotal;

  /// No description provided for @commissions.
  ///
  /// In en, this message translates to:
  /// **'Commissions'**
  String get commissions;

  /// No description provided for @doctorPerformance.
  ///
  /// In en, this message translates to:
  /// **'Doctor performance'**
  String get doctorPerformance;

  /// No description provided for @noEmployeesTitle.
  ///
  /// In en, this message translates to:
  /// **'No employees'**
  String get noEmployeesTitle;

  /// No description provided for @noEmployeesMessage.
  ///
  /// In en, this message translates to:
  /// **'Employee profiles, attendance, and payroll records will appear here.'**
  String get noEmployeesMessage;

  /// No description provided for @noAttendanceTitle.
  ///
  /// In en, this message translates to:
  /// **'No attendance records'**
  String get noAttendanceTitle;

  /// No description provided for @noPayrollTitle.
  ///
  /// In en, this message translates to:
  /// **'No payroll runs'**
  String get noPayrollTitle;

  /// No description provided for @reportsOverview.
  ///
  /// In en, this message translates to:
  /// **'Reports overview'**
  String get reportsOverview;

  /// No description provided for @medicalReports.
  ///
  /// In en, this message translates to:
  /// **'Medical reports'**
  String get medicalReports;

  /// No description provided for @appointmentReports.
  ///
  /// In en, this message translates to:
  /// **'Appointment reports'**
  String get appointmentReports;

  /// No description provided for @inventoryReports.
  ///
  /// In en, this message translates to:
  /// **'Inventory reports'**
  String get inventoryReports;

  /// No description provided for @hrReports.
  ///
  /// In en, this message translates to:
  /// **'HR reports'**
  String get hrReports;

  /// No description provided for @assetsReports.
  ///
  /// In en, this message translates to:
  /// **'Assets reports'**
  String get assetsReports;

  /// No description provided for @printReport.
  ///
  /// In en, this message translates to:
  /// **'Print report'**
  String get printReport;

  /// No description provided for @reportExportQueued.
  ///
  /// In en, this message translates to:
  /// **'Report export queued'**
  String get reportExportQueued;

  /// No description provided for @newPatients.
  ///
  /// In en, this message translates to:
  /// **'New patients'**
  String get newPatients;

  /// No description provided for @completedVisits.
  ///
  /// In en, this message translates to:
  /// **'Completed visits'**
  String get completedVisits;

  /// No description provided for @visitsByStatus.
  ///
  /// In en, this message translates to:
  /// **'Visits by status'**
  String get visitsByStatus;

  /// No description provided for @dentalFindings.
  ///
  /// In en, this message translates to:
  /// **'Dental findings'**
  String get dentalFindings;

  /// No description provided for @emergencyCount.
  ///
  /// In en, this message translates to:
  /// **'Emergency count'**
  String get emergencyCount;

  /// No description provided for @waitingListCount.
  ///
  /// In en, this message translates to:
  /// **'Waiting list count'**
  String get waitingListCount;

  /// No description provided for @appointmentsByStatus.
  ///
  /// In en, this message translates to:
  /// **'Appointments by status'**
  String get appointmentsByStatus;

  /// No description provided for @confirmationsByStatus.
  ///
  /// In en, this message translates to:
  /// **'Confirmations by status'**
  String get confirmationsByStatus;

  /// No description provided for @lowStockItems.
  ///
  /// In en, this message translates to:
  /// **'Low stock items'**
  String get lowStockItems;

  /// No description provided for @purchaseTotal.
  ///
  /// In en, this message translates to:
  /// **'Purchase total'**
  String get purchaseTotal;

  /// No description provided for @attendanceByStatus.
  ///
  /// In en, this message translates to:
  /// **'Attendance by status'**
  String get attendanceByStatus;

  /// No description provided for @purchaseValue.
  ///
  /// In en, this message translates to:
  /// **'Purchase value'**
  String get purchaseValue;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @count.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get count;

  /// No description provided for @syncConflicts.
  ///
  /// In en, this message translates to:
  /// **'Sync conflicts'**
  String get syncConflicts;

  /// No description provided for @unableToLoadConflicts.
  ///
  /// In en, this message translates to:
  /// **'Unable to load conflicts'**
  String get unableToLoadConflicts;

  /// No description provided for @noSyncConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'No sync conflicts'**
  String get noSyncConflictsTitle;

  /// No description provided for @noSyncConflictsMessage.
  ///
  /// In en, this message translates to:
  /// **'All queued local changes are clear to sync.'**
  String get noSyncConflictsMessage;

  /// No description provided for @openConflicts.
  ///
  /// In en, this message translates to:
  /// **'Open conflicts'**
  String get openConflicts;

  /// No description provided for @resolutionNote.
  ///
  /// In en, this message translates to:
  /// **'Resolution note'**
  String get resolutionNote;

  /// No description provided for @noAuditEntries.
  ///
  /// In en, this message translates to:
  /// **'No audit entries'**
  String get noAuditEntries;

  /// No description provided for @customMergedValue.
  ///
  /// In en, this message translates to:
  /// **'Custom merged value'**
  String get customMergedValue;

  /// No description provided for @use.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get use;

  /// No description provided for @saveMergeAndRetry.
  ///
  /// In en, this message translates to:
  /// **'Save merge and retry'**
  String get saveMergeAndRetry;

  /// No description provided for @useLocal.
  ///
  /// In en, this message translates to:
  /// **'Use local'**
  String get useLocal;

  /// No description provided for @useServer.
  ///
  /// In en, this message translates to:
  /// **'Use server'**
  String get useServer;

  /// No description provided for @bothChanged.
  ///
  /// In en, this message translates to:
  /// **'Both changed'**
  String get bothChanged;

  /// No description provided for @local.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// No description provided for @server.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get server;

  /// No description provided for @fieldsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} fields'**
  String fieldsCount(Object count);

  /// No description provided for @notificationCenter.
  ///
  /// In en, this message translates to:
  /// **'Notification center'**
  String get notificationCenter;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @unableToLoadNotifications.
  ///
  /// In en, this message translates to:
  /// **'Unable to load notifications'**
  String get unableToLoadNotifications;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotifications;

  /// No description provided for @noNotificationsMessage.
  ///
  /// In en, this message translates to:
  /// **'Reminders, operational alerts, and scheduled messages appear here.'**
  String get noNotificationsMessage;

  /// No description provided for @newNotification.
  ///
  /// In en, this message translates to:
  /// **'New notification'**
  String get newNotification;

  /// No description provided for @unreadNotificationsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread notifications'**
  String unreadNotificationsCount(Object count);

  /// No description provided for @openCenter.
  ///
  /// In en, this message translates to:
  /// **'Open center'**
  String get openCenter;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @overviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewLabel;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get read;

  /// No description provided for @scheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduled;

  /// No description provided for @dismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get dismissed;

  /// No description provided for @pushReady.
  ///
  /// In en, this message translates to:
  /// **'Push-ready'**
  String get pushReady;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @lab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get lab;

  /// No description provided for @inApp.
  ///
  /// In en, this message translates to:
  /// **'In-app'**
  String get inApp;

  /// No description provided for @scheduleNotification.
  ///
  /// In en, this message translates to:
  /// **'Schedule notification'**
  String get scheduleNotification;

  /// No description provided for @notificationActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Notification action failed'**
  String get notificationActionFailed;

  /// No description provided for @unableToSavePreferences.
  ///
  /// In en, this message translates to:
  /// **'Unable to save preferences'**
  String get unableToSavePreferences;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @savePreferences.
  ///
  /// In en, this message translates to:
  /// **'Save preferences'**
  String get savePreferences;

  /// No description provided for @body.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get body;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get titleRequired;

  /// No description provided for @appointmentStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get appointmentStatusNew;

  /// No description provided for @appointmentStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get appointmentStatusConfirmed;

  /// No description provided for @appointmentStatusArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get appointmentStatusArrived;

  /// No description provided for @appointmentStatusNoShow.
  ///
  /// In en, this message translates to:
  /// **'No show'**
  String get appointmentStatusNoShow;

  /// No description provided for @appointmentStatusPostponed.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get appointmentStatusPostponed;

  /// No description provided for @appointmentStatusInTreatment.
  ///
  /// In en, this message translates to:
  /// **'In treatment'**
  String get appointmentStatusInTreatment;

  /// No description provided for @mixedDentition.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get mixedDentition;

  /// No description provided for @allSurfaces.
  ///
  /// In en, this message translates to:
  /// **'All surfaces'**
  String get allSurfaces;

  /// No description provided for @allConditions.
  ///
  /// In en, this message translates to:
  /// **'All diagnoses'**
  String get allConditions;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @labs.
  ///
  /// In en, this message translates to:
  /// **'Labs'**
  String get labs;

  /// No description provided for @rx.
  ///
  /// In en, this message translates to:
  /// **'Rx'**
  String get rx;

  /// No description provided for @labCases.
  ///
  /// In en, this message translates to:
  /// **'Lab cases'**
  String get labCases;

  /// No description provided for @selectPatientLabCases.
  ///
  /// In en, this message translates to:
  /// **'Select a patient to review their clinical lab cases.'**
  String get selectPatientLabCases;

  /// No description provided for @selectPatientDentalChart.
  ///
  /// In en, this message translates to:
  /// **'Select a patient to open their dental chart.'**
  String get selectPatientDentalChart;

  /// No description provided for @dentition.
  ///
  /// In en, this message translates to:
  /// **'Dentition'**
  String get dentition;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @toothHistory.
  ///
  /// In en, this message translates to:
  /// **'Tooth history'**
  String get toothHistory;

  /// No description provided for @surfaceMap.
  ///
  /// In en, this message translates to:
  /// **'Surface map'**
  String get surfaceMap;

  /// No description provided for @linkedRecords.
  ///
  /// In en, this message translates to:
  /// **'Linked records'**
  String get linkedRecords;

  /// No description provided for @selectClinicalFileFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a clinical file first'**
  String get selectClinicalFileFirst;

  /// No description provided for @labCase.
  ///
  /// In en, this message translates to:
  /// **'Lab case'**
  String get labCase;

  /// No description provided for @fitted.
  ///
  /// In en, this message translates to:
  /// **'Fitted'**
  String get fitted;

  /// No description provided for @measurements.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get measurements;

  /// No description provided for @doctorNotes.
  ///
  /// In en, this message translates to:
  /// **'Doctor notes'**
  String get doctorNotes;

  /// No description provided for @labNotes.
  ///
  /// In en, this message translates to:
  /// **'Lab notes'**
  String get labNotes;

  /// No description provided for @workType.
  ///
  /// In en, this message translates to:
  /// **'Work type'**
  String get workType;

  /// No description provided for @workTypeRequired.
  ///
  /// In en, this message translates to:
  /// **'Work type is required'**
  String get workTypeRequired;

  /// No description provided for @requested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get requested;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get delivered;

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get image;

  /// No description provided for @xray.
  ///
  /// In en, this message translates to:
  /// **'X-ray'**
  String get xray;

  /// No description provided for @document.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get document;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @clinical.
  ///
  /// In en, this message translates to:
  /// **'Clinical'**
  String get clinical;

  /// No description provided for @private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get private;

  /// No description provided for @medication.
  ///
  /// In en, this message translates to:
  /// **'Medication'**
  String get medication;

  /// No description provided for @medicationRequired.
  ///
  /// In en, this message translates to:
  /// **'Medication is required'**
  String get medicationRequired;

  /// No description provided for @dosage.
  ///
  /// In en, this message translates to:
  /// **'Dosage'**
  String get dosage;

  /// No description provided for @frequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get frequency;

  /// No description provided for @instructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get instructions;

  /// No description provided for @noClinicalAttachmentsLinked.
  ///
  /// In en, this message translates to:
  /// **'No clinical attachments are linked to this visit.'**
  String get noClinicalAttachmentsLinked;

  /// No description provided for @noPrescriptionsLinked.
  ///
  /// In en, this message translates to:
  /// **'No prescriptions are linked to this visit.'**
  String get noPrescriptionsLinked;

  /// No description provided for @noLabCasesLinked.
  ///
  /// In en, this message translates to:
  /// **'No lab cases are linked to this visit.'**
  String get noLabCasesLinked;

  /// No description provided for @noClinicalNotesLinked.
  ///
  /// In en, this message translates to:
  /// **'No clinical notes are linked to this visit.'**
  String get noClinicalNotesLinked;

  /// No description provided for @noInvoicesLinked.
  ///
  /// In en, this message translates to:
  /// **'No invoices are linked to this visit.'**
  String get noInvoicesLinked;

  /// No description provided for @noPaymentsLinked.
  ///
  /// In en, this message translates to:
  /// **'No payments are linked to this visit.'**
  String get noPaymentsLinked;

  /// No description provided for @patientUuidRequiredBeforeInvoice.
  ///
  /// In en, this message translates to:
  /// **'A patient UUID is required before creating an invoice.'**
  String get patientUuidRequiredBeforeInvoice;

  /// No description provided for @visitUuidRequiredClinicalLinks.
  ///
  /// In en, this message translates to:
  /// **'Save or create this visit first. Clinical links require a visit UUID.'**
  String get visitUuidRequiredClinicalLinks;

  /// No description provided for @visitLinkedWorkflowsSaveFirstHint.
  ///
  /// In en, this message translates to:
  /// **'The visit will be saved first, then the selected clinical link will open.'**
  String get visitLinkedWorkflowsSaveFirstHint;

  /// No description provided for @visitPaymentRequiresInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create a visit-linked invoice with a remaining balance before receiving a payment.'**
  String get visitPaymentRequiresInvoice;

  /// No description provided for @chartExportSaved.
  ///
  /// In en, this message translates to:
  /// **'Chart export saved'**
  String get chartExportSaved;

  /// No description provided for @chartExportCurrent.
  ///
  /// In en, this message translates to:
  /// **'Print or export the current chart.'**
  String get chartExportCurrent;

  /// No description provided for @chartExportSelected.
  ///
  /// In en, this message translates to:
  /// **'Print or export records for {teeth}.'**
  String chartExportSelected(Object teeth);

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get exportJson;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @printPdf.
  ///
  /// In en, this message translates to:
  /// **'Print PDF'**
  String get printPdf;

  /// No description provided for @dentalChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Dental Chart'**
  String get dentalChartTitle;

  /// No description provided for @surfaces.
  ///
  /// In en, this message translates to:
  /// **'Surfaces'**
  String get surfaces;

  /// No description provided for @generated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get generated;

  /// No description provided for @noDataSelectedPeriod.
  ///
  /// In en, this message translates to:
  /// **'No data for the selected period.'**
  String get noDataSelectedPeriod;

  /// No description provided for @noAppointmentsScheduledToday.
  ///
  /// In en, this message translates to:
  /// **'No appointments scheduled today.'**
  String get noAppointmentsScheduledToday;

  /// No description provided for @noRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'No recent activity.'**
  String get noRecentActivity;

  /// No description provided for @enterpriseKpis.
  ///
  /// In en, this message translates to:
  /// **'Enterprise KPIs'**
  String get enterpriseKpis;

  /// No description provided for @financialOverview.
  ///
  /// In en, this message translates to:
  /// **'Financial overview'**
  String get financialOverview;

  /// No description provided for @appointmentOverview.
  ///
  /// In en, this message translates to:
  /// **'Appointment overview'**
  String get appointmentOverview;

  /// No description provided for @inventoryAlerts.
  ///
  /// In en, this message translates to:
  /// **'Inventory alerts'**
  String get inventoryAlerts;

  /// No description provided for @branchMetrics.
  ///
  /// In en, this message translates to:
  /// **'Branch metrics'**
  String get branchMetrics;

  /// No description provided for @activityTimeline.
  ///
  /// In en, this message translates to:
  /// **'Activity timeline'**
  String get activityTimeline;

  /// No description provided for @operations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operations;

  /// No description provided for @enterpriseSettings.
  ///
  /// In en, this message translates to:
  /// **'Enterprise settings'**
  String get enterpriseSettings;

  /// No description provided for @loadBranch.
  ///
  /// In en, this message translates to:
  /// **'Load branch'**
  String get loadBranch;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @unableToLoadSettings.
  ///
  /// In en, this message translates to:
  /// **'Unable to load settings'**
  String get unableToLoadSettings;

  /// No description provided for @noSettingsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No settings available'**
  String get noSettingsAvailable;

  /// No description provided for @noSettingsAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Your role does not currently expose configurable settings.'**
  String get noSettingsAvailableMessage;

  /// No description provided for @invalidBranch.
  ///
  /// In en, this message translates to:
  /// **'Invalid branch'**
  String get invalidBranch;

  /// No description provided for @invalidBranchMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a branch ID greater than zero.'**
  String get invalidBranchMessage;

  /// No description provided for @fixSettingValues.
  ///
  /// In en, this message translates to:
  /// **'Fix setting values'**
  String get fixSettingValues;

  /// No description provided for @invalidSettingValuesMessage.
  ///
  /// In en, this message translates to:
  /// **'One or more settings have invalid values.'**
  String get invalidSettingValuesMessage;

  /// No description provided for @noChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get noChanges;

  /// No description provided for @noChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'There are no modified settings to save.'**
  String get noChangesMessage;

  /// No description provided for @offlineCache.
  ///
  /// In en, this message translates to:
  /// **'Offline cache'**
  String get offlineCache;

  /// No description provided for @offlineCacheSettingsMessage.
  ///
  /// In en, this message translates to:
  /// **'These settings are loaded from the local database. Saved edits will be queued for sync.'**
  String get offlineCacheSettingsMessage;

  /// No description provided for @onlineRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection required'**
  String get onlineRequiredTitle;

  /// No description provided for @onlineRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'This module is online-only. Reconnect to the clinic server to load data or save changes.'**
  String get onlineRequiredMessage;

  /// No description provided for @backupOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup operation failed'**
  String get backupOperationFailed;

  /// No description provided for @includeClinicalAttachments.
  ///
  /// In en, this message translates to:
  /// **'Include clinical attachments'**
  String get includeClinicalAttachments;

  /// No description provided for @alsoCopyToCloudDisk.
  ///
  /// In en, this message translates to:
  /// **'Also copy to cloud disk'**
  String get alsoCopyToCloudDisk;

  /// No description provided for @unableToLoadSchedules.
  ///
  /// In en, this message translates to:
  /// **'Unable to load schedules'**
  String get unableToLoadSchedules;

  /// No description provided for @noScheduleConfigured.
  ///
  /// In en, this message translates to:
  /// **'No schedule configured'**
  String get noScheduleConfigured;

  /// No description provided for @noScheduleConfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a schedule to automate backup jobs.'**
  String get noScheduleConfiguredMessage;

  /// No description provided for @unableToLoadBackupHistory.
  ///
  /// In en, this message translates to:
  /// **'Unable to load backup history'**
  String get unableToLoadBackupHistory;

  /// No description provided for @noBackupsYet.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get noBackupsYet;

  /// No description provided for @noBackupsMessage.
  ///
  /// In en, this message translates to:
  /// **'Run a manual backup or configure a schedule.'**
  String get noBackupsMessage;

  /// No description provided for @restoreBlocked.
  ///
  /// In en, this message translates to:
  /// **'Restore blocked'**
  String get restoreBlocked;

  /// No description provided for @confirmRestore.
  ///
  /// In en, this message translates to:
  /// **'Confirm restore'**
  String get confirmRestore;

  /// No description provided for @validationWarnings.
  ///
  /// In en, this message translates to:
  /// **'Validation warnings'**
  String get validationWarnings;

  /// No description provided for @backupUuid.
  ///
  /// In en, this message translates to:
  /// **'Backup UUID'**
  String get backupUuid;

  /// No description provided for @merge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get merge;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @hourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get hourly;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @scheduleName.
  ///
  /// In en, this message translates to:
  /// **'Schedule name'**
  String get scheduleName;

  /// No description provided for @collection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collection;

  /// No description provided for @stockAlerts.
  ///
  /// In en, this message translates to:
  /// **'Stock alerts'**
  String get stockAlerts;

  /// No description provided for @unableToSaveTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Unable to save treatment plan'**
  String get unableToSaveTreatmentPlan;

  /// No description provided for @createTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get createTreatmentPlan;

  /// No description provided for @unableToLoadTreatmentPlans.
  ///
  /// In en, this message translates to:
  /// **'Unable to load treatment plans'**
  String get unableToLoadTreatmentPlans;

  /// No description provided for @noTreatmentPlans.
  ///
  /// In en, this message translates to:
  /// **'No treatment plans'**
  String get noTreatmentPlans;

  /// No description provided for @noTreatmentPlansMessage.
  ///
  /// In en, this message translates to:
  /// **'Create the first plan to start staged care.'**
  String get noTreatmentPlansMessage;

  /// No description provided for @noPatientTreatmentPlansMessage.
  ///
  /// In en, this message translates to:
  /// **'No staged treatment has been planned for this patient.'**
  String get noPatientTreatmentPlansMessage;

  /// No description provided for @selectTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Select a plan'**
  String get selectTreatmentPlan;

  /// No description provided for @selectTreatmentPlanMessage.
  ///
  /// In en, this message translates to:
  /// **'Plan stages, items, approvals, and finance appear here.'**
  String get selectTreatmentPlanMessage;

  /// No description provided for @approval.
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get approval;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @estimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get estimate;

  /// No description provided for @invoiced.
  ///
  /// In en, this message translates to:
  /// **'Invoiced'**
  String get invoiced;

  /// No description provided for @treatmentPlanIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Treatment plan is incomplete'**
  String get treatmentPlanIncomplete;

  /// No description provided for @treatmentPlanRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Patient, title, and item descriptions are required.'**
  String get treatmentPlanRequiredFields;

  /// No description provided for @treatmentPlanPdfOpened.
  ///
  /// In en, this message translates to:
  /// **'Treatment plan PDF opened'**
  String get treatmentPlanPdfOpened;

  /// No description provided for @treatmentPlanUpdated.
  ///
  /// In en, this message translates to:
  /// **'Treatment plan updated'**
  String get treatmentPlanUpdated;

  /// No description provided for @treatmentPlanInvoiceRequiresCompletedVisitServices.
  ///
  /// In en, this message translates to:
  /// **'Invoices from a treatment plan require completed service items linked to completed visits.'**
  String get treatmentPlanInvoiceRequiresCompletedVisitServices;

  /// No description provided for @planSummary.
  ///
  /// In en, this message translates to:
  /// **'Plan summary'**
  String get planSummary;

  /// No description provided for @openDiagnoses.
  ///
  /// In en, this message translates to:
  /// **'Open diagnoses'**
  String get openDiagnoses;

  /// No description provided for @chooseDiagnosesForTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Choose the diagnoses that should become treatment plan items. The doctor decides which diagnoses need treatment.'**
  String get chooseDiagnosesForTreatmentPlan;

  /// No description provided for @noOpenDiagnosesForPlan.
  ///
  /// In en, this message translates to:
  /// **'No open diagnoses are available for this patient.'**
  String get noOpenDiagnosesForPlan;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @accepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get accepted;

  /// No description provided for @addToVisit.
  ///
  /// In en, this message translates to:
  /// **'Add to visit'**
  String get addToVisit;

  /// No description provided for @treatmentPlanItemsForVisit.
  ///
  /// In en, this message translates to:
  /// **'Treatment plan items for this visit'**
  String get treatmentPlanItemsForVisit;

  /// No description provided for @chooseTreatmentPlanItemsForVisit.
  ///
  /// In en, this message translates to:
  /// **'Choose the planned services the doctor will perform in this visit.'**
  String get chooseTreatmentPlanItemsForVisit;

  /// No description provided for @noTreatmentPlanItemsForVisit.
  ///
  /// In en, this message translates to:
  /// **'No planned treatment items are available for this patient.'**
  String get noTreatmentPlanItemsForVisit;

  /// No description provided for @stagesCommaSeparated.
  ///
  /// In en, this message translates to:
  /// **'Stages (comma separated)'**
  String get stagesCommaSeparated;

  /// No description provided for @treatmentItems.
  ///
  /// In en, this message translates to:
  /// **'Treatment items'**
  String get treatmentItems;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @itemNumber.
  ///
  /// In en, this message translates to:
  /// **'Item {index}'**
  String itemNumber(Object index);

  /// No description provided for @createPlan.
  ///
  /// In en, this message translates to:
  /// **'Create plan'**
  String get createPlan;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @stages.
  ///
  /// In en, this message translates to:
  /// **'Stages'**
  String get stages;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @invalidReportRange.
  ///
  /// In en, this message translates to:
  /// **'Invalid report range'**
  String get invalidReportRange;

  /// No description provided for @invalidReportRangeMessage.
  ///
  /// In en, this message translates to:
  /// **'The start date must be before the end date.'**
  String get invalidReportRangeMessage;

  /// No description provided for @reportDateRangeExportBlocked.
  ///
  /// In en, this message translates to:
  /// **'Fix the report date range before exporting.'**
  String get reportDateRangeExportBlocked;

  /// No description provided for @reportFilters.
  ///
  /// In en, this message translates to:
  /// **'Report filters'**
  String get reportFilters;

  /// No description provided for @scheduledReports.
  ///
  /// In en, this message translates to:
  /// **'Scheduled reports'**
  String get scheduledReports;

  /// No description provided for @recentExports.
  ///
  /// In en, this message translates to:
  /// **'Recent exports'**
  String get recentExports;

  /// No description provided for @enterpriseAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Enterprise analytics'**
  String get enterpriseAnalytics;

  /// No description provided for @unableToLoadEnterpriseReport.
  ///
  /// In en, this message translates to:
  /// **'Unable to load enterprise report'**
  String get unableToLoadEnterpriseReport;

  /// No description provided for @revenueTrend.
  ///
  /// In en, this message translates to:
  /// **'Revenue trend'**
  String get revenueTrend;

  /// No description provided for @revenueByBranch.
  ///
  /// In en, this message translates to:
  /// **'Revenue by branch'**
  String get revenueByBranch;

  /// No description provided for @enterprise.
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get enterprise;

  /// No description provided for @excel.
  ///
  /// In en, this message translates to:
  /// **'Excel'**
  String get excel;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// No description provided for @number.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get number;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @cost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get cost;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @markRead.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get markRead;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @pdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get pdf;

  /// No description provided for @csv.
  ///
  /// In en, this message translates to:
  /// **'CSV'**
  String get csv;

  /// No description provided for @clinicalAttachmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clinical images and x-rays linked to this patient will appear here.'**
  String get clinicalAttachmentsEmpty;

  /// No description provided for @clinicalPrescriptionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clinical prescriptions linked to this patient will appear here.'**
  String get clinicalPrescriptionsEmpty;

  /// No description provided for @clinicalLabCasesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clinical lab cases linked to this patient will appear here.'**
  String get clinicalLabCasesEmpty;

  /// No description provided for @consentFormsUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Consent forms are ready when active consent templates are configured for the clinic.'**
  String get consentFormsUnavailableMessage;

  /// No description provided for @consentTemplates.
  ///
  /// In en, this message translates to:
  /// **'Consent templates'**
  String get consentTemplates;

  /// No description provided for @createConsent.
  ///
  /// In en, this message translates to:
  /// **'Create consent'**
  String get createConsent;

  /// No description provided for @selectConsentTemplate.
  ///
  /// In en, this message translates to:
  /// **'Select a consent template'**
  String get selectConsentTemplate;

  /// No description provided for @consentFormsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Patient consent records will appear here after creating one from a template.'**
  String get consentFormsEmpty;

  /// No description provided for @consentTemplatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active consent templates are available.'**
  String get consentTemplatesEmpty;

  /// No description provided for @consentUnsigned.
  ///
  /// In en, this message translates to:
  /// **'Unsigned'**
  String get consentUnsigned;

  /// No description provided for @consentSigned.
  ///
  /// In en, this message translates to:
  /// **'Signed'**
  String get consentSigned;

  /// No description provided for @consentRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get consentRevoked;

  /// No description provided for @signedAt.
  ///
  /// In en, this message translates to:
  /// **'Signed at'**
  String get signedAt;

  /// No description provided for @revokedAt.
  ///
  /// In en, this message translates to:
  /// **'Revoked at'**
  String get revokedAt;

  /// No description provided for @recordPaperSignature.
  ///
  /// In en, this message translates to:
  /// **'Capture signature'**
  String get recordPaperSignature;

  /// No description provided for @revokeConsent.
  ///
  /// In en, this message translates to:
  /// **'Revoke consent'**
  String get revokeConsent;

  /// No description provided for @printConsentPdf.
  ///
  /// In en, this message translates to:
  /// **'Print consent PDF'**
  String get printConsentPdf;

  /// No description provided for @signatureCaptureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Draw the signer signature before saving.'**
  String get signatureCaptureUnavailable;

  /// No description provided for @templateVersion.
  ///
  /// In en, this message translates to:
  /// **'Template version'**
  String get templateVersion;

  /// No description provided for @consentCreated.
  ///
  /// In en, this message translates to:
  /// **'Consent created'**
  String get consentCreated;

  /// No description provided for @consentUpdated.
  ///
  /// In en, this message translates to:
  /// **'Consent updated'**
  String get consentUpdated;

  /// No description provided for @newConsentTemplate.
  ///
  /// In en, this message translates to:
  /// **'New consent template'**
  String get newConsentTemplate;

  /// No description provided for @editConsentTemplate.
  ///
  /// In en, this message translates to:
  /// **'Edit consent template'**
  String get editConsentTemplate;

  /// No description provided for @consentTemplateSaved.
  ///
  /// In en, this message translates to:
  /// **'Consent template saved'**
  String get consentTemplateSaved;

  /// No description provided for @templateCode.
  ///
  /// In en, this message translates to:
  /// **'Template code'**
  String get templateCode;

  /// No description provided for @templateBody.
  ///
  /// In en, this message translates to:
  /// **'Template body'**
  String get templateBody;

  /// No description provided for @signerName.
  ///
  /// In en, this message translates to:
  /// **'Signer name'**
  String get signerName;

  /// No description provided for @signature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get signature;

  /// No description provided for @patientPortal.
  ///
  /// In en, this message translates to:
  /// **'Patient portal'**
  String get patientPortal;

  /// No description provided for @portalStatus.
  ///
  /// In en, this message translates to:
  /// **'Portal status'**
  String get portalStatus;

  /// No description provided for @portalExpiresAt.
  ///
  /// In en, this message translates to:
  /// **'Portal expires at'**
  String get portalExpiresAt;

  /// No description provided for @portalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Portal unavailable'**
  String get portalUnavailable;

  /// No description provided for @portalUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'This portal link is invalid, expired, revoked, or temporarily unavailable.'**
  String get portalUnavailableMessage;

  /// No description provided for @patientPortalSecureNotice.
  ///
  /// In en, this message translates to:
  /// **'Only approved patient-facing records are visible here.'**
  String get patientPortalSecureNotice;

  /// No description provided for @upcomingAppointments.
  ///
  /// In en, this message translates to:
  /// **'Upcoming appointments'**
  String get upcomingAppointments;

  /// No description provided for @recentVisits.
  ///
  /// In en, this message translates to:
  /// **'Recent visits'**
  String get recentVisits;

  /// No description provided for @treatmentPlanSummary.
  ///
  /// In en, this message translates to:
  /// **'Treatment plans'**
  String get treatmentPlanSummary;

  /// No description provided for @invoiceSummary.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoiceSummary;

  /// No description provided for @paymentSummary.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentSummary;

  /// No description provided for @prescriptionSummary.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions'**
  String get prescriptionSummary;

  /// No description provided for @noPortalItems.
  ///
  /// In en, this message translates to:
  /// **'No visible records'**
  String get noPortalItems;

  /// No description provided for @prescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get prescription;

  /// No description provided for @downloadReady.
  ///
  /// In en, this message translates to:
  /// **'Download ready'**
  String get downloadReady;

  /// No description provided for @noImageOrXrayLinked.
  ///
  /// In en, this message translates to:
  /// **'No image or x-ray linked to this tooth.'**
  String get noImageOrXrayLinked;

  /// No description provided for @noLabCaseLinked.
  ///
  /// In en, this message translates to:
  /// **'No lab case linked to this tooth.'**
  String get noLabCaseLinked;

  /// No description provided for @noPrescriptionLinked.
  ///
  /// In en, this message translates to:
  /// **'No prescription linked to this tooth.'**
  String get noPrescriptionLinked;

  /// No description provided for @noClinicalNoteLinked.
  ///
  /// In en, this message translates to:
  /// **'No clinical note linked to this tooth.'**
  String get noClinicalNoteLinked;

  /// No description provided for @noLinkedClinicalHistory.
  ///
  /// In en, this message translates to:
  /// **'No linked clinical history for this tooth.'**
  String get noLinkedClinicalHistory;

  /// No description provided for @shade.
  ///
  /// In en, this message translates to:
  /// **'Shade'**
  String get shade;

  /// No description provided for @noFileSelected.
  ///
  /// In en, this message translates to:
  /// **'No file selected'**
  String get noFileSelected;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @clinicalFiles.
  ///
  /// In en, this message translates to:
  /// **'Clinical files'**
  String get clinicalFiles;

  /// No description provided for @newTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'New treatment plan'**
  String get newTreatmentPlan;

  /// No description provided for @editTreatmentPlan.
  ///
  /// In en, this message translates to:
  /// **'Edit treatment plan'**
  String get editTreatmentPlan;

  /// No description provided for @visitUuid.
  ///
  /// In en, this message translates to:
  /// **'Visit UUID'**
  String get visitUuid;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @patientApprove.
  ///
  /// In en, this message translates to:
  /// **'Patient approve'**
  String get patientApprove;

  /// No description provided for @outstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get outstanding;

  /// No description provided for @averageInvoice.
  ///
  /// In en, this message translates to:
  /// **'Average invoice'**
  String get averageInvoice;

  /// No description provided for @completion.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get completion;

  /// No description provided for @noLowStockItems.
  ///
  /// In en, this message translates to:
  /// **'No low-stock items.'**
  String get noLowStockItems;

  /// No description provided for @noExpiringItems.
  ///
  /// In en, this message translates to:
  /// **'No expiring items.'**
  String get noExpiringItems;

  /// No description provided for @activeBranches.
  ///
  /// In en, this message translates to:
  /// **'Active branches'**
  String get activeBranches;

  /// No description provided for @visitsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} visits'**
  String visitsCount(Object count);

  /// No description provided for @invoicesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} invoices'**
  String invoicesCount(Object count);

  /// No description provided for @saveSchedule.
  ///
  /// In en, this message translates to:
  /// **'Save schedule'**
  String get saveSchedule;

  /// No description provided for @processDue.
  ///
  /// In en, this message translates to:
  /// **'Process due'**
  String get processDue;

  /// No description provided for @validate.
  ///
  /// In en, this message translates to:
  /// **'Validate'**
  String get validate;

  /// No description provided for @backupOperations.
  ///
  /// In en, this message translates to:
  /// **'Backup operations'**
  String get backupOperations;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get backupFailed;

  /// No description provided for @backupCompleted.
  ///
  /// In en, this message translates to:
  /// **'Backup completed'**
  String get backupCompleted;

  /// No description provided for @scheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Schedule failed'**
  String get scheduleFailed;

  /// No description provided for @scheduleSaved.
  ///
  /// In en, this message translates to:
  /// **'Schedule saved'**
  String get scheduleSaved;

  /// No description provided for @processingFailed.
  ///
  /// In en, this message translates to:
  /// **'Processing failed'**
  String get processingFailed;

  /// No description provided for @schedulesProcessed.
  ///
  /// In en, this message translates to:
  /// **'Schedules processed'**
  String get schedulesProcessed;

  /// No description provided for @schedulesProcessedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} schedule(s) processed.'**
  String schedulesProcessedCount(Object count);

  /// No description provided for @manualBackup.
  ///
  /// In en, this message translates to:
  /// **'Manual backup'**
  String get manualBackup;

  /// No description provided for @scheduledBackup.
  ///
  /// In en, this message translates to:
  /// **'Scheduled backup'**
  String get scheduledBackup;

  /// No description provided for @runBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Run backup now'**
  String get runBackupNow;

  /// No description provided for @attachmentsIncludedScheduledBackups.
  ///
  /// In en, this message translates to:
  /// **'Attachments are included in scheduled backups.'**
  String get attachmentsIncludedScheduledBackups;

  /// No description provided for @attachmentFilesExcluded.
  ///
  /// In en, this message translates to:
  /// **'Attachment files are excluded.'**
  String get attachmentFilesExcluded;

  /// No description provided for @backupValid.
  ///
  /// In en, this message translates to:
  /// **'Backup valid'**
  String get backupValid;

  /// No description provided for @backupInvalid.
  ///
  /// In en, this message translates to:
  /// **'Backup invalid'**
  String get backupInvalid;

  /// No description provided for @backupValidationFailedRestoreNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Backup validation failed. Restore was not started.'**
  String get backupValidationFailedRestoreNotStarted;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get restoreFailed;

  /// No description provided for @restoreQueued.
  ///
  /// In en, this message translates to:
  /// **'Restore queued'**
  String get restoreQueued;

  /// No description provided for @typeBackupUuidToConfirmRestore.
  ///
  /// In en, this message translates to:
  /// **'Type the backup UUID to confirm this restore operation.'**
  String get typeBackupUuidToConfirmRestore;

  /// No description provided for @deletePatientMessage.
  ///
  /// In en, this message translates to:
  /// **'Archive patient {name}? The patient will be removed from active lists, while clinical and financial records remain linked for audit.'**
  String deletePatientMessage(Object name);

  /// No description provided for @fileUploaded.
  ///
  /// In en, this message translates to:
  /// **'File uploaded'**
  String get fileUploaded;

  /// No description provided for @printSummary.
  ///
  /// In en, this message translates to:
  /// **'Print summary'**
  String get printSummary;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard.'**
  String get copiedToClipboard;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadSaved.
  ///
  /// In en, this message translates to:
  /// **'Download saved'**
  String get downloadSaved;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @validEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validEmailRequired;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Reset link sent'**
  String get resetLinkSent;

  /// No description provided for @resetLinkSentMessage.
  ///
  /// In en, this message translates to:
  /// **'If the email exists, a password reset link has been sent.'**
  String get resetLinkSentMessage;

  /// No description provided for @whatsappOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp.'**
  String get whatsappOpenFailed;

  /// No description provided for @whatsappAppointmentMessage.
  ///
  /// In en, this message translates to:
  /// **'Hello {patient}, this is a reminder for your dental appointment on {dateTime}.'**
  String whatsappAppointmentMessage(Object patient, Object dateTime);

  /// No description provided for @noVisitLinkedToAppointment.
  ///
  /// In en, this message translates to:
  /// **'No visit is linked to this appointment yet.'**
  String get noVisitLinkedToAppointment;

  /// No description provided for @linkedVisitId.
  ///
  /// In en, this message translates to:
  /// **'Linked visit ID: {id}'**
  String linkedVisitId(Object id);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String durationMinutes(Object count);

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String lastUpdated(Object time);

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @appointmentFinanceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No invoice or payment is linked to this appointment yet.'**
  String get appointmentFinanceUnavailable;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @unableToSaveSettings.
  ///
  /// In en, this message translates to:
  /// **'Unable to save settings'**
  String get unableToSaveSettings;

  /// No description provided for @settingsQueuedForSync.
  ///
  /// In en, this message translates to:
  /// **'Changes are stored locally and queued for sync.'**
  String get settingsQueuedForSync;

  /// No description provided for @settingsUpdatedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} setting(s) updated.'**
  String settingsUpdatedCount(Object count);

  /// No description provided for @clinicBackup.
  ///
  /// In en, this message translates to:
  /// **'Clinic backup'**
  String get clinicBackup;

  /// No description provided for @backupValidationSummary.
  ///
  /// In en, this message translates to:
  /// **'{rows} row(s), {tables} table(s).'**
  String backupValidationSummary(Object rows, Object tables);

  /// No description provided for @backupValidationPassed.
  ///
  /// In en, this message translates to:
  /// **'Validation passed for {rows} row(s) across {tables} table(s).'**
  String backupValidationPassed(Object rows, Object tables);

  /// No description provided for @configurableSettingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} configurable setting(s)'**
  String configurableSettingsCount(Object count);

  /// No description provided for @editable.
  ///
  /// In en, this message translates to:
  /// **'Editable'**
  String get editable;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get readOnly;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @enterWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get enterWholeNumber;

  /// No description provided for @enterValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get enterValidNumber;

  /// No description provided for @enterValidJson.
  ///
  /// In en, this message translates to:
  /// **'Enter valid JSON.'**
  String get enterValidJson;

  /// No description provided for @chooseAvailableOption.
  ///
  /// In en, this message translates to:
  /// **'Choose one of the available options.'**
  String get chooseAvailableOption;

  /// No description provided for @useRequiredFormat.
  ///
  /// In en, this message translates to:
  /// **'Use the required {label} format.'**
  String useRequiredFormat(Object label);

  /// No description provided for @valueAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Value must be at least {value}.'**
  String valueAtLeast(Object value);

  /// No description provided for @valueAtMost.
  ///
  /// In en, this message translates to:
  /// **'Value must be at most {value}.'**
  String valueAtMost(Object value);

  /// No description provided for @clinicSettings.
  ///
  /// In en, this message translates to:
  /// **'Clinic settings'**
  String get clinicSettings;

  /// No description provided for @billingSettings.
  ///
  /// In en, this message translates to:
  /// **'Billing settings'**
  String get billingSettings;

  /// No description provided for @branchSettings.
  ///
  /// In en, this message translates to:
  /// **'Branch settings'**
  String get branchSettings;

  /// No description provided for @themeSettings.
  ///
  /// In en, this message translates to:
  /// **'Theme settings'**
  String get themeSettings;

  /// No description provided for @printerSettings.
  ///
  /// In en, this message translates to:
  /// **'Printer settings'**
  String get printerSettings;

  /// No description provided for @notificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationSettings;

  /// No description provided for @backupSettings.
  ///
  /// In en, this message translates to:
  /// **'Backup settings'**
  String get backupSettings;

  /// No description provided for @localizationSettings.
  ///
  /// In en, this message translates to:
  /// **'Localization settings'**
  String get localizationSettings;

  /// No description provided for @securitySettings.
  ///
  /// In en, this message translates to:
  /// **'Security settings'**
  String get securitySettings;

  /// No description provided for @userPreferences.
  ///
  /// In en, this message translates to:
  /// **'User preferences'**
  String get userPreferences;

  /// No description provided for @emergencyTreatmentWithoutPlan.
  ///
  /// In en, this message translates to:
  /// **'Emergency treatment without an approved plan'**
  String get emergencyTreatmentWithoutPlan;

  /// No description provided for @emergencyOverridePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'This treatment is not linked to an approved treatment plan. Only users with emergency override permission can save it.'**
  String get emergencyOverridePermissionRequired;

  /// No description provided for @emergencyOverrideReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a clear emergency reason with at least 10 characters before saving this treatment.'**
  String get emergencyOverrideReasonRequired;

  /// No description provided for @emergencyOverrideReason.
  ///
  /// In en, this message translates to:
  /// **'Emergency override reason'**
  String get emergencyOverrideReason;

  /// No description provided for @labCaseRequiredForService.
  ///
  /// In en, this message translates to:
  /// **'This service requires lab work. Create or select a lab case before completing the visit or invoicing the item.'**
  String get labCaseRequiredForService;

  /// No description provided for @labCaseLinkedForService.
  ///
  /// In en, this message translates to:
  /// **'A clinical lab case is linked to this treatment.'**
  String get labCaseLinkedForService;

  /// No description provided for @linkedLabCase.
  ///
  /// In en, this message translates to:
  /// **'Linked lab case'**
  String get linkedLabCase;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
