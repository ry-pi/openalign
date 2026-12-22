import Foundation

/// Strings taken from AlignTrack's English and Spanish catalogs.
/// The product name on the home screen is OpenAlign.
struct Copy {
    var language: String

    func text(_ key: Key) -> String {
        let table = language == "es" ? Copy.spanish : Copy.english
        return table[key] ?? Copy.english[key] ?? key.rawValue
    }

    func format(_ key: Key, _ pairs: [String: String]) -> String {
        var value = text(key)
        for (name, replacement) in pairs {
            value = value.replacingOccurrences(of: "{\(name)}", with: replacement)
        }
        return value
    }

    enum Key: String, CaseIterable {
        case home
        case history
        case tray
        case settings
        case welcome
        case initialConfiguration
        case trayQuestion
        case dateQuestion
        case wearingQuestion
        case wearingYes
        case wearingNo
        case outTimeQuestion
        case backfillInfo
        case startTracking
        case hrs
        case mins
        case wornToday
        case goalRemaining
        case outToday
        case outBudgetLeft
        case done
        case left
        case over
        case wearing
        case out
        case currentSession
        case timeOut
        case takeOut
        case putIn
        case historyTitle
        case historySubtitle
        case average
        case status
        case safe
        case lowWear
        case reportSafe
        case reportLow
        case minSafe
        case goal
        case logs
        case worn
        case noTransitions
        case today
        case yesterday
        case dayDetail
        case totalWear
        case sessions
        case addSession
        case wornDuration
        case stillWearing
        case putInTime
        case tookOutTime
        case deleteConfirm
        case back
        case trayTitle
        case traySubtitle
        case activeAligner
        case trayNumber
        case expectedEnd
        case started
        case ends
        case progress
        case edit
        case save
        case cancel
        case previousTrays
        case addNextTray
        case noPrevious
        case editingActive
        case timeRemaining
        case dayLeft
        case daysLeft
        case settingsTitle
        case settingsSubtitle
        case goalTracking
        case preferences
        case dailyGoal
        case reminder
        case reminderSuffix
        case reminderOff
        case clock
        case language
        case appearance
        case light
        case dark
        case system
        case data
        case exportData
        case importData
        case notifications
        case danger
        case reset
        case resetSub
        case resetBtn
        case resetConfirm
        case debug
        case importSuccess
        case importError
        case undo
        case actionRecorded
        case hours20
        case hours21
        case hours22
        case hours22Short
        case hours23
        case minutes
        case uiStyle
        case uiOpenAlign
        case uiModern
        case oled
        case calendar
        case noTray
        case switchDay
        case projected
        case viewSessions
        case editTray
        case delete
        case month
        case gap
        case wearLogged
        case copyReport
        case copied
        case runningChecks
    }

    static let english: [Key: String] = [
        .home: "Home",
        .history: "History",
        .tray: "Tray",
        .settings: "Settings",
        .welcome: "Welcome to OpenAlign",
        .initialConfiguration: "Initial Configuration",
        .trayQuestion: "What tray are you currently on?",
        .dateQuestion: "When did you start this tray?",
        .wearingQuestion: "Are you wearing your aligners right now?",
        .wearingYes: "Yes, Wearing",
        .wearingNo: "No, Out",
        .outTimeQuestion: "For how long have you NOT been wearing them today?",
        .backfillInfo: "We will backfill previous days in your history with exactly 22 hours of wear time. This ensures your compliance statistics and tracking history are immediately accurate!",
        .startTracking: "Start Tracking",
        .hrs: "hrs",
        .mins: "mins",
        .wornToday: "Worn Today",
        .goalRemaining: "Goal Remaining",
        .outToday: "Out Today",
        .outBudgetLeft: "Out Budget Left",
        .done: "Done! 🎉",
        .left: "left",
        .over: "over",
        .wearing: "Wearing",
        .out: "Out",
        .currentSession: "Current Session",
        .timeOut: "Time out of mouth",
        .takeOut: "Take them out",
        .putIn: "Put them in",
        .historyTitle: "History & Analytics",
        .historySubtitle: "Monitor your compliance statistics and daily metrics.",
        .average: "7-Day Average",
        .status: "Status",
        .safe: "Safe",
        .lowWear: "Low Wear",
        .reportSafe: "Your average is above the minimal safe wearing time of 20 hours/day.",
        .reportLow: "Your average is below the minimal safe wearing time of 20 hours/day.",
        .minSafe: "Min Safe (20h)",
        .goal: "Goal",
        .logs: "Compliance Logs",
        .worn: "worn",
        .noTransitions: "No transitions recorded",
        .today: "Today",
        .yesterday: "Yesterday",
        .dayDetail: "Daily Timeline",
        .totalWear: "Total Wear Time",
        .sessions: "Sessions",
        .addSession: "Add Session",
        .wornDuration: "Worn",
        .stillWearing: "Still wearing",
        .putInTime: "Put In",
        .tookOutTime: "Took Out",
        .deleteConfirm: "Are you sure you want to delete this session?",
        .back: "Back",
        .trayTitle: "Aligner Tray Tracker",
        .traySubtitle: "Track your current tray progress and switch schedule.",
        .activeAligner: "Active Aligner",
        .trayNumber: "Tray",
        .expectedEnd: "Expected End Date",
        .started: "Started",
        .ends: "Ends",
        .progress: "Progress",
        .edit: "Edit",
        .save: "Save",
        .cancel: "Cancel",
        .previousTrays: "Previous Trays",
        .addNextTray: "Add Next Tray",
        .noPrevious: "No previous trays recorded",
        .editingActive: "Editing Active Aligner",
        .timeRemaining: "Time Remaining",
        .dayLeft: "day left",
        .daysLeft: "days left",
        .settingsTitle: "Settings",
        .settingsSubtitle: "Adjust preferences, manage data backups, and notifications.",
        .goalTracking: "Goal & Tracking",
        .preferences: "Preferences",
        .dailyGoal: "Daily Wear Goal",
        .reminder: "Wear Reminder Interval",
        .reminderSuffix: "notify after {m} minutes",
        .reminderOff: "Off",
        .clock: "24-Hour Clock",
        .language: "Language",
        .appearance: "Appearance",
        .light: "Light",
        .dark: "Dark",
        .system: "System",
        .data: "Data Management",
        .exportData: "Export Data",
        .importData: "Import Data",
        .notifications: "Notifications",
        .danger: "Danger Zone",
        .reset: "Reset All Data",
        .resetSub: "This action is permanent and cannot be undone. All histories and configurations will be cleared.",
        .resetBtn: "Reset",
        .resetConfirm: "Are you absolutely sure you want to reset all data?",
        .debug: "Debug",
        .importSuccess: "Data imported successfully",
        .importError: "Invalid backup file",
        .undo: "Undo",
        .actionRecorded: "Action recorded",
        .hours20: "20 hours",
        .hours21: "21 hours",
        .hours22: "22 hours (Recommended)",
        .hours22Short: "22 hours",
        .hours23: "23 hours",
        .minutes: "minutes",
        .uiStyle: "Interface",
        .uiOpenAlign: "OpenAlign",
        .uiModern: "Modern",
        .oled: "OLED",
        .calendar: "Tray Calendar",
        .noTray: "No tray",
        .switchDay: "Tray switch",
        .projected: "Projected",
        .viewSessions: "View sessions",
        .editTray: "Edit tray",
        .delete: "Delete",
        .month: "Month",
        .gap: "No tray this day",
        .wearLogged: "Wear logged",
        .copyReport: "Copy Report",
        .copied: "Copied",
        .runningChecks: "Running checks…"
    ]

    static let spanish: [Key: String] = [
        .home: "Inicio",
        .history: "Historial",
        .tray: "Alineador",
        .settings: "Ajustes",
        .welcome: "Bienvenido a OpenAlign",
        .initialConfiguration: "Configuración Inicial",
        .trayQuestion: "¿En qué alineador estás actualmente?",
        .dateQuestion: "¿Cuándo empezaste este alineador?",
        .wearingQuestion: "¿Tienes puestos tus alineadores ahora mismo?",
        .wearingYes: "Sí, Puestas",
        .wearingNo: "No, Fuera",
        .outTimeQuestion: "¿Por cuánto tiempo NO las has usado hoy?",
        .backfillInfo: "Llenaremos los días anteriores en tu historial con exactamente 22 horas de uso. ¡Esto asegura que tus estadísticas e historial de registro sean correctos de inmediato!",
        .startTracking: "Comenzar a Registrar",
        .hrs: "hrs",
        .mins: "mins",
        .wornToday: "Uso Hoy",
        .goalRemaining: "Meta Restante",
        .outToday: "Fuera Hoy",
        .outBudgetLeft: "Límite Fuera Restante",
        .done: "¡Listo! 🎉",
        .left: "restante",
        .over: "de más",
        .wearing: "Puestas",
        .out: "Fuera",
        .currentSession: "Sesión Actual",
        .timeOut: "Tiempo fuera de boca",
        .takeOut: "Quitar alineadores",
        .putIn: "Poner alineadores",
        .historyTitle: "Historial y Análisis",
        .historySubtitle: "Supervisa tus estadísticas de cumplimiento y métricas diarias.",
        .average: "Promedio de 7 Días",
        .status: "Estado",
        .safe: "Seguro",
        .lowWear: "Uso Bajo",
        .reportSafe: "Tu promedio está por encima del tiempo de uso mínimo seguro de 20 horas/día.",
        .reportLow: "Tu promedio está por debajo del tiempo de uso mínimo seguro de 20 horas/día.",
        .minSafe: "Mín. Seguro (20h)",
        .goal: "Meta",
        .logs: "Registros de Cumplimiento",
        .worn: "usado",
        .noTransitions: "Sin registros grabados",
        .today: "Hoy",
        .yesterday: "Ayer",
        .dayDetail: "Línea de Tiempo Diaria",
        .totalWear: "Tiempo Total de Uso",
        .sessions: "Sesiones",
        .addSession: "Agregar Sesión",
        .wornDuration: "Uso",
        .stillWearing: "Aún puesto",
        .putInTime: "Puesto",
        .tookOutTime: "Quitado",
        .deleteConfirm: "¿Estás seguro de que deseas eliminar esta sesión?",
        .back: "Atrás",
        .trayTitle: "Seguimiento de Alineadores",
        .traySubtitle: "Monitorea el progreso de tu férula actual y el calendario de cambios.",
        .activeAligner: "Alineador Activo",
        .trayNumber: "Alineador",
        .expectedEnd: "Fecha Final Prevista",
        .started: "Empezó",
        .ends: "Termina",
        .progress: "Progreso",
        .edit: "Editar",
        .save: "Guardar",
        .cancel: "Cancelar",
        .previousTrays: "Alineadores Anteriores",
        .addNextTray: "Agregar Siguiente Alineador",
        .noPrevious: "No hay alineadores anteriores registrados",
        .editingActive: "Editando Férula Activa",
        .timeRemaining: "Tiempo Restante",
        .dayLeft: "día restante",
        .daysLeft: "días restantes",
        .settingsTitle: "Ajustes",
        .settingsSubtitle: "Ajusta tus preferencias, maneja copias de seguridad y notificaciones.",
        .goalTracking: "Meta y Monitoreo",
        .preferences: "Preferencias",
        .dailyGoal: "Meta Diaria de Uso",
        .reminder: "Recordatorio de Colocación",
        .reminderSuffix: "notificar después de {m} minutos",
        .reminderOff: "Desactivado",
        .clock: "Reloj de 24 Horas",
        .language: "Idioma",
        .appearance: "Apariencia",
        .light: "Claro",
        .dark: "Oscuro",
        .system: "Sistema",
        .data: "Gestión de Datos",
        .exportData: "Exportar Datos",
        .importData: "Importar Datos",
        .notifications: "Notificaciones",
        .danger: "Zona Peligrosa",
        .reset: "Restablecer Todos los Datos",
        .resetSub: "Esta acción es permanente y no se puede deshacer. Se borrarán todos los historiales y configuraciones.",
        .resetBtn: "Restablecer",
        .resetConfirm: "¿Estás absolutamente seguro de que deseas restablecer todos los datos?",
        .debug: "Depuración",
        .importSuccess: "Datos importados con éxito",
        .importError: "Archivo de copia de seguridad inválido",
        .undo: "Deshacer",
        .actionRecorded: "Acción registrada",
        .hours20: "20 horas",
        .hours21: "21 horas",
        .hours22: "22 horas (Recomendado)",
        .hours22Short: "22 horas",
        .hours23: "23 horas",
        .minutes: "minutos",
        .uiStyle: "Interfaz",
        .uiOpenAlign: "OpenAlign",
        .uiModern: "Moderna",
        .oled: "OLED",
        .calendar: "Calendario de alineadores",
        .noTray: "Sin alineador",
        .switchDay: "Cambio de alineador",
        .projected: "Previsto",
        .viewSessions: "Ver sesiones",
        .editTray: "Editar alineador",
        .delete: "Eliminar",
        .month: "Mes",
        .gap: "Sin alineador este día",
        .wearLogged: "Uso registrado",
        .copyReport: "Copiar informe",
        .copied: "Copiado",
        .runningChecks: "Ejecutando comprobaciones…"
    ]
}
