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
  static const String accountTypeLabel = 'Account type';
  static const String userAccountLabel = 'User Account';
  static const String userAccountHint = 'Personal training';
  static const String trainerAccountLabel = 'Trainer Account';
  static const String trainerAccountHint = 'Clients & groups';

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

  // Navigation
  static const String navHome = 'Home';
  static const String navExercises = 'Exercises';
  static const String navRoutines = 'Routines';
  static const String navSessions = 'Sessions';
  static const String navClients = 'Clients';
  static const String navProfile = 'Profile';
  static const String openMenuTooltip = 'Toggle navigation menu';

  // Exercise Catalog
  static const String catalogTitle = 'Exercise Library';
  static const String catalogSubtitle =
      'Explore global movements by muscle group, equipment, and specificity.';
  static const String searchExercisesHint = 'Search by name, muscle, or equipment...';
  static const String filtersButton = 'Filters';
  static const String filterExerciseType = 'Exercise type';
  static const String filterMuscleGroup = 'Muscle group';
  static const String filterEquipment = 'Equipment';
  static const String clearFilters = 'Clear filters';
  static const String retryButton = 'Try again';
  static const String catalogLoadError = 'Could not load exercises';
  static const String noExercisesFound = 'No exercises match your filters';
  static const String exercisesCountSuffix = 'EXERCISES';

  // Exercise Detail
  static const String backToCatalog = 'Back to library';
  static const String primaryMuscleLabel = 'Primary Muscle';
  static const String equipmentLabel = 'Equipment';
  static const String movementTypeLabel = 'Movement Type';
  static const String overviewLabel = 'Execution Overview';
  static const String noDescriptionAvailable =
      'Follow controlled concentric and eccentric form throughout the full range of motion.';
  static const String exerciseNotFoundTitle = 'Exercise not found';
  static const String exerciseNotFoundBody =
      'The requested movement could not be located in the global library.';

  // Routines
  static const String routinesTitle = 'My Routines';
  static const String routinesSubtitle =
      'Manage your structured workouts, blocks, and training protocols.';
  static const String routinesCountSuffix = 'ROUTINES';
  static const String routinesLoadError = 'Could not load routines';
  static const String noRoutinesYet = 'No routines yet';
  static const String noRoutinesHint =
      'Your saved training routines will appear here.';
  static const String deleteRoutineTooltip = 'Delete routine';
  static const String deleteRoutineDialogTitle = 'Delete routine?';
  static const String deleteRoutineDialogBody =
      'This will permanently remove the routine and all of its workout blocks.';
  static const String cancelButton = 'Cancel';
  static const String deleteButton = 'Delete';
  static const String blocksLabel = 'BLOCKS';
  static const String exercisesLabel = 'EXERCISES';

  // Routine Detail
  static const String backToRoutines = 'Back to routines';
  static const String setColumnLabel = 'SET';
  static const String repsColumnLabel = 'REPS';
  static const String weightColumnLabel = 'WEIGHT (KG)';
  static const String addSetButton = 'Add set';
  static const String saveChangesButton = 'Save';
  static const String savedFeedback = 'Saved';
  static const String removeExerciseTooltip = 'Remove exercise';
  static const String addExerciseButton = 'Add exercise';
  static const String addExerciseDialogTitle = 'Add exercise to block';
  static const String emptyBlockHint = 'No exercises in this block yet.';
  static const String routineNotFoundTitle = 'Routine not found';
  static const String addBlockButton = 'Add block';
  static const String addBlockDialogTitle = 'Add workout block';
  static const String editBlockDialogTitle = 'Edit workout block';
  static const String editBlockTooltip = 'Edit block';
  static const String editRoutineTooltip = 'Edit routine';
  static const String editRoutineDialogTitle = 'Edit routine details';
  static const String blockNameLabel = 'Block name (optional)';
  static const String blockNameHint = 'e.g. Primary Strength';
  static const String groupingTypeLabel = 'Grouping type';
  static const String timingProtocolLabel = 'Timing protocol';
  static const String restSecondsLabel = 'Rest (sec)';
  static const String intervalSecondsLabel = 'Interval (sec)';
  static const String totalMinutesLabel = 'Total (min)';
  static const String durationSecondsLabel = 'Duration (sec)';
  static const String workSecondsLabel = 'Work (sec)';
  static const String roundsLabel = 'Rounds';
  static const String timeCapSecondsLabel = 'Time cap (sec)';
  static const String removeBlockTooltip = 'Remove block';
  static const String setsAssignedSuffix = 'SETS ASSIGNED';
  static const String blockSetLimitReachedHint =
      'All sets for this protocol are assigned. Reduce sets on another exercise to add more.';

  // Create Routine
  static const String newRoutineButton = 'New routine';
  static const String createRoutineTitle = 'Create Routine';
  static const String createRoutineSubtitle =
      'Name your workout, configure blocks, and add exercises.';
  static const String routineNameLabel = 'Routine name';
  static const String routineNameHint = 'e.g. Push Day Hypertrophy';
  static const String routineNameRequired = 'Routine name is required';
  static const String routineDescriptionLabel = 'Description (optional)';
  static const String routineDescriptionHint =
      'Brief focus or notes for this training session';
  static const String createRoutineButton = 'Create routine';
  static const String noBlocksYetHint =
      'Add your first workout block to start building this routine.';

  // Active Workout Session
  static const String startWorkoutButton = 'Start workout';
  static const String startShortButton = 'Start';
  static const String activeSessionBadge = 'LIVE SESSION';
  static const String elapsedTimeLabel = 'ELAPSED';
  static const String restTimerLabel = 'REST TIMER';
  static const String restFinishedLabel = 'REST COMPLETE';
  static const String skipRestButton = 'Skip';
  static const String addRest15Button = '+15s';
  static const String setsProgressSuffix = 'SETS';
  static const String completeSetTooltip = 'Mark set complete';
  static const String uncompleteSetTooltip = 'Unlock set to edit';
  static const String finishWorkoutButton = 'Finish workout';
  static const String finishDialogTitle = 'Finish workout?';
  static const String finishDialogBody =
      'Confirm to wrap up this training session and save your workout log.';
  static const String finishConfirmButton = 'Finish';
  static const String uncompletedSetsDialogTitle = 'Uncompleted sets remaining';
  static const String uncompletedSetsDialogBodySuffix =
      'unchecked set(s) remaining. Only completed sets will be saved, and any unchecked sets will be excluded. Do you still want to finish?';
  static const String finishAnywayButton = 'Finish anyway';
  static const String syncRoutineDialogTitle = 'Save changes to routine?';
  static const String syncRoutineDialogBody =
      'Do you want to permanently update this routine with only the completed sets, reps, and weights from this session? Unchecked sets will be removed.';
  static const String keepOriginalRoutineButton = 'Keep original';
  static const String updateRoutineButton = 'Update routine';
  static const String leaveSessionWarning =
      'You have an active workout session. Reloading or closing this tab will discard your unsaved progress.';
  static const String sessionNotFoundTitle = 'Workout session not found';

  // Sessions History
  static const String sessionsTitle = 'Workout Sessions';
  static const String sessionsSubtitle =
      'Review your completed training sessions and logged performance.';
  static const String sessionsCountSuffix = 'SESSIONS';
  static const String sessionsLoadError = 'Could not load sessions';
  static const String noSessionsYet = 'No completed sessions yet';
  static const String noSessionsHint =
      'Start a routine and finish it to see your training history here.';
  static const String noLoggedSetsHint = 'No completed sets logged in this session.';

  // Home Dashboard
  static const String homeGreetingPrefix = 'Welcome back';
  static const String homeSubtitle =
      'Quick access to your training library, active routines, and performance stats.';
  static const String quickAccessSectionTitle = 'Quick Access';
  static const String quickExercisesDesc = 'Browse movements & form guides';
  static const String quickRoutinesDesc = 'Build blocks & launch workouts';
  static const String quickSessionsDesc = 'Review completed training logs';
  static const String topExercisesTitle = 'Top Exercises';
  static const String topExercisesSubtitle = 'Most practiced across completed sessions';
  static const String noTopExercisesYet = 'No exercise stats yet';
  static const String noTopExercisesHint =
      'Complete your first workout session to track your most practiced movements.';
  static const String recentRoutinesTitle = 'Recent Routines';
  static const String recentRoutinesSubtitle = 'Jump straight into your latest plans';
  static const String viewAllLink = 'View all';
  static const String dashboardLoadError = 'Could not load dashboard summary';

  // Profile
  static const String profileTitle = 'Profile';
  static const String profileSubtitle =
      'Manage your account details, password, and active session.';
  static const String accountDetailsSectionTitle = 'Account Details';
  static const String saveProfileButton = 'Save changes';
  static const String profileUpdatedMessage = 'Account details updated.';
  static const String securitySectionTitle = 'Security & Session';
  static const String currentPasswordLabel = 'Current password';
  static const String currentPasswordRequired = 'Current password is required';
  static const String passwordChangedMessage = 'Password updated successfully.';
  static const String logOutButton = 'Log out';
  static const String logOutHint =
      'Sign out of this device and revoke your active refresh token.';

  // Trainer: Clients & Groups
  static const String clientsGroupsTitle = 'Clients & Groups';
  static const String clientsGroupsSubtitle =
      'Manage your athletes, organize training groups, and review assigned sessions.';
  static const String clientsTabLabel = 'Clients';
  static const String groupsTabLabel = 'Groups';
  static const String searchClientsHint = 'Search clients or groups...';
  static const String newClientButton = 'New client';
  static const String newGroupButton = 'New group';
  static const String createClientDialogTitle = 'Add client';
  static const String editClientDialogTitle = 'Edit client';
  static const String clientNameLabel = 'Client name';
  static const String clientNameRequired = 'Client name is required';
  static const String clientEmailLabel = 'Email (optional)';
  static const String clientNotesLabel = 'Notes (optional)';
  static const String createGroupDialogTitle = 'Create group';
  static const String editGroupDialogTitle = 'Edit group';
  static const String groupNameLabel = 'Group name';
  static const String groupNameRequired = 'Group name is required';
  static const String groupMembersLabel = 'Assign clients';
  static const String noClientsYet = 'No clients yet';
  static const String noClientsHint =
      'Add your first client to track personal training sessions.';
  static const String noGroupsYet = 'No groups yet';
  static const String noGroupsHint =
      'Create a group to launch TV-mode group training sessions.';
  static const String deleteClientDialogTitle = 'Delete client?';
  static const String deleteClientDialogBody =
      'This removes the client from your roster and any assigned groups.';
  static const String deleteGroupDialogTitle = 'Delete group?';
  static const String deleteGroupDialogBody =
      'This removes the group without deleting its individual clients.';
  static const String backToClients = 'Back to clients & groups';
  static const String membersLabel = 'MEMBERS';
  static const String sessionHistoryTitle = 'Session History';

  // Sessions Filters (Trainer/Admin)
  static const String filterAll = 'All';
  static const String filterPersonal = 'Personal';
  static const String filterClients = 'Clients';
  static const String filterGroups = 'Groups';
  static const String allClientsOption = 'All clients';
  static const String allGroupsOption = 'All groups';

  // Start Workout Mode Selector & Group TV Mode
  static const String chooseSessionModeTitle = 'Choose workout mode';
  static const String modeNormalTitle = 'Normal';
  static const String modeNormalDesc =
      'Track your own session with full editable sets, reps, and weights.';
  static const String modePersonalTitle = 'Personal Training';
  static const String modePersonalDesc =
      'Assign to 1 client and log their real sets, reps, and weights.';
  static const String modeGroupTitle = 'Group Training (TV Mode)';
  static const String modeGroupDesc =
      'Read-only big-screen timer & exercise display for a training group.';
  static const String selectClientLabel = 'Select client';
  static const String selectGroupLabel = 'Select group';
  static const String noClientsAvailableHint =
      'Create a client first in Clients & Groups.';
  static const String noGroupsAvailableHint =
      'Create a group first in Clients & Groups.';
  static const String launchSessionButton = 'Start session';
  static const String tvModeWorkPhase = 'WORK';
  static const String tvModeRestPhase = 'REST';
  static const String tvModeUpNext = 'UP NEXT';
  static const String tvModePlayButton = 'Play';
  static const String tvModePauseButton = 'Pause';
  static const String tvModeNextButton = 'Next';
  static const String tvModeFinishButton = 'Finish';
  static const String tvModeLastExercise = 'Final exercise — finish strong!';
}
