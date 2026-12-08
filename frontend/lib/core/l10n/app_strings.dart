abstract final class AppStrings {
  static const String appTitle = 'IronCraft';
  static const String tagline = 'Precision workout planning & execution';
  static const String heroHeadline = 'Train with structure.\nMeasure every rep.';
  static const String heroSubtitle =
      'Build straight sets, supersets, and circuits with exact timing protocols across web and mobile.';
  static const String heroProtocolBadge = 'EMOM · AMRAP · TABATA · REST';
  static const String heroMetricSample = '4 x 12 · 100 KG · 01:30';

  // Auth shared
  static const String emailLabel = 'Email';
  static const String emailHint = 'you@ironcraft.app';
  static const String passwordLabel = 'Password';
  static const String passwordHint = 'Minimum 8 characters';
  static const String fullNameLabel = 'Full name';
  static const String fullNameHint = 'Alex Rivera';
  static const String confirmPasswordLabel = 'Confirm password';
  static const String rememberMeLabel = 'Remember me on this device';
  static const String showPasswordTooltip = 'Show password';
  static const String hidePasswordTooltip = 'Hide password';

  // Login
  static const String loginTitle = 'Welcome back';
  static const String loginSubtitle = 'Sign in to access your routines and training sessions.';
  static const String loginButton = 'Sign in';
  static const String noAccountPrompt = "Don't have an account?";
  static const String createAccountLink = 'Create account';
  static const String forgotPasswordLink = 'Forgot password?';

  // Forgot password
  static const String forgotPasswordTitle = 'Reset your password';
  static const String forgotPasswordSubtitle =
      'Enter the email associated with your account and we will send you a reset link.';
  static const String sendResetLinkButton = 'Send reset link';
  static const String checkEmailTitle = 'Check your email';
  static const String checkEmailBody =
      'If an account exists for that address, we sent a link to reset your password.';
  static const String sendAnotherLinkButton = 'Send another link';
  static const String backToSignInLink = 'Back to sign in';

  // Reset password
  static const String resetPasswordTitle = 'Set a new password';
  static const String resetPasswordSubtitle =
      'Choose a strong password for your IronCraft account.';
  static const String newPasswordLabel = 'New password';
  static const String confirmNewPasswordLabel = 'Confirm new password';
  static const String updatePasswordButton = 'Update password';
  static const String invalidResetLinkError =
      'This password reset link is missing or invalid. Request a new one to continue.';
  static const String requestNewLinkButton = 'Request new link';
  static const String passwordUpdatedTitle = 'Password updated';
  static const String passwordUpdatedBody =
      'Your password has been changed. Sign in with your new credentials.';

  // Register
  static const String registerTitle = 'Create your account';
  static const String registerSubtitle = 'Start structuring your workouts with precision.';
  static const String registerButton = 'Create account';
  static const String haveAccountPrompt = 'Already have an account?';
  static const String signInLink = 'Sign in';

  // Validation
  static const String emailRequired = 'Email is required';
  static const String emailInvalid = 'Enter a valid email address';
  static const String passwordRequired = 'Password is required';
  static const String passwordMinLength = 'Password must be at least 8 characters';
  static const String passwordMismatch = 'Passwords do not match';
  static const String fullNameRequired = 'Full name is required';

  // Home / Session
  static const String signedInAs = 'Signed in as';
  static const String roleLabel = 'Role';
  static const String signOutButton = 'Sign out';
  static const String restoringSession = 'Restoring session...';
  static const String apiStatusLabel = 'Backend API';
  static const String apiStatusOnline = 'Online';
  static const String apiStatusChecking = 'Checking connection...';
  static const String apiStatusOffline = 'Unavailable';
  static const String checkApiButton = 'Refresh status';
  static const String unexpectedError = 'Unexpected network error';
}
