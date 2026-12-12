import SwiftUI
import SwiftData

struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(selectedTab: $selectedTab)
                .tabItem {
                    Label("首页", systemImage: "bicycle")
                }
                .tag(0)

            CaptureHubView()
                .tabItem {
                    Label("拍摄分析", systemImage: "video.badge.waveform")
                }
                .tag(1)

            CompareHistoryView()
                .tabItem {
                    Label("复测对比", systemImage: "chart.xyaxis.line")
                }
                .tag(2)

            ToolsHubView()
                .tabItem {
                    Label("工具百科", systemImage: "wrench.and.screwdriver")
                }
                .tag(3)

            RiderProfileView()
                .tabItem {
                    Label("档案车库", systemImage: "person.text.rectangle")
                }
                .tag(4)
        }
        .onAppear {
            SampleDataSeeder.seedIfNeeded(context: modelContext)
        }
    }
}
