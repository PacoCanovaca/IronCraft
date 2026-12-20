import 'package:ironcraft/core/l10n/language_provider.dart';

abstract final class AppStrings {
  static AppLanguage _language = AppLanguage.en;

  static AppLanguage get currentLanguage => _language;
  static bool get isEs => _language == AppLanguage.es;

  static void setLanguage(AppLanguage language) {
    _language = language;
  }

  static String _t(String en, String es) => isEs ? es : en;

  static const String appTitle = 'IronCraft';
  static String get languageSelectorTooltip =>
      _t('Change language', 'Cambiar idioma');

  static String get tagline => _t(
        'Precision workout planning & execution',
        'Planificación y ejecución precisa de entrenamientos',
      );
  static String get heroHeadline => _t(
        'Train with structure.\nMeasure every rep.',
        'Entrena con estructura.\nMide cada repetición.',
      );
  static String get heroSubtitle => _t(
        'Build straight sets, supersets, and circuits with exact timing protocols across web and mobile.',
        'Crea series convencionales, superseries y circuitos con protocolos de tiempo exactos en web y móvil.',
      );
  static String get heroProtocolBadge =>
      _t('EMOM · AMRAP · TABATA · REST', 'EMOM · AMRAP · TABATA · DESCANSO');
  static const String heroMetricSample = '4 x 12 · 100 KG · 01:30';

  // Auth shared
  static String get emailLabel => _t('Email', 'Correo electrónico');
  static const String emailHint = 'you@ironcraft.app';
  static String get passwordLabel => _t('Password', 'Contraseña');
  static String get passwordHint =>
      _t('Minimum 8 characters', 'Mínimo 8 caracteres');
  static String get fullNameLabel => _t('Full name', 'Nombre completo');
  static const String fullNameHint = 'Alex Rivera';
  static String get confirmPasswordLabel =>
      _t('Confirm password', 'Confirmar contraseña');
  static String get rememberMeLabel =>
      _t('Remember me on this device', 'Recordarme en este dispositivo');
  static String get showPasswordTooltip =>
      _t('Show password', 'Mostrar contraseña');
  static String get hidePasswordTooltip =>
      _t('Hide password', 'Ocultar contraseña');

  // Login
  static String get loginTitle => _t('Welcome back', 'Bienvenido de nuevo');
  static String get loginSubtitle => _t(
        'Sign in to access your routines and training sessions.',
        'Inicia sesión para acceder a tus rutinas y entrenamientos.',
      );
  static String get loginButton => _t('Sign in', 'Iniciar sesión');
  static String get noAccountPrompt =>
      _t("Don't have an account?", '¿No tienes una cuenta?');
  static String get createAccountLink => _t('Create account', 'Crear cuenta');
  static String get forgotPasswordLink =>
      _t('Forgot password?', '¿Olvidaste tu contraseña?');

  // Forgot password
  static String get forgotPasswordTitle =>
      _t('Reset your password', 'Restablece tu contraseña');
  static String get forgotPasswordSubtitle => _t(
        'Enter the email associated with your account and we will send you a reset link.',
        'Introduce el correo asociado a tu cuenta y te enviaremos un enlace de recuperación.',
      );
  static String get sendResetLinkButton =>
      _t('Send reset link', 'Enviar enlace');
  static String get checkEmailTitle =>
      _t('Check your email', 'Revisa tu correo');
  static String get checkEmailBody => _t(
        'If an account exists for that address, we sent a link to reset your password.',
        'Si existe una cuenta con ese correo, te hemos enviado un enlace para restablecer tu contraseña.',
      );
  static String get sendAnotherLinkButton =>
      _t('Send another link', 'Enviar otro enlace');
  static String get backToSignInLink =>
      _t('Back to sign in', 'Volver a iniciar sesión');

  // Reset password
  static String get resetPasswordTitle =>
      _t('Set a new password', 'Nueva contraseña');
  static String get resetPasswordSubtitle => _t(
        'Choose a strong password for your IronCraft account.',
        'Elige una contraseña segura para tu cuenta de IronCraft.',
      );
  static String get newPasswordLabel => _t('New password', 'Nueva contraseña');
  static String get confirmNewPasswordLabel =>
      _t('Confirm new password', 'Confirmar nueva contraseña');
  static String get updatePasswordButton =>
      _t('Update password', 'Actualizar contraseña');
  static String get invalidResetLinkError => _t(
        'This password reset link is missing or invalid. Request a new one to continue.',
        'El enlace de recuperación no es válido o ha caducado. Solicita uno nuevo para continuar.',
      );
  static String get requestNewLinkButton =>
      _t('Request new link', 'Solicitar nuevo enlace');
  static String get passwordUpdatedTitle =>
      _t('Password updated', 'Contraseña actualizada');
  static String get passwordUpdatedBody => _t(
        'Your password has been changed. Sign in with your new credentials.',
        'Tu contraseña ha sido cambiada. Inicia sesión con tus nuevas credenciales.',
      );

  // Register
  static String get registerTitle => _t('Create your account', 'Crea tu cuenta');
  static String get registerSubtitle => _t(
        'Start structuring your workouts with precision.',
        'Empieza a estructurar tus entrenamientos con precisión.',
      );
  static String get registerButton => _t('Create account', 'Crear cuenta');
  static String get haveAccountPrompt =>
      _t('Already have an account?', '¿Ya tienes una cuenta?');
  static String get signInLink => _t('Sign in', 'Iniciar sesión');
  static String get accountTypeLabel => _t('Account type', 'Tipo de cuenta');
  static String get userAccountLabel => _t('User Account', 'Cuenta Usuario');
  static String get trainerAccountLabel =>
      _t('Trainer Account', 'Cuenta Entrenador');

  // Validation
  static String get emailRequired =>
      _t('Email is required', 'El correo es obligatorio');
  static String get emailInvalid => _t(
        'Enter a valid email address',
        'Introduce un correo electrónico válido',
      );
  static String get passwordRequired =>
      _t('Password is required', 'La contraseña es obligatoria');
  static String get passwordMinLength => _t(
        'Password must be at least 8 characters',
        'La contraseña debe tener al menos 8 caracteres',
      );
  static String get passwordMismatch =>
      _t('Passwords do not match', 'Las contraseñas no coinciden');
  static String get fullNameRequired =>
      _t('Full name is required', 'El nombre completo es obligatorio');

  // Home / Session
  static String get signedInAs => _t('Signed in as', 'Sesión iniciada como');
  static String get roleLabel => _t('Role', 'Rol');
  static String get signOutButton => _t('Sign out', 'Cerrar sesión');
  static String get restoringSession =>
      _t('Restoring session...', 'Restaurando sesión...');
  static String get apiStatusLabel => _t('Backend API', 'API Backend');
  static String get apiStatusOnline => _t('Online', 'En línea');
  static String get apiStatusChecking =>
      _t('Checking connection...', 'Comprobando conexión...');
  static String get apiStatusOffline => _t('Unavailable', 'No disponible');
  static String get checkApiButton => _t('Refresh status', 'Actualizar estado');
  static String get unexpectedError =>
      _t('Unexpected network error', 'Error de red inesperado');

  // Navigation
  static String get navHome => _t('Home', 'Inicio');
  static String get navExercises => _t('Exercises', 'Ejercicios');
  static String get navRoutines => _t('Routines', 'Rutinas');
  static String get navSessions => _t('Sessions', 'Sesiones');
  static String get navClients => _t('Clients', 'Clientes');
  static String get navProfile => _t('Profile', 'Perfil');
  static String get openMenuTooltip =>
      _t('Toggle navigation menu', 'Abrir o cerrar menú');

  // Exercise Catalog
  static String get catalogTitle =>
      _t('Exercise Library', 'Catálogo de Ejercicios');
  static String get catalogSubtitle => _t(
        'Explore global movements by muscle group, equipment, and specificity.',
        'Explora ejercicios por grupo muscular, equipamiento y tipo de movimiento.',
      );
  static String get searchExercisesHint => _t(
        'Search by name, muscle, or equipment...',
        'Buscar por nombre, músculo o equipamiento...',
      );
  static String get filtersButton => _t('Filters', 'Filtros');
  static String get filterExerciseType =>
      _t('Exercise type', 'Tipo de ejercicio');
  static String get filterMuscleGroup => _t('Muscle group', 'Grupo muscular');
  static String get filterEquipment => _t('Equipment', 'Equipamiento');
  static String get clearFilters => _t('Clear filters', 'Limpiar filtros');
  static String get retryButton => _t('Try again', 'Reintentar');
  static String get catalogLoadError =>
      _t('Could not load exercises', 'No se pudieron cargar los ejercicios');
  static String get noExercisesFound => _t(
        'No exercises match your filters',
        'Ningún ejercicio coincide con tus filtros',
      );
  static String get exercisesCountSuffix => _t('EXERCISES', 'EJERCICIOS');

  // Exercise Detail
  static String get backToCatalog =>
      _t('Back to library', 'Volver al catálogo');
  static String get primaryMuscleLabel =>
      _t('Primary Muscle', 'Músculo principal');
  static String get equipmentLabel => _t('Equipment', 'Equipamiento');
  static String get movementTypeLabel =>
      _t('Movement Type', 'Tipo de movimiento');
  static String get overviewLabel =>
      _t('Execution Overview', 'Guía de ejecución');
  static String get noDescriptionAvailable => _t(
        'Follow controlled concentric and eccentric form throughout the full range of motion.',
        'Mantén una técnica controlada en la fase concéntrica y excéntrica durante todo el recorrido.',
      );
  static String get exerciseNotFoundTitle =>
      _t('Exercise not found', 'Ejercicio no encontrado');
  static String get exerciseNotFoundBody => _t(
        'The requested movement could not be located in the global library.',
        'No se pudo encontrar el ejercicio solicitado en el catálogo global.',
      );

  // Routines
  static String get routinesTitle => _t('My Routines', 'Mis Rutinas');
  static String get routinesSubtitle => _t(
        'Manage your structured workouts, blocks, and training protocols.',
        'Gestiona tus rutinas estructuradas, bloques y protocolos de tiempo.',
      );
  static String get routinesCountSuffix => _t('ROUTINES', 'RUTINAS');
  static String get routinesLoadError =>
      _t('Could not load routines', 'No se pudieron cargar las rutinas');
  static String get noRoutinesYet => _t('No routines yet', 'Aún no hay rutinas');
  static String get noRoutinesHint => _t(
        'Your saved training routines will appear here.',
        'Tus rutinas de entrenamiento guardadas aparecerán aquí.',
      );
  static String get deleteRoutineTooltip =>
      _t('Delete routine', 'Eliminar rutina');
  static String get deleteRoutineDialogTitle =>
      _t('Delete routine?', '¿Eliminar rutina?');
  static String get deleteRoutineDialogBody => _t(
        'This will permanently remove the routine and all of its workout blocks.',
        'Esto eliminará permanentemente la rutina y todos sus bloques de entrenamiento.',
      );
  static String get cancelButton => _t('Cancel', 'Cancelar');
  static String get deleteButton => _t('Delete', 'Eliminar');
  static String get blocksLabel => _t('BLOCKS', 'BLOQUES');
  static String get exercisesLabel => _t('EXERCISES', 'EJERCICIOS');

  // Routine Detail
  static String get backToRoutines => _t('Back to routines', 'Volver a rutinas');
  static String get setColumnLabel => _t('SET', 'SERIE');
  static String get repsColumnLabel => _t('REPS', 'REPS');
  static String get weightColumnLabel => _t('WEIGHT (KG)', 'PESO (KG)');
  static String get addSetButton => _t('Add set', 'Añadir serie');
  static String get saveChangesButton => _t('Save', 'Guardar');
  static String get savedFeedback => _t('Saved', 'Guardado');
  static String get removeExerciseTooltip =>
      _t('Remove exercise', 'Quitar ejercicio');
  static String get addExerciseButton => _t('Add exercise', 'Añadir ejercicio');
  static String get addExerciseDialogTitle =>
      _t('Add exercise to block', 'Añadir ejercicio al bloque');
  static String get emptyBlockHint => _t(
        'No exercises in this block yet.',
        'Aún no hay ejercicios en este bloque.',
      );
  static String get routineNotFoundTitle =>
      _t('Routine not found', 'Rutina no encontrada');
  static String get addBlockButton => _t('Add block', 'Añadir bloque');
  static String get addBlockDialogTitle =>
      _t('Add workout block', 'Añadir bloque de entrenamiento');
  static String get editBlockDialogTitle =>
      _t('Edit workout block', 'Editar bloque de entrenamiento');
  static String get editBlockTooltip => _t('Edit block', 'Editar bloque');
  static String get editRoutineTooltip => _t('Edit routine', 'Editar rutina');
  static String get editRoutineDialogTitle =>
      _t('Edit routine details', 'Editar detalles de la rutina');
  static String get blockNameLabel =>
      _t('Block name (optional)', 'Nombre del bloque (opcional)');
  static String get blockNameHint =>
      _t('e.g. Primary Strength', 'ej. Fuerza principal');
  static String get groupingTypeLabel =>
      _t('Grouping type', 'Tipo de agrupación');
  static String get timingProtocolLabel =>
      _t('Timing protocol', 'Protocolo de tiempo');
  static String get restSecondsLabel => _t('Rest (sec)', 'Descanso (seg)');
  static String get intervalSecondsLabel =>
      _t('Interval (sec)', 'Intervalo (seg)');
  static String get totalMinutesLabel => _t('Total (min)', 'Total (min)');
  static String get durationSecondsLabel =>
      _t('Duration (sec)', 'Duración (seg)');
  static String get workSecondsLabel => _t('Work (sec)', 'Trabajo (seg)');
  static String get roundsLabel => _t('Rounds', 'Rondas');
  static String get timeCapSecondsLabel =>
      _t('Time cap (sec)', 'Tiempo límite (seg)');
  static String get removeBlockTooltip =>
      _t('Remove block', 'Eliminar bloque');
  static String get setsAssignedSuffix =>
      _t('SETS ASSIGNED', 'SERIES ASIGNADAS');
  static String get blockSetLimitReachedHint => _t(
        'All sets for this protocol are assigned. Reduce sets on another exercise to add more.',
        'Todas las series de este protocolo están asignadas. Reduce series en otro ejercicio para añadir más.',
      );

  // Create Routine
  static String get newRoutineButton => _t('New routine', 'Nueva rutina');
  static String get createRoutineTitle => _t('Create Routine', 'Crear Rutina');
  static String get createRoutineSubtitle => _t(
        'Name your workout, configure blocks, and add exercises.',
        'Pon nombre a tu entrenamiento, configura bloques y añade ejercicios.',
      );
  static String get routineNameLabel =>
      _t('Routine name', 'Nombre de la rutina');
  static String get routineNameHint =>
      _t('e.g. Push Day Hypertrophy', 'ej. Empuje Hipertrofia');
  static String get routineNameRequired =>
      _t('Routine name is required', 'El nombre de la rutina es obligatorio');
  static String get routineDescriptionLabel =>
      _t('Description (optional)', 'Descripción (opcional)');
  static String get routineDescriptionHint => _t(
        'Brief focus or notes for this training session',
        'Enfoque breve o notas para este entrenamiento',
      );
  static String get createRoutineButton => _t('Create routine', 'Crear rutina');
  static String get noBlocksYetHint => _t(
        'Add your first workout block to start building this routine.',
        'Añade tu primer bloque para empezar a construir esta rutina.',
      );

  // Active Workout Session
  static String get startWorkoutButton =>
      _t('Start workout', 'Iniciar entrenamiento');
  static String get startShortButton => _t('Start', 'Iniciar');
  static String get activeSessionBadge => _t('LIVE SESSION', 'EN VIVO');
  static String get elapsedTimeLabel => _t('ELAPSED', 'TIEMPO');
  static String get restTimerLabel => _t('REST TIMER', 'DESCANSO');
  static String get restFinishedLabel =>
      _t('REST COMPLETE', 'DESCANSO COMPLETADO');
  static String get skipRestButton => _t('Skip', 'Saltar');
  static const String addRest15Button = '+15s';
  static String get setsProgressSuffix => _t('SETS', 'SERIES');
  static String get completeSetTooltip =>
      _t('Mark set complete', 'Marcar serie completada');
  static String get uncompleteSetTooltip =>
      _t('Unlock set to edit', 'Desbloquear serie para editar');
  static String get finishWorkoutButton =>
      _t('Finish workout', 'Finalizar entrenamiento');
  static String get finishDialogTitle =>
      _t('Finish workout?', '¿Finalizar entrenamiento?');
  static String get finishDialogBody => _t(
        'Confirm to wrap up this training session and save your workout log.',
        'Confirma para terminar esta sesión y guardar tu registro de entrenamiento.',
      );
  static String get finishConfirmButton => _t('Finish', 'Finalizar');
  static String get uncompletedSetsDialogTitle =>
      _t('Uncompleted sets remaining', 'Quedan series sin completar');
  static String get uncompletedSetsDialogBodySuffix => _t(
        'unchecked set(s) remaining. Only completed sets will be saved, and any unchecked sets will be excluded. Do you still want to finish?',
        'serie(s) sin marcar. Solo se guardarán las series completadas y las no marcadas se excluirán. ¿Quieres finalizar igualmente?',
      );
  static String get finishAnywayButton =>
      _t('Finish anyway', 'Finalizar igual');
  static String get syncRoutineDialogTitle =>
      _t('Save changes to routine?', '¿Guardar cambios en la rutina?');
  static String get syncRoutineDialogBody => _t(
        'Do you want to permanently update this routine with only the completed sets, reps, and weights from this session? Unchecked sets will be removed.',
        '¿Quieres actualizar permanentemente esta rutina solo con las series, repeticiones y pesos completados? Las series sin marcar se eliminarán.',
      );
  static String get keepOriginalRoutineButton =>
      _t('Keep original', 'Mantener original');
  static String get updateRoutineButton =>
      _t('Update routine', 'Actualizar rutina');
  static String get leaveSessionWarning => _t(
        'You have an active workout session. Reloading or closing this tab will discard your unsaved progress.',
        'Tienes un entrenamiento en curso. Recargar o cerrar esta pestaña descartará el progreso no guardado.',
      );
  static String get sessionNotFoundTitle =>
      _t('Workout session not found', 'Sesión no encontrada');

  // Sessions History
  static String get sessionsTitle =>
      _t('Workout Sessions', 'Sesiones de Entrenamiento');
  static String get sessionsSubtitle => _t(
        'Review your completed training sessions and logged performance.',
        'Revisa tus sesiones completadas y tu rendimiento registrado.',
      );
  static String get sessionsCountSuffix => _t('SESSIONS', 'SESIONES');
  static String get sessionsLoadError =>
      _t('Could not load sessions', 'No se pudieron cargar las sesiones');
  static String get noSessionsYet =>
      _t('No completed sessions yet', 'Aún no hay sesiones completadas');
  static String get noSessionsHint => _t(
        'Start a routine and finish it to see your training history here.',
        'Inicia una rutina y finalízala para ver aquí tu historial.',
      );
  static String get noLoggedSetsHint => _t(
        'No completed sets logged in this session.',
        'No se registraron series completadas en esta sesión.',
      );

  // Home Dashboard
  static String get homeGreetingPrefix => _t('Welcome back', 'Hola de nuevo');
  static String get homeSubtitle => _t(
        'Quick access to your training library, active routines, and performance stats.',
        'Acceso rápido a tu biblioteca de ejercicios, rutinas y estadísticas.',
      );
  static String get quickAccessSectionTitle =>
      _t('Quick Access', 'Acceso rápido');
  static String get quickExercisesDesc => _t(
        'Browse movements & form guides',
        'Explora ejercicios y guías visuales',
      );
  static String get quickRoutinesDesc => _t(
        'Build blocks & launch workouts',
        'Crea bloques e inicia entrenamientos',
      );
  static String get quickSessionsDesc => _t(
        'Review completed training logs',
        'Consulta tus sesiones completadas',
      );
  static String get topExercisesTitle =>
      _t('Top Exercises', 'Ejercicios más practicados');
  static String get topExercisesSubtitle => _t(
        'Most practiced across completed sessions',
        'Más realizados en tus sesiones completadas',
      );
  static String get noTopExercisesYet =>
      _t('No exercise stats yet', 'Aún no hay estadísticas');
  static String get noTopExercisesHint => _t(
        'Complete your first workout session to track your most practiced movements.',
        'Completa tu primera sesión para ver tus ejercicios más practicados.',
      );
  static String get recentRoutinesTitle =>
      _t('Recent Routines', 'Rutinas recientes');
  static String get recentRoutinesSubtitle => _t(
        'Jump straight into your latest plans',
        'Empieza directamente tus últimos planes',
      );
  static String get viewAllLink => _t('View all', 'Ver todas');
  static String get dashboardLoadError => _t(
        'Could not load dashboard summary',
        'No se pudo cargar el resumen de inicio',
      );

  // Profile
  static String get profileTitle => _t('Profile', 'Perfil');
  static String get profileSubtitle => _t(
        'Manage your account details, password, and active session.',
        'Gestiona los datos de tu cuenta, contraseña y sesión activa.',
      );
  static String get accountDetailsSectionTitle =>
      _t('Account Details', 'Datos de la cuenta');
  static String get saveProfileButton => _t('Save changes', 'Guardar cambios');
  static String get profileUpdatedMessage =>
      _t('Account details updated.', 'Datos de la cuenta actualizados.');
  static String get securitySectionTitle =>
      _t('Security & Session', 'Seguridad y sesión');
  static String get currentPasswordLabel =>
      _t('Current password', 'Contraseña actual');
  static String get currentPasswordRequired => _t(
        'Current password is required',
        'La contraseña actual es obligatoria',
      );
  static String get passwordChangedMessage => _t(
        'Password updated successfully.',
        'Contraseña actualizada correctamente.',
      );
  static String get logOutButton => _t('Log out', 'Cerrar sesión');
  static String get logOutHint => _t(
        'Sign out of this device and revoke your active refresh token.',
        'Cierra sesión en este dispositivo y revoca tu token de actualización activo.',
      );

  // Trainer: Clients & Groups
  static String get clientsGroupsTitle =>
      _t('Clients & Groups', 'Clientes y Grupos');
  static String get clientsGroupsSubtitle => _t(
        'Manage your athletes, organize training groups, and review assigned sessions.',
        'Gestiona tus clientes, organiza grupos y revisa sesiones asignadas.',
      );
  static String get clientsTabLabel => _t('Clients', 'Clientes');
  static String get groupsTabLabel => _t('Groups', 'Grupos');
  static String get searchClientsHint => _t(
        'Search clients or groups...',
        'Buscar clientes o grupos...',
      );
  static String get newClientButton => _t('New client', 'Nuevo cliente');
  static String get newGroupButton => _t('New group', 'Nuevo grupo');
  static String get createClientDialogTitle =>
      _t('Add client', 'Añadir cliente');
  static String get editClientDialogTitle =>
      _t('Edit client', 'Editar cliente');
  static String get clientNameLabel =>
      _t('Client name', 'Nombre del cliente');
  static String get clientNameRequired =>
      _t('Client name is required', 'El nombre del cliente es obligatorio');
  static String get clientEmailLabel =>
      _t('Email (optional)', 'Correo electrónico (opcional)');
  static String get clientNotesLabel =>
      _t('Notes (optional)', 'Notas (opcional)');
  static String get createGroupDialogTitle =>
      _t('Create group', 'Crear grupo');
  static String get editGroupDialogTitle => _t('Edit group', 'Editar grupo');
  static String get groupNameLabel => _t('Group name', 'Nombre del grupo');
  static String get groupNameRequired =>
      _t('Group name is required', 'El nombre del grupo es obligatorio');
  static String get groupMembersLabel =>
      _t('Assign clients', 'Asignar clientes');
  static String get noClientsYet => _t('No clients yet', 'Aún no hay clientes');
  static String get noClientsHint => _t(
        'Add your first client to track personal training sessions.',
        'Añade tu primer cliente para registrar sesiones personales.',
      );
  static String get noGroupsYet => _t('No groups yet', 'Aún no hay grupos');
  static String get noGroupsHint => _t(
        'Create a group to launch TV-mode group training sessions.',
        'Crea un grupo para lanzar sesiones grupales en modo TV.',
      );
  static String get deleteClientDialogTitle =>
      _t('Delete client?', '¿Eliminar cliente?');
  static String get deleteClientDialogBody => _t(
        'This removes the client from your roster and any assigned groups.',
        'Esto elimina al cliente de tu lista y de cualquier grupo asignado.',
      );
  static String get deleteGroupDialogTitle =>
      _t('Delete group?', '¿Eliminar grupo?');
  static String get deleteGroupDialogBody => _t(
        'This removes the group without deleting its individual clients.',
        'Esto elimina el grupo sin borrar a sus clientes individuales.',
      );
  static String get backToClients =>
      _t('Back to clients & groups', 'Volver a clientes y grupos');
  static String get membersLabel => _t('MEMBERS', 'MIEMBROS');
  static String get sessionHistoryTitle =>
      _t('Session History', 'Historial de sesiones');

  // Sessions Filters (Trainer/Admin)
  static String get filterAll => _t('All', 'Todas');
  static String get filterPersonal => _t('Personal', 'Personales');
  static String get filterClients => _t('Clients', 'Clientes');
  static String get filterGroups => _t('Groups', 'Grupos');
  static String get allClientsOption =>
      _t('All clients', 'Todos los clientes');
  static String get allGroupsOption => _t('All groups', 'Todos los grupos');

  // Start Workout Mode Selector & Group TV Mode
  static String get chooseSessionModeTitle =>
      _t('Choose workout mode', 'Elige modo de entrenamiento');
  static String get modeNormalTitle => _t('Normal', 'Normal');
  static String get modeNormalDesc => _t(
        'Track your own session with full editable sets, reps, and weights.',
        'Registra tu propia sesión editando series, repeticiones y pesos.',
      );
  static String get modePersonalTitle =>
      _t('Personal Training', 'Entrenamiento personal');
  static String get modePersonalDesc => _t(
        'Assign to 1 client and log their real sets, reps, and weights.',
        'Asigna a 1 cliente y registra sus series, repeticiones y pesos reales.',
      );
  static String get modeGroupTitle =>
      _t('Group Training (TV Mode)', 'Entrenamiento grupal (Modo TV)');
  static String get modeGroupDesc => _t(
        'Read-only big-screen timer & exercise display for a training group.',
        'Vista de pantalla grande solo lectura con temporizador y ejercicio para un grupo.',
      );
  static String get selectClientLabel =>
      _t('Select client', 'Seleccionar cliente');
  static String get selectGroupLabel =>
      _t('Select group', 'Seleccionar grupo');
  static String get noClientsAvailableHint => _t(
        'Create a client first in Clients & Groups.',
        'Crea primero un cliente en Clientes y Grupos.',
      );
  static String get noGroupsAvailableHint => _t(
        'Create a group first in Clients & Groups.',
        'Crea primero un grupo en Clientes y Grupos.',
      );
  static String get launchSessionButton =>
      _t('Start session', 'Iniciar sesión');
  static String get tvModeWorkPhase => _t('WORK', 'TRABAJO');
  static String get tvModeRestPhase => _t('REST', 'DESCANSO');
  static String get tvModeUpNext => _t('UP NEXT', 'SIGUIENTE');
  static String get tvModePlayButton => _t('Play', 'Reanudar');
  static String get tvModePauseButton => _t('Pause', 'Pausar');
  static String get tvModeNextButton => _t('Next', 'Siguiente');
  static String get tvModeFinishButton => _t('Finish', 'Finalizar');
  static String get tvModeLastExercise => _t(
        'Final exercise — finish strong!',
        'Último ejercicio — ¡termina fuerte!',
      );
  static String get cancelWorkoutButton =>
      _t('Cancel workout', 'Cancelar entrenamiento');
  static String get cancelWorkoutDialogTitle =>
      _t('Cancel workout?', '¿Cancelar entrenamiento?');
  static String get cancelWorkoutDialogBody => _t(
        'Your progress in this session will be discarded and not saved.',
        'El progreso de esta sesión se descartará y no se guardará.',
      );
  static String get keepTrainingButton =>
      _t('Keep training', 'Seguir entrenando');
  static String get discardSessionButton =>
      _t('Discard session', 'Descartar sesión');

  // Domain enum labels
  static String muscleGroup(String raw) {
    final key = raw.toLowerCase();
    if (!isEs) return _titleCase(raw);
    return switch (key) {
      'chest' => 'Pecho',
      'back' => 'Espalda',
      'shoulders' => 'Hombros',
      'biceps' => 'Bíceps',
      'triceps' => 'Tríceps',
      'forearms' => 'Antebrazos',
      'quads' || 'quadriceps' => 'Cuádriceps',
      'hamstrings' => 'Isquiotibiales',
      'glutes' => 'Glúteos',
      'calves' => 'Gemelos',
      'legs' => 'Piernas',
      'core' || 'abs' => 'Core',
      'full_body' => 'Cuerpo completo',
      _ => _titleCase(raw),
    };
  }

  static String equipment(String raw) {
    final key = raw.toLowerCase();
    if (!isEs) return _titleCase(raw);
    return switch (key) {
      'barbell' => 'Barra',
      'dumbbell' || 'dumbbells' => 'Mancuernas',
      'kettlebell' => 'Kettlebell',
      'cable' => 'Polea',
      'machine' => 'Máquina',
      'bodyweight' => 'Peso corporal',
      'pull_up_bar' => 'Barra dominadas',
      'resistance_band' => 'Banda elástica',
      'bench' => 'Banco',
      'ez_bar' => 'Barra Z',
      _ => _titleCase(raw),
    };
  }

  static String exerciseType(String raw) {
    final key = raw.toLowerCase();
    if (!isEs) return _titleCase(raw);
    return switch (key) {
      'compound' => 'Compuesto',
      'isolation' => 'Aislamiento',
      'cardio' => 'Cardio',
      'plyometric' => 'Pliométrico',
      _ => _titleCase(raw),
    };
  }

  static String groupingType(String raw) {
    final key = raw.toLowerCase();
    if (!isEs) return _titleCase(raw);
    return switch (key) {
      'straight_set' => 'Serie convencional',
      'superset' => 'Superserie',
      'circuit' => 'Circuito',
      _ => _titleCase(raw),
    };
  }

  static String exerciseName(String slug, String fallbackName) {
    if (!isEs) return fallbackName;
    return switch (slug.toLowerCase()) {
      'barbell-back-squat' => 'Sentadilla con barra',
      'conventional-deadlift' => 'Peso muerto convencional',
      'barbell-bench-press' => 'Press de banca con barra',
      'pull-up' => 'Dominadas',
      'standing-overhead-press' => 'Press militar con barra',
      'bent-over-barbell-row' => 'Remo con barra',
      'bulgarian-split-squat' => 'Sentadilla búlgara',
      'romanian-deadlift' => 'Peso muerto rumano',
      'parallel-bar-dips' => 'Fondos en paralelas',
      'kettlebell-swing' => 'Swing con kettlebell',
      'barbell-bicep-curl' => 'Curl de bíceps con barra',
      'leg-extension' => 'Extensión de cuádriceps',
      'seated-leg-curl' => 'Curl femoral sentado',
      'dumbbell-lateral-raise' => 'Elevaciones laterales con mancuernas',
      'cable-tricep-pushdown' => 'Extensión de tríceps en polea',
      'cable-chest-fly' => 'Cruces en polea',
      'standing-calf-raise' => 'Elevación de gemelos de pie',
      'cable-face-pull' => 'Face pull en polea',
      'hanging-leg-raise' => 'Elevación de piernas colgado',
      'dumbbell-hammer-curl' => 'Curl martillo con mancuernas',
      _ => fallbackName,
    };
  }

  static String? exerciseDescription(String slug, String? fallback) {
    if (!isEs) return fallback;
    return switch (slug.toLowerCase()) {
      'barbell-back-squat' =>
        'Ejercicio compuesto fundamental de tren inferior enfocado en cuádriceps, glúteos y estabilidad del core.',
      'conventional-deadlift' =>
        'Bisagra de cadera completa de cadena posterior levantando la barra desde el suelo hasta el bloqueo.',
      'barbell-bench-press' =>
        'Movimiento compuesto de empuje horizontal para pectoral, deltoides anterior y tríceps.',
      'pull-up' =>
        'Tracción vertical con peso corporal que desarrolla la amplitud dorsal, espalda alta y agarre.',
      'standing-overhead-press' =>
        'Empuje vertical estricto con barra que fortalece hombros, tríceps y estabilidad del tronco.',
      'bent-over-barbell-row' =>
        'Tracción horizontal que trabaja espalda media, dorsales, deltoides posterior y bíceps.',
      'bulgarian-split-squat' =>
        'Sentadilla unilateral con mancuernas y pie trasero elevado para hipertrofia de cuádriceps y glúteos.',
      'romanian-deadlift' =>
        'Variante de bisagra de cadera que prioriza el estiramiento excéntrico de isquiotibiales y extensión de glúteos.',
      'parallel-bar-dips' =>
        'Ejercicio compuesto de empuje con peso corporal enfocado en pectoral inferior, hombros anteriores y tríceps.',
      'kettlebell-swing' =>
        'Movimiento explosivo de bisagra de cadera para acondicionamiento que activa glúteos, isquiotibiales y core.',
      'barbell-bicep-curl' =>
        'Ejercicio clásico de aislamiento de flexión de codo para trabajar ambas cabezas del bíceps.',
      'leg-extension' =>
        'Extensión de rodilla en máquina que aísla los cuádriceps con contracción completa.',
      'seated-leg-curl' =>
        'Flexión de rodilla en máquina que aísla los isquiotibiales desde una posición estirada.',
      'dumbbell-lateral-raise' =>
        'Ejercicio de aislamiento de abducción de hombro centrado en el deltoides lateral.',
      'cable-tricep-pushdown' =>
        'Extensión de codo en polea con tensión constante enfocada en los tríceps.',
      'cable-chest-fly' =>
        'Aducción horizontal en polea que mantiene tensión máxima en todo el recorrido del pectoral.',
      'standing-calf-raise' =>
        'Flexión plantar de pie enfocada en el gemelo con estiramiento completo en la parte baja.',
      'cable-face-pull' =>
        'Tracción con rotación externa en polea para deltoides posterior, romboides y salud del manguito rotador.',
      'hanging-leg-raise' =>
        'Flexión de tronco colgado de barra para fortalecer el abdomen inferior y el control de cadera.',
      'dumbbell-hammer-curl' =>
        'Curl con agarre neutro que aísla el braquial, braquiorradial y la cabeza larga del bíceps.',
      _ => fallback,
    };
  }

  static String timingProtocol(String raw) {
    return switch (raw.toLowerCase()) {
      'emom' => 'EMOM',
      'amrap' => 'AMRAP',
      'tabata' => 'Tabata',
      'for_time' => isEs ? 'Por tiempo' : 'For Time',
      'fixed_rest' => isEs ? 'Descanso fijo' : 'Fixed Rest',
      _ => _titleCase(raw),
    };
  }

  static String _titleCase(String raw) {
    return raw
        .split('_')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
  }
}
