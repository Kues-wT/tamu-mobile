/// Which TAMU site this build is, chosen when it is built:
///
///   flutter build web --dart-define=TAMU_APP=admin   the admin website
///   (no TAMU_APP)                                    the farmer/buyer app
///
/// The server already refuses admin data to farmers and buyers; this keeps
/// each site to its own users, so an account signs in only where it belongs.
const bool kAdminPortal = String.fromEnvironment('TAMU_APP') == 'admin';

/// Null when an account with [role] may sign in on this build, otherwise
/// the message telling the user where to sign in instead.
String? wrongPortalMessage(String role, {bool adminPortal = kAdminPortal}) {
  if (adminPortal && role != 'admin') {
    return 'This is the TAMU admin website. Farmers and buyers, please use '
        'the TAMU app.';
  }
  if (!adminPortal && role == 'admin') {
    return 'Admin accounts sign in on the TAMU admin website.';
  }
  return null;
}
