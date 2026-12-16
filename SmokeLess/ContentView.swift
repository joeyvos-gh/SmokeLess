import SwiftUI
import UserNotifications

private let leaf = Color(red: 0.12, green: 0.62, blue: 0.39)
private let ink = Color.primary

struct RootView: View {
    @EnvironmentObject var storage: Storage
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        Group {
            if storage.data.settings.hasCompletedOnboarding { MainTabsView() }
            else { OnboardingView() }
        }
        .environment(\.locale, Locale(identifier: "nl_NL"))
        .onAppear { sync() }
        .onChange(of: storage.data.smokes.count) { _ in sync() }
        .onChange(of: storage.data.settings.isPaused) { _ in sync() }
        .onChange(of: storage.data.settings.notificationsEnabled) { _ in sync() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { sync() }
        }
    }
    private func sync() {
        storage.refreshTodayRecord()
        PlanEngine.advanceIfReady(storage: storage)
        storage.refreshTodayRecord()
        NotificationManager.shared.schedule(settings: storage.data.settings, smokes: storage.smokesToday(), skippedCount: storage.skippedCountToday(), snoozedUntil: storage.data.snoozedUntil, sound: storage.data.settings.soundEnabled)
    }
}

struct OnboardingView: View {
    @EnvironmentObject var storage: Storage
    @State private var start = "20"
    @State private var target = "10"
    @State private var wake = Calendar.current.date(from: DateComponents(hour: 7, minute: 0)) ?? Date()
    @State private var sleep = Calendar.current.date(from: DateComponents(hour: 23, minute: 0)) ?? Date()
    @State private var pace: Pace = .gemiddeld
    var body: some View {
        NavigationView {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "leaf.fill").font(.system(size: 34)).foregroundColor(leaf)
                        Text("Welkom bij SmokeLess").font(.largeTitle.bold())
                        Text("Kies een haalbaar tempo. Je kunt alles later aanpassen.").foregroundColor(.secondary)
                    }.padding(.vertical, 12)
                }
                Section("Jouw rookgewoonten") {
                    numericField("Gemiddeld aantal per dag", value: $start)
                    DatePicker("Normale wektijd", selection: $wake, displayedComponents: .hourAndMinute)
                    DatePicker("Normale bedtijd", selection: $sleep, displayedComponents: .hourAndMinute)
                    numericField("Gewenst dagelijks einddoel", value: $target)
                    Picker("Afbouwtempo", selection: $pace) { ForEach(Pace.allCases) { Text($0.rawValue).tag($0) } }
                }
                Section { Button(action: finish) { Text("Maak mijn afbouwschema").fontWeight(.semibold).frame(maxWidth: .infinity) }.disabled(!valid).listRowBackground(leaf).foregroundColor(.white) }
                Section { Text("SmokeLess ondersteunt bij het verminderen van tabaksgebruik. Het schema is een hulpmiddel en geen medisch advies.").font(.footnote).foregroundColor(.secondary) }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    private var valid: Bool { (Int(start) ?? 0) > 0 && (Int(target) ?? -1) >= 0 && (Int(target) ?? 999) < (Int(start) ?? 0) }
    private func numericField(_ title: String, value: Binding<String>) -> some View {
        HStack { Text(title); Spacer(); TextField("0", text: value).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 76) }
    }
    private func finish() {
        var s = AppSettings(); s.startAmount = Int(start) ?? 20; s.targetAmount = Int(target) ?? 10; s.wakeTime = wake; s.sleepTime = sleep; s.pace = pace; s.hasCompletedOnboarding = true; s.phaseStartDate = Date()
        storage.data.settings = s; storage.refreshTodayRecord()
        NotificationManager.shared.requestPermission()
        NotificationManager.shared.schedule(settings: s, smokes: storage.smokesToday(), skippedCount: storage.skippedCountToday(), snoozedUntil: storage.data.snoozedUntil, sound: s.soundEnabled)
    }
}

struct MainTabsView: View {
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("Vandaag", systemImage: "circle.dashed.inset.filled") }
            HistoryView().tabItem { Label("Geschiedenis", systemImage: "calendar") }
            StatisticsView().tabItem { Label("Statistieken", systemImage: "chart.bar.fill") }
            SettingsView().tabItem { Label("Instellingen", systemImage: "gearshape") }
        }.accentColor(leaf)
    }
}

struct DashboardView: View {
    @EnvironmentObject var storage: Storage
    @State private var showLimit = false
    private var settings: AppSettings { storage.data.settings }
    private var today: [Smoke] { storage.smokesToday() }
    private var limit: Int { PlanEngine.limit(settings: settings) }
    private var next: Date? { PlanEngine.nextMoment(settings: settings, smokesToday: today, skippedCount: storage.skippedCountToday(), snoozedUntil: storage.data.snoozedUntil) }
    private var remaining: Int { max(0, limit - today.count) }
    private var lastSmokeText: String {
        guard let last = today.last else { return "Nog niet geregistreerd" }
        let minutes = max(0, Int(Date().timeIntervalSince(last.date) / 60))
        return minutes >= 60 ? "\(minutes / 60)u \(minutes % 60)m" : "\(minutes) min"
    }
    private var planProgress: Double {
        let distance = max(1, settings.startAmount - settings.targetAmount)
        return min(1, max(0, Double(settings.startAmount - limit) / Double(distance)))
    }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    HStack { VStack(alignment: .leading, spacing: 4) { Text("Goed bezig").font(.title2.bold()); Text(Date.now.formatted(.dateTime.locale(Locale(identifier: "nl_NL")).weekday(.wide).day().month(.wide).year())).foregroundColor(.secondary) }; Spacer(); Image(systemName: "leaf.fill").font(.title).foregroundColor(leaf) }
                    VStack(spacing: 14) {
                        HStack(spacing: 18) {
                            ZStack {
                            Circle().stroke(leaf.opacity(0.13), lineWidth: 13)
                            Circle().trim(from: 0, to: min(1, Double(today.count) / Double(max(1, limit)))).stroke(leaf, style: StrokeStyle(lineWidth: 13, lineCap: .round)).rotationEffect(.degrees(-90))
                            VStack(spacing: 2) { Text("\(today.count)").font(.system(size: 38, weight: .bold, design: .rounded)); Text("van \(limit)").font(.caption).foregroundColor(.secondary) }
                            }.frame(width: 142, height: 142)
                            VStack(alignment: .leading, spacing: 12) {
                                metric("Resterend", value: "\(remaining)", icon: "checkmark.circle.fill")
                                metric("Afbouwfase", value: PlanEngine.phaseLabel(settings: settings), icon: "flag.fill")
                                metric("Einddoel", value: "\(settings.targetAmount) per dag", icon: "scope")
                                metric("Sinds laatste", value: lastSmokeText, icon: "clock")
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            HStack { Text("Naar je einddoel").font(.caption).foregroundColor(.secondary); Spacer(); Text("\(Int(planProgress * 100))%").font(.caption.bold()).foregroundColor(leaf) }
                            ProgressView(value: planProgress).tint(leaf)
                        }
                    }.padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(22)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Volgend rookmoment").font(.headline)
                        HStack(alignment: .firstTextBaseline) {
                            Text(next?.formatted(date: .omitted, time: .shortened) ?? (settings.isPaused ? "Programma gepauzeerd" : "Geen moment meer vandaag" )).font(.system(size: 27, weight: .bold, design: .rounded))
                            Spacer()
                            if let next = next { Text(next.timeIntervalSinceNow > 0 ? next.timeIntervalSinceNow.formattedDuration : "Nu").font(.caption).foregroundColor(.secondary) }
                        }
                        Text("De momenten worden opnieuw verdeeld wanneer je iets registreert of overslaat.").font(.footnote).foregroundColor(.secondary)
                    }.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Color(.secondarySystemGroupedBackground)).cornerRadius(22)
                    Button(action: register) {
                        Label("Sigaret geregistreerd", systemImage: "plus.circle.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 17)
                    }.buttonStyle(.plain).foregroundColor(.white).background(leaf).cornerRadius(16)
                    if today.count > 0 {
                        Button("Laatste registratie ongedaan maken") { storage.undoLastSmoke(); reschedule() }.font(.subheadline).foregroundColor(.secondary)
                    } else if storage.todayRecord() == nil && limit > 0 {
                        Button("Vandaag rookvrij bevestigen") {
                            storage.confirmSmokeFreeDay(); PlanEngine.advanceIfReady(storage: storage); reschedule()
                        }.font(.subheadline.bold()).foregroundColor(leaf)
                    }
                    HStack(spacing: 10) {
                        Button("Moment overslaan") { storage.skipNextMoment(); reschedule() }.buttonStyle(SecondaryButtonStyle()).disabled(next == nil || !PlanEngine.isAwake(settings: settings))
                        Button("10 min uitstellen") { storage.snoozeNextMoment(minutes: 10); reschedule() }.buttonStyle(SecondaryButtonStyle()).disabled(next == nil || !settings.notificationsEnabled || !PlanEngine.canSnooze(settings: settings, nextMoment: next, minutes: 10))
                        Button("15 min") { storage.snoozeNextMoment(minutes: 15); reschedule() }.buttonStyle(SecondaryButtonStyle()).disabled(next == nil || !settings.notificationsEnabled || !PlanEngine.canSnooze(settings: settings, nextMoment: next, minutes: 15))
                    }
                    if remaining == 0 {
                        Text("Je dagelijkse maximum is bereikt. Je hebt vandaag je geplande aantal geregistreerd. Morgen is er een nieuwe dag.").font(.subheadline).foregroundColor(.secondary).padding().frame(maxWidth: .infinity, alignment: .leading).background(leaf.opacity(0.1)).cornerRadius(14)
                    }
                    if settings.isPaused { Label("Je afbouwprogramma is tijdelijk gepauzeerd.", systemImage: "pause.circle.fill").foregroundColor(.orange).font(.subheadline) }
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .alert("Dagelijks maximum bereikt", isPresented: $showLimit) { Button("Begrepen", role: .cancel) {} } message: { Text("Je hebt vandaag je ingestelde maximum bereikt. Geen oordeel — pak je plan morgen weer op.") }
        }.navigationViewStyle(StackNavigationViewStyle())
    }
    private func metric(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 8) { Image(systemName: icon).foregroundColor(leaf); VStack(alignment: .leading, spacing: 1) { Text(title).font(.caption).foregroundColor(.secondary); Text(value).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.8) } }
    }
    private func register() {
        storage.addSmoke(); PlanEngine.advanceIfReady(storage: storage); reschedule()
        if today.count + 1 == limit { showLimit = true }
    }
    private func reschedule() {
        storage.refreshTodayRecord()
        NotificationManager.shared.schedule(settings: settings, smokes: storage.smokesToday(), skippedCount: storage.skippedCountToday(), snoozedUntil: storage.data.snoozedUntil, sound: settings.soundEnabled)
    }
}

struct HistoryView: View {
    @EnvironmentObject var storage: Storage
    var body: some View {
        NavigationView {
            List {
                let records = storage.data.records.sorted { $0.date > $1.date }
                if records.isEmpty { Text("Je geschiedenis verschijnt hier zodra je sigaretten registreert.").foregroundColor(.secondary) }
                ForEach(records) { record in
                    DisclosureGroup {
                        let daySmokes = storage.data.smokes.filter { Calendar.current.isDate($0.date, inSameDayAs: record.date) }.sorted { $0.date < $1.date }
                        if daySmokes.isEmpty { Text("Geen sigaretten geregistreerd.").font(.caption).foregroundColor(.secondary) }
                        ForEach(daySmokes) { smoke in
                            HStack { Image(systemName: "clock").foregroundColor(.secondary); Text(smoke.date.formatted(.dateTime.locale(Locale(identifier: "nl_NL")).hour().minute())) }
                                .font(.subheadline)
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) { Text(record.date.formatted(.dateTime.locale(Locale(identifier: "nl_NL")).weekday(.wide).day().month(.wide).year())).font(.headline); Text("Fase \(record.phase + 1)").font(.caption).foregroundColor(.secondary) }
                            Spacer(); Text("\(record.total) / \(record.limit)").font(.title3.bold()).monospacedDigit()
                        }.padding(.vertical, 5)
                    }
                }
            }.navigationTitle("Geschiedenis")
        }.navigationViewStyle(StackNavigationViewStyle())
    }
}

struct StatisticsView: View {
    @EnvironmentObject var storage: Storage
    private var records: [DayRecord] { storage.data.records.sorted { $0.date < $1.date }.suffix(14).map { $0 } }
    private var average: Double {
        let calendar = Calendar.current
        let weekStart = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: Date())) ?? Date()
        let lastWeek = records.filter { $0.date >= weekStart }
        return lastWeek.isEmpty ? 0 : Double(lastWeek.map(\.total).reduce(0,+)) / Double(lastWeek.count)
    }
    private var reduction: Int { max(0, storage.data.settings.startAmount - (records.last?.total ?? storage.data.settings.startAmount)) }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) { statCard("Weekgemiddelde", value: String(format: "%.1f", average)); statCard("Minder dan start", value: "\(reduction)") }
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Sigaretten per dag").font(.headline)
                        if records.isEmpty { Text("Nog geen gegevens om te tonen.").foregroundColor(.secondary).frame(maxWidth: .infinity, minHeight: 140) }
                        else {
                            HStack(alignment: .bottom, spacing: 8) {
                                ForEach(records) { item in
                                    VStack(spacing: 6) {
                                        Text("\(item.total)").font(.caption2).foregroundColor(.secondary)
                                        RoundedRectangle(cornerRadius: 5).fill(leaf.opacity(0.85)).frame(height: max(5, min(120, CGFloat(item.total) / CGFloat(max(1, storage.data.settings.startAmount)) * 120)))
                                        Text(item.date.formatted(.dateTime.locale(Locale(identifier: "nl_NL")).day().month(.abbreviated))).font(.system(size: 9)).foregroundColor(.secondary).rotationEffect(.degrees(-35)).fixedSize()
                                    }.frame(maxWidth: .infinity, minHeight: 155, alignment: .bottom)
                                }
                            }.frame(height: 180)
                        }
                    }.padding().background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)
                    Text("Je voortgang is gebaseerd op geregistreerde dagen. Bevestig een rookvrije dag op het dashboard; een dag zonder registratie telt niet automatisch als nul.").font(.footnote).foregroundColor(.secondary)
                }.padding()
            }.background(Color(.systemGroupedBackground)).navigationTitle("Statistieken")
        }.navigationViewStyle(StackNavigationViewStyle())
    }
    private func statCard(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.caption).foregroundColor(.secondary); Text(value).font(.title.bold()).foregroundColor(leaf) }.frame(maxWidth: .infinity, alignment: .leading).padding().background(Color(.secondarySystemGroupedBackground)).cornerRadius(16)
    }
}

struct SettingsView: View {
    @EnvironmentObject var storage: Storage
    @State private var startText = ""
    @State private var targetText = ""
    @State private var showDelete = false
    @State private var showRecalc = false
    private var settings: AppSettings { storage.data.settings }
    var body: some View {
        NavigationView {
            Form {
                Section("Afbouwschema") {
                    HStack { Text("Startaantal per dag"); Spacer(); TextField("20", text: $startText).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 65).onSubmit { _ = applyNumbers() } }
                    HStack { Text("Dagelijks einddoel"); Spacer(); TextField("10", text: $targetText).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 65).onSubmit { _ = applyNumbers() } }
                    if !startText.isEmpty && !targetText.isEmpty && !numbersValid { Text("Het startaantal moet hoger zijn dan je einddoel.").font(.caption).foregroundColor(.red) }
                    DatePicker("Wektijd", selection: binding(\.wakeTime), displayedComponents: .hourAndMinute)
                    DatePicker("Bedtijd", selection: binding(\.sleepTime), displayedComponents: .hourAndMinute)
                    Picker("Afbouwtempo", selection: paceBinding) { ForEach(Pace.allCases) { Text($0.rawValue).tag($0) } }
                    Toggle("Fase tijdelijk vasthouden", isOn: binding(\.heldPhase))
                    Button("Getallen toepassen en schema herberekenen") { if applyNumbers() { showRecalc = true } }
                    .disabled(!numbersValid)
                    .alert("Schema bijgewerkt", isPresented: $showRecalc) { Button("OK", role: .cancel) {} } message: { Text("Je nieuwe instellingen zijn opgeslagen en de herinneringen zijn opnieuw ingepland.") }
                }
                Section("Herinneringen") {
                    Toggle("Lokale meldingen", isOn: binding(\.notificationsEnabled)).onChange(of: settings.notificationsEnabled) { enabled in if enabled { NotificationManager.shared.requestPermission() } }
                    Toggle("Geluid", isOn: binding(\.soundEnabled))
                }
                Section("Programma") {
                    Toggle("Afbouwprogramma pauzeren", isOn: binding(\.isPaused))
                    Button("Fase opnieuw starten") { var s = settings; s.phaseIndex = 0; s.phaseStartDate = Date(); s.heldPhase = false; storage.data.settings = s; storage.data.snoozedUntil = nil; reschedule() }
                    Button("Gegevens wissen", role: .destructive) { showDelete = true }
                    .alert("Gegevens wissen?", isPresented: $showDelete) { Button("Annuleren", role: .cancel) {}; Button("Alles wissen", role: .destructive) { NotificationManager.shared.cancelAll(); storage.clearAll() } } message: { Text("Alle instellingen, registraties en voortgang worden verwijderd.") }
                }
                Section { Text("Alle gegevens blijven lokaal op dit apparaat. SmokeLess gebruikt geen account of cloudopslag.").font(.footnote).foregroundColor(.secondary) }
            }.navigationTitle("Instellingen")
            .onAppear { startText = "\(settings.startAmount)"; targetText = "\(settings.targetAmount)" }
        }.navigationViewStyle(StackNavigationViewStyle())
    }
    private var numbersValid: Bool {
        guard let start = Int(startText), let target = Int(targetText) else { return false }
        return start > 0 && target >= 0 && target < start
    }
    private var paceBinding: Binding<Pace> {
        Binding(get: { settings.pace }, set: { value in
            var s = settings; s.pace = value; s.phaseIndex = 0; s.phaseStartDate = Date()
            storage.data.settings = s; storage.data.snoozedUntil = nil; reschedule()
        })
    }
    private func binding<T>(_ keyPath: WritableKeyPath<AppSettings, T>) -> Binding<T> {
        Binding(get: { storage.data.settings[keyPath: keyPath] }, set: { value in var s = storage.data.settings; s[keyPath: keyPath] = value; storage.data.settings = s; storage.data.snoozedUntil = nil; reschedule() })
    }
    @discardableResult
    private func applyNumbers() -> Bool {
        guard let start = Int(startText), let target = Int(targetText), start > 0, target >= 0, target < start else { return false }
        var s = settings; s.startAmount = start; s.targetAmount = target; s.phaseIndex = 0; s.phaseStartDate = Date(); storage.data.settings = s; storage.data.snoozedUntil = nil; reschedule()
        return true
    }
    private func reschedule() { storage.refreshTodayRecord(); NotificationManager.shared.schedule(settings: storage.data.settings, smokes: storage.smokesToday(), skippedCount: storage.skippedCountToday(), snoozedUntil: storage.data.snoozedUntil, sound: storage.data.settings.soundEnabled) }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.caption.bold()).frame(maxWidth: .infinity).padding(.vertical, 12).background(Color(.secondarySystemGroupedBackground)).foregroundColor(leaf).cornerRadius(12).opacity(configuration.isPressed ? 0.65 : 1)
    }
}

private extension TimeInterval {
    var formattedDuration: String {
        let minutes = max(0, Int(self / 60)); let hours = minutes / 60; let remainder = minutes % 60
        return hours > 0 ? "over \(hours)u \(remainder)m" : "over \(remainder) min"
    }
}
