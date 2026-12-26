//
//  SKDesignSettingsView.swift
//  Swiss Knife by @Prodam_govna
//
//  Design & appearance settings: theme style, accent color, hero card
//  photo/color/title on the main screen.
//

import SwiftUI
import PhotosUI

// MARK: - PHPicker bridge (iOS 15 compatible)

struct SKPhotoPickerBridge: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onImage: onImage, dismiss: dismiss)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onImage: (UIImage) -> Void
        let dismiss: DismissAction

        init(onImage: @escaping (UIImage) -> Void, dismiss: DismissAction) {
            self.onImage = onImage
            self.dismiss = dismiss
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            dismiss()
            guard let item = results.first?.itemProvider, item.canLoadObject(ofClass: UIImage.self) else { return }
            let callback = onImage
            item.loadObject(ofClass: UIImage.self) { object, _ in
                guard let image = object as? UIImage else { return }
                DispatchQueue.main.async {
                    callback(image)
                }
            }
        }
    }
}

// MARK: - Design settings

struct DesignSettingsView: View {
    @ObservedObject private var themeManager = ThemeManager.shared
    @State private var showPhotoPicker: Bool = false

    private var accentBinding: Binding<Color> {
        Binding(
            get: { ThemeManager.color(fromHex: themeManager.accentHex) ?? ThemeManager.color(fromHex: themeManager.kind.defaultAccentHex) ?? .red },
            set: { themeManager.accentHex = ThemeManager.hex(from: $0) }
        )
    }

    private var heroColorBinding: Binding<Color> {
        Binding(
            get: { themeManager.heroColor() },
            set: { themeManager.heroColorHex = ThemeManager.hex(from: $0) }
        )
    }

    var body: some View {
        Form {
            Section(header: Text("Стиль"), footer: Text(themeManager.kind.subtitle)) {
                Picker("Тема оформления", selection: $themeManager.kind) {
                    ForEach(AppThemeKind.allCases) { kind in
                        HStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(kind.swatchDark)
                                .frame(width: 20, height: 20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .stroke(Color.secondary.opacity(0.4), lineWidth: 1)
                                )
                            Text(kind.displayName)
                        }
                        .tag(kind)
                    }
                }
            }

            Section(header: Text("Акцентный цвет")) {
                HStack(spacing: 12) {
                    ForEach(ThemeManager.accentPresets, id: \.self) { hex in
                        Button {
                            themeManager.accentHex = hex
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(ThemeManager.color(fromHex: hex) ?? .red)
                                    .frame(width: 28, height: 28)
                                if themeManager.accentHex.uppercased() == hex.uppercased() {
                                    Circle()
                                        .stroke(Color.primary, lineWidth: 2)
                                        .frame(width: 34, height: 34)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Акцент \(hex)")
                    }
                    Spacer(minLength: 0)
                    ColorPicker("", selection: accentBinding)
                        .labelsHidden()
                }
                Button {
                    themeManager.accentHex = ""
                } label: {
                    Text("Сбросить к цвету темы")
                }
            }

            Section(header: Text("Главный экран")) {
                HStack(spacing: 14) {
                    if let img = themeManager.heroImage() {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        DotMatrixAvatar(size: 64, tint: .white)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(themeManager.heroColor().opacity(0.85))
                            )
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Карточка на главном экране")
                            .font(.body.weight(.semibold))
                        Text("Задай фото, цвет и подпись")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }

                Button {
                    showPhotoPicker = true
                } label: {
                    Label(themeManager.heroImage() != nil ? "Заменить фото" : "Выбрать фото", systemImage: "photo.on.rectangle.angled")
                }

                if themeManager.heroImage() != nil {
                    Button(role: .destructive) {
                        themeManager.heroImageData = nil
                    } label: {
                        Label("Убрать фото", systemImage: "trash")
                    }
                }

                ColorPicker("Цвет карточки", selection: heroColorBinding)

                TextField("Подпись на карточке", text: $themeManager.heroTitle)

                Button(role: .destructive) {
                    themeManager.heroImageData = nil
                    themeManager.heroColorHex = ""
                    themeManager.heroTitle = ""
                } label: {
                    Text("Сбросить карточку")
                }
            }
        }
        .navigationTitle("Оформление")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPhotoPicker) {
            SKPhotoPickerBridge(onImage: { image in
                themeManager.setHeroImage(image)
            })
        }
    }
}
