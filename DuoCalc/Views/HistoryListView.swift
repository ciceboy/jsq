import SwiftUI

struct HistoryRowView: View {
    let entry: HistoryEntry
    let scale: CGFloat
    let highlighted: Bool
    let theme: CalcTheme
    let fontScale: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let note = entry.note, !note.isEmpty {
                Text(note)
                    .font(.system(size: 20 * scale * fontScale * 0.85))
                    .foregroundColor(theme.displayText)
                    .lineLimit(1)
            }
            Spacer(minLength: 12)
            Text(entry.lineText)
                .font(.system(size: 24 * scale * fontScale))
                .foregroundColor(theme.displayText)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(.vertical, 4 * scale)
        .padding(.horizontal, 8 * scale)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(highlighted ? theme.functionKey : Color.clear)
        )
        .contentShape(Rectangle())
    }
}

struct HistoryListView: View {
    let scale: CGFloat
    var trailingInset: CGFloat = 0
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var model: CalculatorModel

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(model.history) { entry in
                        HistoryRowView(entry: entry,
                                       scale: scale,
                                       highlighted: model.selectedRowID == entry.id,
                                       theme: settings.theme,
                                       fontScale: settings.fontScale)
                            .onTapGesture {
                                model.tapRow(entry)
                            }
                    }
                }
                .padding(.leading, 8)
                .padding(.trailing, 8 + trailingInset)
            }
            .onAppear {
                scrollToLatest(proxy, animated: false)
            }
            .onChange(of: model.history.last?.id) { _, _ in
                scrollToLatest(proxy, animated: true)
            }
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

    /// 历史按时间正序展示，最新一条在最下方；出现或新增时滚到底部
    private func scrollToLatest(_ proxy: ScrollViewProxy, animated: Bool) {
        guard let last = model.history.last else { return }
        let target = last.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            if animated {
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(target, anchor: .bottom)
                }
            } else {
                proxy.scrollTo(target, anchor: .bottom)
            }
        }
    }
}
