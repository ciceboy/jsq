import SwiftUI

struct SettingsCard<Content: View>: View {
    let theme: CalcTheme
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.iconBackground)
        )
    }
}

struct SettingsDivider: View {
    let theme: CalcTheme
    var body: some View {
        Rectangle()
            .fill(theme.separator)
            .frame(height: 1)
            .padding(.leading, 18)
    }
}

struct SettingsLinkRow<Trailing: View>: View {
    let title: String
    let theme: CalcTheme
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 17))
                .foregroundColor(theme.displayText)
            Spacer()
            trailing()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(theme.historyText)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}

struct PickerRow: View {
    let title: String
    let subtitle: String?
    let selected: Bool
    let theme: CalcTheme

    init(title: String, subtitle: String? = nil, selected: Bool, theme: CalcTheme) {
        self.title = title
        self.subtitle = subtitle
        self.selected = selected
        self.theme = theme
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 17))
                    .foregroundColor(theme.displayText)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(theme.historyText)
                }
            }
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(theme.accentKey)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

struct SettingsView: View {
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    private var theme: CalcTheme { settings.theme }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    SettingsCard(theme: theme) {
                        NavigationLink {
                            SoundPickerView()
                        } label: {
                            SettingsLinkRow(title: "音效", theme: theme) {
                                Text(settings.soundPack.name)
                                    .font(.system(size: 16))
                                    .foregroundColor(theme.historyText)
                            }
                        }
                        .buttonStyle(.plain)

                        SettingsDivider(theme: theme)

                        NavigationLink {
                            ThemePickerView()
                        } label: {
                            SettingsLinkRow(title: "主题", theme: theme) {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(theme.accentKey)
                                    .frame(width: 22, height: 22)
                            }
                        }
                        .buttonStyle(.plain)

                        SettingsDivider(theme: theme)

                        HStack {
                            Text("触感")
                                .font(.system(size: 17))
                                .foregroundColor(theme.displayText)
                            Spacer()
                            Toggle("", isOn: $settings.hapticsEnabled)
                                .labelsHidden()
                                .tint(theme.accentKey)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                    }

                    SettingsCard(theme: theme) {
                        NavigationLink {
                            FontSizeView()
                        } label: {
                            SettingsLinkRow(title: "字体大小", theme: theme) {
                                EmptyView()
                            }
                        }
                        .buttonStyle(.plain)

                        SettingsDivider(theme: theme)

                        NavigationLink {
                            DecimalPickerView()
                        } label: {
                            SettingsLinkRow(title: "小数位数", theme: theme) {
                                Text("\(settings.decimals) 位")
                                    .font(.system(size: 16))
                                    .foregroundColor(theme.historyText)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(theme.backgroundView.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(theme.isLight ? .light : .dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(theme.displayText)
                    }
                }
            }
        }
        .tint(theme.accentKey)
        .preferredColorScheme(theme.isLight ? .light : .dark)
    }
}

struct SoundPickerView: View {
    @EnvironmentObject private var settings: SettingsStore

    private var theme: CalcTheme { settings.theme }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                SettingsCard(theme: theme) {
                    ForEach(SoundPack.all) { pack in
                        Button {
                            settings.soundID = pack.id
                            if pack.id == SoundPack.scale.id {
                                AudioService.shared.playScaleDemo(timbre: settings.scaleTimbre,
                                                                  octave: settings.scaleOctave,
                                                                  sustain: settings.scaleSustain)
                            } else if pack.id != "off" {
                                AudioService.shared.play(packID: pack.id, isDigit: true)
                            }
                        } label: {
                            PickerRow(title: pack.name,
                                      subtitle: pack.detail,
                                      selected: settings.soundID == pack.id,
                                      theme: theme)
                        }
                        .buttonStyle(.plain)

                        if pack.id != SoundPack.all.last?.id {
                            SettingsDivider(theme: theme)
                        }
                    }
                }

                if settings.soundID == SoundPack.scale.id {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("音色")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.historyText)
                            .padding(.leading, 4)

                        SettingsCard(theme: theme) {
                            ForEach(ScaleTimbre.all) { item in
                                Button {
                                    settings.scaleTimbreID = item.id
                                    AudioService.shared.playScaleDemo(timbre: item,
                                                                      octave: settings.scaleOctave,
                                                                      sustain: settings.scaleSustain)
                                } label: {
                                    PickerRow(title: item.name,
                                              subtitle: item.detail,
                                              selected: settings.scaleTimbreID == item.id,
                                              theme: theme)
                                }
                                .buttonStyle(.plain)

                                if item.id != ScaleTimbre.all.last?.id {
                                    SettingsDivider(theme: theme)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("音区")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.historyText)
                            .padding(.leading, 4)

                        SettingsCard(theme: theme) {
                            ForEach(ScaleOctave.all) { item in
                                Button {
                                    settings.scaleOctaveID = item.id
                                    AudioService.shared.playScaleDemo(timbre: settings.scaleTimbre,
                                                                      octave: item,
                                                                      sustain: settings.scaleSustain)
                                } label: {
                                    PickerRow(title: item.name,
                                              subtitle: item.detail,
                                              selected: settings.scaleOctaveID == item.id,
                                              theme: theme)
                                }
                                .buttonStyle(.plain)

                                if item.id != ScaleOctave.all.last?.id {
                                    SettingsDivider(theme: theme)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("延音")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.historyText)
                            .padding(.leading, 4)

                        SettingsCard(theme: theme) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("延音踏板")
                                        .font(.system(size: 17))
                                        .foregroundColor(theme.displayText)
                                    Text("开启后尾音更绵长，适合弹旋律")
                                        .font(.system(size: 12))
                                        .foregroundColor(theme.historyText)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { settings.scaleSustain },
                                    set: { newValue in
                                        settings.scaleSustain = newValue
                                        AudioService.shared.playScaleDemo(timbre: settings.scaleTimbre,
                                                                          octave: settings.scaleOctave,
                                                                          sustain: newValue)
                                    }
                                ))
                                .labelsHidden()
                                .tint(theme.accentKey)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("搞笑语音")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(theme.historyText)
                        .padding(.leading, 4)

                    SettingsCard(theme: theme) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("搞笑语音开关")
                                    .font(.system(size: 17))
                                    .foregroundColor(theme.displayText)
                                Text("网络热梗语音，可选三种播放方式")
                                    .font(.system(size: 12))
                                    .foregroundColor(theme.historyText)
                            }
                            Spacer()
                            Toggle("", isOn: $settings.funSoundEnabled)
                                .labelsHidden()
                                .tint(theme.accentKey)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)

                        if settings.funSoundEnabled {
                            ForEach(FunSoundMode.allCases) { mode in
                                SettingsDivider(theme: theme)
                                Button {
                                    settings.funSoundMode = mode.rawValue
                                } label: {
                                    PickerRow(title: mode.name,
                                              subtitle: mode.detail,
                                              selected: settings.funSoundMode == mode.rawValue,
                                              theme: theme)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if settings.funSoundEnabled && settings.funSoundModeValue == .independent {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("选择语音")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(theme.historyText)
                            .padding(.leading, 4)

                        SettingsCard(theme: theme) {
                            ForEach(FunSound.all) { sound in
                                Button {
                                    settings.funSoundIndex = sound.id
                                    AudioService.shared.playFun(sound)
                                } label: {
                                    PickerRow(title: sound.name,
                                              subtitle: sound.line,
                                              selected: settings.funSoundIndex == sound.id,
                                              theme: theme)
                                }
                                .buttonStyle(.plain)

                                if sound.id != FunSound.all.last?.id {
                                    SettingsDivider(theme: theme)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .background(theme.backgroundView.ignoresSafeArea())
        .navigationTitle("音效")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(theme.isLight ? .light : .dark, for: .navigationBar)
    }
}

struct ThemePickerView: View {
    @EnvironmentObject private var settings: SettingsStore

    private var theme: CalcTheme { settings.theme }

    var body: some View {
        ScrollView {
            SettingsCard(theme: theme) {
                ForEach(CalcTheme.all) { item in
                    Button {
                        settings.themeID = item.id
                    } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(item.digitKey)
                                    .frame(width: 20, height: 22)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .stroke(theme.separator, lineWidth: 1)
                                    )
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(item.accentKey)
                                    .frame(width: 20, height: 22)
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(item.backgroundStyle)
                                    .frame(width: 20, height: 22)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .stroke(theme.separator, lineWidth: 1)
                                    )
                            }
                            Text(item.name)
                                .font(.system(size: 17))
                                .foregroundColor(theme.displayText)
                            Spacer()
                            if settings.themeID == item.id {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(theme.accentKey)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if item.id != CalcTheme.all.last?.id {
                        SettingsDivider(theme: theme)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .background(theme.backgroundView.ignoresSafeArea())
        .navigationTitle("主题")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(theme.isLight ? .light : .dark, for: .navigationBar)
    }
}

struct FontSizeView: View {
    @EnvironmentObject private var settings: SettingsStore

    private let samples = ["1+1=2", "1×2+3=5", "6−3×2=0", "1+12+43=56", "(3+5+3)×8=88"]
    private var theme: CalcTheme { settings.theme }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .trailing, spacing: 14) {
                    ForEach(samples, id: \.self) { line in
                        Text(line)
                            .font(.system(size: 22 * settings.fontScale))
                            .foregroundColor(theme.displayText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.background)

            VStack(spacing: 16) {
                HStack(alignment: .lastTextBaseline) {
                    Text("A").font(.system(size: 15))
                    Text("A").font(.system(size: 20))
                    Spacer()
                    Text("A").font(.system(size: 27))
                }
                .foregroundColor(.black)

                Slider(value: Binding(
                    get: { Double(settings.fontLevel) },
                    set: { newValue in
                        let level = Int(newValue.rounded())
                        if level != settings.fontLevel {
                            settings.fontLevel = level
                            if settings.hapticsEnabled {
                                Haptics.impact(.light)
                            }
                        }
                    }
                ), in: 0...4, step: 1)
                .tint(Color(hex: "#3B82F6"))
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 34)
            .background(Color.white)
        }
        .navigationTitle("字体大小")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(theme.isLight ? .light : .dark, for: .navigationBar)
    }
}

struct DecimalPickerView: View {
    @EnvironmentObject private var settings: SettingsStore

    private var theme: CalcTheme { settings.theme }

    var body: some View {
        ScrollView {
            SettingsCard(theme: theme) {
                ForEach(0...8, id: \.self) { value in
                    Button {
                        settings.decimals = value
                    } label: {
                        PickerRow(title: "\(value) 位",
                                  subtitle: value == 0 ? "不显示小数" : nil,
                                  selected: settings.decimals == value,
                                  theme: theme)
                    }
                    .buttonStyle(.plain)

                    if value != 8 {
                        SettingsDivider(theme: theme)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .background(theme.backgroundView.ignoresSafeArea())
        .navigationTitle("小数位数")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(theme.isLight ? .light : .dark, for: .navigationBar)
    }
}
