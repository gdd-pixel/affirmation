//
//  AffirmationWidget.swift
//  AffirmationWidget
//

import WidgetKit
import SwiftUI

// MARK: - Données partagées avec Flutter

struct WidgetPayload: Codable {
    let mode: String
    let affirmations: [String]
    let currentIndex: Int?
    let updatedAt: String?
}

// MARK: - Entrée de timeline

struct AffirmationEntry: TimelineEntry {
    let date: Date
    let affirmation: String
    let mode: String
}

// MARK: - Provider

struct Provider: TimelineProvider {

    // IMPORTANT : mets ici ton App Group exact.
    private let appGroupIdentifier =
        "group.com.mycompany.affirmation"

    // Doit correspondre à la clé utilisée dans FlutterFlow.
    private let storageKey =
        "widget_content_json"

    private let fallbackAffirmations: [String] = [
        "Je mérite de belles choses.",
        "Je suis capable d’avancer à mon rythme.",
        "Je fais confiance à mon chemin.",
        "Je choisis de voir le positif aujourd’hui.",
        "Ma force est plus grande que mes doutes.",
        "Chaque petit pas compte.",
        "Je mérite le calme et la sérénité.",
        "J’aime la personne que je deviens.",
        "J’accueille cette journée avec confiance.",
        "Je peux créer une vie qui me ressemble.",
        "Je suis digne d’amour et de respect.",
        "Je m’autorise le bonheur.",
        "Je progresse chaque jour.",
        "Je mérite de prendre soin de moi.",
        "Je choisis la paix intérieure.",
        "Je peux dépasser les difficultés.",
        "Je crois en mes capacités.",
        "Je m’autorise à ralentir.",
        "Je suis assez, comme je suis.",
        "Je transforme mes pensées avec douceur.",
        "Je mérite une vie épanouissante.",
        "Je fais de mon mieux et cela suffit.",
        "Je peux recommencer à tout moment.",
        "J’accueille les belles opportunités.",
        "Je choisis de me parler avec bienveillance.",
        "Je mérite de me sentir en sécurité.",
        "Ma confiance grandit chaque jour.",
        "Je peux apprendre de chaque expérience.",
        "Je suis capable de créer du changement.",
        "Aujourd’hui, je choisis de croire en moi.",
        "Je choisis de me concentrer sur le positif.",
        "Je laisse aller ce qui ne me sert plus.",
        "Je remercie la vie pour tout ce que j’ai.",
        "Je m’entoure de personnes positives.",
        "Je mérite de recevoir le meilleur.",
        "Je choisis d’être ma priorité.",
        "J’avance avec confiance et détermination.",
        "J’écris ma propre histoire.",
        "Je choisis l’amour, la joie et la paix.",
        "Je fais de chaque jour une belle aventure."
    ]

    func placeholder(
        in context: Context
    ) -> AffirmationEntry {
        AffirmationEntry(
            date: Date(),
            affirmation: "Je crois en moi.",
            mode: "general"
        )
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (AffirmationEntry) -> Void
    ) {
        let payload = loadWidgetPayload()

        completion(
            makeEntry(
                for: Date(),
                payload: payload,
                hourOffset: 0
            )
        )
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (
            Timeline<AffirmationEntry>
        ) -> Void
    ) {
        let calendar = Calendar.current
        let now = Date()
        let payload = loadWidgetPayload()

        let startOfCurrentHour =
            calendar.dateInterval(
                of: .hour,
                for: now
            )?.start ?? now

        var entries: [AffirmationEntry] = []

        // L'affirmation actuelle utilise currentIndex.
        // Chaque heure suivante passe à l'affirmation suivante.
        for hourOffset in 0..<48 {
            guard let entryDate = calendar.date(
                byAdding: .hour,
                value: hourOffset,
                to: startOfCurrentHour
            ) else {
                continue
            }

            entries.append(
                makeEntry(
                    for: entryDate,
                    payload: payload,
                    hourOffset: hourOffset
                )
            )
        }

        let refreshDate = calendar.date(
            byAdding: .hour,
            value: 48,
            to: startOfCurrentHour
        ) ?? now.addingTimeInterval(48 * 60 * 60)

        completion(
            Timeline(
                entries: entries,
                policy: .after(refreshDate)
            )
        )
    }

    // MARK: - Lecture du JSON partagé

    private func loadWidgetPayload() -> WidgetPayload {
        guard
            let sharedDefaults = UserDefaults(
                suiteName: appGroupIdentifier
            ),
            let jsonString = sharedDefaults.string(
                forKey: storageKey
            ),
            let jsonData = jsonString.data(
                using: .utf8
            )
        else {
            return fallbackPayload()
        }

        do {
            let decodedPayload =
                try JSONDecoder().decode(
                    WidgetPayload.self,
                    from: jsonData
                )

            let cleanedAffirmations =
                cleanAffirmations(
                    decodedPayload.affirmations
                )

            guard !cleanedAffirmations.isEmpty else {
                return fallbackPayload()
            }

            let safeIndex = normalizedIndex(
                decodedPayload.currentIndex ?? 0,
                count: cleanedAffirmations.count
            )

            return WidgetPayload(
                mode: normalizedMode(decodedPayload.mode),
                affirmations: cleanedAffirmations,
                currentIndex: safeIndex,
                updatedAt: decodedPayload.updatedAt
            )
        } catch {
            print(
                "Erreur de lecture de widget_content_json : \(error)"
            )

            return fallbackPayload()
        }
    }

    // MARK: - Création de l'entrée

    private func makeEntry(
        for date: Date,
        payload: WidgetPayload,
        hourOffset: Int
    ) -> AffirmationEntry {
        let affirmations = payload.affirmations

        guard !affirmations.isEmpty else {
            return AffirmationEntry(
                date: date,
                affirmation:
                    "Ouvre Phil'O pour configurer ton widget.",
                mode: "general"
            )
        }

        let baseIndex = normalizedIndex(
            payload.currentIndex ?? 0,
            count: affirmations.count
        )

        let displayedIndex = normalizedIndex(
            baseIndex + hourOffset,
            count: affirmations.count
        )

        return AffirmationEntry(
            date: date,
            affirmation: affirmations[displayedIndex],
            mode: payload.mode
        )
    }

    // MARK: - Valeurs de secours

    private func fallbackPayload() -> WidgetPayload {
        WidgetPayload(
            mode: "general",
            affirmations: fallbackAffirmations,
            currentIndex: 0,
            updatedAt: nil
        )
    }

    // MARK: - Utilitaires

    private func normalizedIndex(
        _ index: Int,
        count: Int
    ) -> Int {
        guard count > 0 else {
            return 0
        }

        return ((index % count) + count) % count
    }

    private func cleanAffirmations(
        _ values: [String]
    ) -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for value in values {
            let cleaned = value.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

            if !cleaned.isEmpty &&
                seen.insert(cleaned).inserted {
                result.append(cleaned)
            }
        }

        return result
    }

    private func normalizedMode(
        _ mode: String
    ) -> String {
        switch mode {
        case "general",
             "myAffirmations",
             "favorites",
             "categories":
            return mode

        default:
            return "general"
        }
    }
}

// MARK: - Couleurs du capybara

private extension Color {
    /// Ciel, collines, soleil et texte du widget (docs/phil/app/prototype,
    /// `widgetH` dans reglages.js).
    static let philCiel = Color(red: 0xBF / 255, green: 0xE6 / 255, blue: 0xF5 / 255)
    static let philColline = Color(red: 0x7F / 255, green: 0xD0 / 255, blue: 0x8A / 255)
    static let philPre = Color(red: 0x43 / 255, green: 0xA5 / 255, blue: 0x66 / 255)
    static let philSoleil = Color(red: 0xFF / 255, green: 0xD8 / 255, blue: 0x4F / 255)
    static let philTexte = Color(red: 0x17 / 255, green: 0x45 / 255, blue: 0x2F / 255)
}

// MARK: - Vue

struct AffirmationWidgetEntryView: View {

    @Environment(\.widgetFamily)
    private var family

    let entry: Provider.Entry

    var body: some View {
        switch family {
        case .systemSmall, .systemMedium:
            PhilHomeWidgetView(
                affirmation: entry.affirmation,
                large: family == .systemMedium
            )

        default:
            // Écran verrouillé : le texte seul, dessiné par le système.
            Text(entry.affirmation)
                .font(fontForFamily)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(lineLimitForFamily)
                .minimumScaleFactor(0.5)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .center
                )
                .padding(paddingForFamily)
        }
    }

    private var fontForFamily: Font {
        switch family {
        case .accessoryRectangular:
            return .system(size: 15)

        default:
            return .caption
        }
    }

    private var lineLimitForFamily: Int {
        switch family {
        case .accessoryInline:
            return 1

        case .accessoryCircular:
            return 3

        default:
            return 4
        }
    }

    private var paddingForFamily: CGFloat {
        family == .accessoryInline ? 0 : 4
    }
}

// MARK: - Écran d'accueil : l'affirmation et Phil'

/// Le widget du prototype : l'affirmation à gauche, Phil' assis à droite
/// (format moyen, maquette de 300 × 142). En petit format, l'affirmation
/// passe au-dessus et Phil' se met dans le coin. Phil' garde toujours ses
/// proportions.
struct PhilHomeWidgetView: View {

    let affirmation: String
    let large: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            // Points de l'appareil pour un point de la maquette.
            let z = large ? min(w / 300, h / 142) : min(w, h) / 158

            ZStack(alignment: .topLeading) {
                Text(affirmation)
                    .font(.system(
                        size: (large
                            ? (affirmation.count > 70 ? 14 : 17)
                            : (affirmation.count > 60 ? 13 : 15)) * z,
                        weight: .semibold,
                        design: .rounded
                    ))
                    .lineSpacing(1 * z)
                    .foregroundColor(.philTexte)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.6)
                    .frame(
                        width: large ? max(0, w - 128 * z) : max(0, w - 28 * z),
                        height: large ? 100 * z : max(0, h * 0.48),
                        alignment: large ? .leading : .topLeading
                    )
                    .offset(
                        x: (large ? 18 : 14) * z,
                        y: large ? (h - 142 * z) / 2 + 14 * z : 14 * z
                    )

                phil
                    .frame(height: (large ? 100 : 66) * z)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomTrailing
                    )
                    .padding(.trailing, (large ? 14 : 8) * z)
                    .padding(.bottom, (large ? 6 : 4) * z)
                    .accessibilityHidden(true)
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var phil: some View {
        if #available(iOSApplicationExtension 18.0, *) {
            // Écran d'accueil teinté : Phil' garde ses couleurs.
            Image("PhilCalme")
                .resizable()
                .widgetAccentedRenderingMode(.fullColor)
                .scaledToFit()
        } else {
            Image("PhilCalme")
                .resizable()
                .scaledToFit()
        }
    }
}

// MARK: - Fond

/// Une colline : la courbe de la maquette (300 × 142), étirée à la taille
/// du widget.
private struct PhilHill: Shape {
    /// Départ, point de contrôle, milieu, arrivée (le second point de
    /// contrôle est le symétrique du premier, comme le « T » du SVG).
    let start: CGPoint
    let control: CGPoint
    let middle: CGPoint
    let end: CGPoint

    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 300
        let sy = rect.height / 142
        func p(_ point: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX + point.x * sx, y: rect.minY + point.y * sy)
        }
        let mirrored = CGPoint(
            x: 2 * middle.x - control.x,
            y: 2 * middle.y - control.y
        )
        var path = Path()
        path.move(to: p(start))
        path.addQuadCurve(to: p(middle), control: p(control))
        path.addQuadCurve(to: p(end), control: p(mirrored))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct AffirmationWidgetBackground: View {

    @Environment(\.widgetFamily)
    private var family

    var body: some View {
        switch family {
        case .accessoryInline,
             .accessoryCircular,
             .accessoryRectangular:
            Color.clear

        default:
            PhilHomeWidgetBackground(large: family == .systemMedium)
        }
    }
}

/// Le ciel, le soleil et les deux collines du widget de l'écran d'accueil.
struct PhilHomeWidgetBackground: View {

    let large: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let z = large ? min(w / 300, h / 142) : min(w, h) / 158
            // Petit format : les collines gardent leur hauteur de la
            // maquette, en bas.
            let hillsTop = large ? 0 : h - 142 * z
            let hillsHeight = large ? h : 142 * z

            ZStack(alignment: .topLeading) {
                Color.philCiel

                // Petit format : pas de soleil, l'affirmation prend le haut.
                if large {
                    Circle()
                        .fill(Color.philSoleil)
                        .frame(width: 28 * z, height: 28 * z)
                        .position(x: w - 38 * z, y: 28 * z)
                }

                PhilHill(
                    start: CGPoint(x: 0, y: 96),
                    control: CGPoint(x: 80, y: 78),
                    middle: CGPoint(x: 160, y: 92),
                    end: CGPoint(x: 300, y: 84)
                )
                .fill(Color.philColline)
                .frame(width: w, height: hillsHeight)
                .offset(y: hillsTop)

                PhilHill(
                    start: CGPoint(x: 0, y: 118),
                    control: CGPoint(x: 90, y: 104),
                    middle: CGPoint(x: 180, y: 114),
                    end: CGPoint(x: 300, y: 108)
                )
                .fill(Color.philPre)
                .frame(width: w, height: hillsHeight)
                .offset(y: hillsTop)
            }
            .frame(width: w, height: h, alignment: .topLeading)
        }
    }
}

// MARK: - Déclaration

struct AffirmationWidget: Widget {

    let kind: String = "AffirmationWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: Provider()
        ) { entry in
            if #available(iOS 17.0, *) {
                AffirmationWidgetEntryView(
                    entry: entry
                )
                .containerBackground(
                    for: .widget
                ) {
                    AffirmationWidgetBackground()
                }
            } else {
                ZStack {
                    AffirmationWidgetBackground()

                    AffirmationWidgetEntryView(
                        entry: entry
                    )
                }
            }
        }
        .configurationDisplayName(
            "Affirmations Phil'O"
        )
        .description(
            "Une affirmation différente chaque heure selon tes préférences."
        )
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryInline,
            .accessoryCircular,
            .accessoryRectangular
        ])
        .contentMarginsDisabledIfAvailable()
    }
}

// MARK: - Compatibilité iOS 16

extension WidgetConfiguration {
    /// `contentMarginsDisabled()` n'existe qu'à partir d'iOS 17 ; avant,
    /// les widgets n'ont pas ces marges.
    func contentMarginsDisabledIfAvailable() -> some WidgetConfiguration {
        if #available(iOSApplicationExtension 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

// MARK: - Aperçus
//
// Format compatible iOS 16 (le macro #Preview des widgets exige iOS 17).

struct AffirmationWidget_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            AffirmationWidgetEntryView(
                entry: AffirmationEntry(
                    date: .now,
                    affirmation: "Je mérite de belles choses.",
                    mode: "general"
                )
            )
            .previewContext(WidgetPreviewContext(family: .systemSmall))
            .previewDisplayName("Écran d'accueil")

            AffirmationWidgetEntryView(
                entry: AffirmationEntry(
                    date: .now,
                    affirmation: "Je suis capable d’avancer à mon rythme.",
                    mode: "favorites"
                )
            )
            .previewContext(WidgetPreviewContext(family: .systemMedium))
            .previewDisplayName("Format moyen")

            AffirmationWidgetEntryView(
                entry: AffirmationEntry(
                    date: .now,
                    affirmation: "Je crois en mes capacités.",
                    mode: "categories"
                )
            )
            .previewContext(
                WidgetPreviewContext(family: .accessoryRectangular)
            )
            .previewDisplayName("Écran verrouillé")
        }
    }
}
