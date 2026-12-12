import SwiftUI
import SwiftData

struct CompareHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FitSession.createdAt, order: .reverse) private var sessions: [FitSession]

    @State private var beforeID: UUID?
    @State private var afterID: UUID?

    private var selectedBefore: FitSession? {
        sessions.first(where: { $0.id == beforeID }) ?? sessions.last
    }

    private var selectedAfter: FitSession? {
        sessions.first(where: { $0.id == afterID }) ?? sessions.first
    }

    var body: some View {
        NavigationStack {
            List {
                if sessions.count >= 2, let b = selectedBefore, let a = selectedAfter {
                    Section("Before / After 复测对比") {
                        Picker("调车前 (Before)", selection: Binding(
                            get: { b.id },
                            set: { beforeID = $0 }
                        )) {
                            ForEach(sessions) { s in Text(s.title).tag(s.id) }
                        }

                        Picker("调车后 (After)", selection: Binding(
                            get: { a.id },
                            set: { afterID = $0 }
                        )) {
                            ForEach(sessions) { s in Text(s.title).tag(s.id) }
                        }

                        NavigationLink {
                            BeforeAfterDetailView(beforeSession: b, afterSession: a)
                        } label: {
                            Label("进入双骨骼叠加与数值变化对比", systemImage: "rectangle.on.rectangle.angled")
                                .fontWeight(.semibold)
                                .foregroundStyle(.blue)
                        }
                    }
                }

                Section("全部历史评估记录 (\(sessions.count))") {
                    ForEach(sessions) { session in
                        NavigationLink {
                            ReportView(session: session)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(session.title)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text("\(session.bikeName) · \(session.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if let plan = session.plan {
                                    Text("\(plan.overallScore)分")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundStyle(plan.overallScore >= 85 ? .green : .orange)
                                }
                            }
                        }
                    }
                    .onDelete(perform: deleteSessions)
                }
            }
            .navigationTitle("历史与复测对比")
        }
    }

    private func deleteSessions(offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(sessions[index])
        }
    }
}
