import SwiftUI

// MARK: - Layout Primitives

enum SheetActionPerformer {
    static func errorMessage(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription,
           description.isEmpty == false {
            return description
        }

        return String(
            localized: "sheet.save.failed",
            defaultValue: "Speichern fehlgeschlagen. Bitte versuche es erneut."
        )
    }

    @MainActor
    static func run(
        action: @escaping @MainActor () async throws -> Void,
        onSuccess: @escaping @MainActor () -> Void,
        onFailure: @escaping @MainActor (String) -> Void
    ) async {
        do {
            try await action()
            onSuccess()
        } catch {
            onFailure(errorMessage(for: error))
        }
    }
}

struct SheetContainer<Content: View>: View {
    let title: String
    let subtitle: String?
    let actionButtonTitle: String
    let isActionDisabled: Bool
    let onAction: @MainActor () async throws -> Void
    let onCancel: @MainActor () -> Void
    @ViewBuilder let content: () -> Content

    @State private var actionErrorMessage: String?
    
    init(
        title: String,
        subtitle: String? = nil,
        actionButtonTitle: String = String(localized: "sheet.save", defaultValue: "Speichern"),
        isActionDisabled: Bool = false,
        onAction: @escaping @MainActor () async throws -> Void,
        onCancel: @escaping @MainActor () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.actionButtonTitle = actionButtonTitle
        self.isActionDisabled = isActionDisabled
        self.onAction = onAction
        self.onCancel = onCancel
        self.content = content
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                
                Button(action: onCancel) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.tertiary)
                        .symbolRenderingMode(.hierarchical)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))
                .accessibilityHint(String(localized: "common.close.hint", defaultValue: "Sheet schließen"))
            }
            .padding(.horizontal, AppDesign.Spacing.sectionSpacing)
            .padding(.top, AppDesign.Spacing.sectionSpacing)
            .padding(.bottom, AppDesign.Spacing.elementSpacing)
            .background(AppDesign.Palette.screenBackground)
            
            // Scrollable Content
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    content()
                }
                .padding(AppDesign.Spacing.screenPadding)
                // Add padding at bottom for the button
                .padding(.bottom, 80) 
            }
            .scrollDismissesKeyboard(.interactively)
            .background(AppDesign.Palette.screenBackground)
            .safeAreaInset(edge: .bottom) {
                // Sticky Action Button
                VStack {
                    if let actionErrorMessage {
                        Text(actionErrorMessage)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button(action: {
                        actionErrorMessage = nil

                        Task { @MainActor in
                            await SheetActionPerformer.run(action: onAction) {
                                AppDesign.Haptics.commit()
                            } onFailure: { message in
                                actionErrorMessage = message
                                AppDesign.Haptics.error()
                            }
                        }
                    }) {
                        HStack {
                            Text(actionButtonTitle)
                                .font(.headline.weight(.bold))
                            if isActionDisabled {
                                ProgressView()
                                    .tint(.white.opacity(0.8))
                                    .padding(.leading, 8)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(isActionDisabled ? Color.secondary : Color.accentColor, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                        .foregroundStyle(.white)
                    }
                    .disabled(isActionDisabled)
                    .buttonStyle(ScaleButtonStyle())
                    .shadow(color: Color.accentColor.opacity(isActionDisabled ? 0 : 0.3), radius: 10, x: 0, y: 5)
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
            }
        }
    }
}

// MARK: - Visual Components

struct PremiumSection<Content: View>: View {
    let title: String?
    @ViewBuilder let content: () -> Content
    
    init(_ title: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
            if let title {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .padding(.leading, 4)
            }
            
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(AppDesign.Spacing.cardPadding)
            .background(.background, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            // Subtle border for high contrast
            .overlay(
                RoundedRectangle(cornerRadius: AppDesign.Radius.card)
                    .strokeBorder(Color.primary.opacity(0.03), lineWidth: 1)
            )
        }
    }
}

struct ScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? (reduceMotion ? 1 : 0.96) : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct SelectionChip: View {
    let title: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void
    
    init(title: String, isSelected: Bool, color: Color = .accentColor, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            AppDesign.Haptics.selection()
            action()
        }) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    isSelected ? color.opacity(0.15) : Color.primary.opacity(0.03),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? color : Color.primary.opacity(0.05), lineWidth: 1.5)
                )
                .foregroundStyle(isSelected ? color : .primary)
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct LargeValueInput: View {
    @Binding var value: Double
    let unit: String
    let range: ClosedRange<Double>
    let step: Double
    let color: Color
    
    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(value, format: .number.precision(.fractionLength(step < 1 ? 1 : 0)))")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                
                Text(unit)
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(color)
            
            HStack {
                Button {
                    if value > range.lowerBound { value -= step }
                } label: {
                    Image(systemName: "minus")
                        .font(.title3.bold())
                        .frame(width: 44, height: 44)
                        .background(Color.secondary.opacity(0.1), in: Circle())
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(String(localized: "common.decrease", defaultValue: "Verringern"))
                
                // Slider
                Slider(value: $value, in: range, step: step)
                    .tint(color)
                    .accessibilityLabel(unit)
                    .accessibilityValue(
                        "\(Int(value.rounded())) \(unit)"
                    )

                Button {
                    if value < range.upperBound { value += step }
                } label: {
                    Image(systemName: "plus")
                        .font(.title3.bold())
                        .frame(width: 44, height: 44)
                        .background(Color.secondary.opacity(0.1), in: Circle())
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(String(localized: "common.increase", defaultValue: "Erhöhen"))
            }
        }
    }
}
