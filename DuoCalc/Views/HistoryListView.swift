import SwiftUI

struct HistoryRowView: View {
    let entry: HistoryEntry
    let scale: CGFloat
    let highlighted: Bool
    let theme: CalcTheme
    let fontScale: CGFloat
    var compact: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: compact ? 6 : 10) {
            if let note = entry.note, !note.isEmpty {
                Text(note)
                    .font(.system(size: 15 * scale * fontScale * 0.8))
                    .foregroundColor(theme.historyText)
                    .lineLimit(1)
            }
            Spacer(minLength: 12)
            Text(entry.lineText)
                .font(.system(size: 16 * scale * fontScale))
                .foregroundColor(theme.historyText)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, compact ? 3 * scale : 8 * scale)
        .padding(.horizontal, compact ? 8 * scale : 12 * scale)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(highlighted ? theme.functionKey : Color.clear)
        )
        .contentShape(Rectangle())
    }
}

struct HistoryListView: View {
    let scale: CGFloat
    var compact: Bool = false
    var trailingInset: CGFloat = 0
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: compact ? 1 : 2) {
                ForEach(model.history) { entry in
                    HistoryRowView(entry: entry,
                                   scale: scale,
                                   highlighted: model.selectedRowID == entry.id,
                                   theme: settings.theme,
                                   fontScale: settings.fontScale,
                                   compact: compact)
                        .onTapGesture {
                            model.tapRow(entry)
                        }
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 8 + trailingInset)
        }
        .confirmationDialog("",
                            isPresented: Binding(
                                get: { model.rowMenuTarget != nil },
                                set: { presented in
                                    if !presented { model.dismissRowMenu() }
                                }
                            ),
                            titleVisibility: .hidden) {
            if let entry = model.rowMenuTarget {
                Button("插入备注") { model.promptNote(for: entry) }
                Button("求和") { model.dismissRowMenu(); model.sumAll() }
                Button("复制该行") { model.dismissRowMenu(); model.copyRow(entry) }
                Button("删除该行", role: .destructive) { model.dismissRowMenu(); model.deleteRow(entry) }
                Button("清空", role: .destructive) { model.dismissRowMenu(); model.requestClear() }
                Button("取消", role: .cancel) { model.dismissRowMenu() }
            }
        }
    }
}
