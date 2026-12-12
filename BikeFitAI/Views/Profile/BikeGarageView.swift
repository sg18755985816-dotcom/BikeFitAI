import SwiftUI
import SwiftData

struct BikeGarageView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Bike.createdAt, order: .reverse) private var bikes: [Bike]
    @State private var showingAddSheet = false

    var body: some View {
        List {
            ForEach(bikes) { bike in
                NavigationLink {
                    BikeEditView(bike: bike)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(bike.name)
                                .font(.headline)
                            Spacer()
                            Text(bike.category.rawValue)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.12))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                        Text("尺码 \(bike.frameSize) · 曲柄 \(String(format: "%.1f", bike.crankLengthMM))mm · 轮径 \(bike.wheelPreset.rawValue)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("座高 \(Int(bike.saddleHeightMM))mm · 后移 \(Int(bike.saddleSetbackMM))mm · 把立 \(Int(bike.stemLengthMM))mm · 落差 \(Int(bike.handlebarDropMM))mm")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .onDelete(perform: deleteBikes)
        }
        .navigationTitle("多车车库")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("添加车辆", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddBikeSheet()
        }
    }

    private func deleteBikes(offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(bikes[index])
        }
    }
}

struct BikeEditView: View {
    @Bindable var bike: Bike

    var body: some View {
        Form {
            Section("基本信息") {
                TextField("车辆名称", text: $bike.name)
                Picker("车型", selection: Binding(get: { bike.category }, set: { bike.category = $0 })) {
                    ForEach(BikeCategory.allCases) { c in Text(c.rawValue).tag(c) }
                }
                TextField("车架尺码", text: $bike.frameSize)
                Picker("曲柄长度 (mm)", selection: $bike.crankLengthMM) {
                    ForEach([160.0, 165.0, 167.5, 170.0, 172.5, 175.0], id: \.self) { val in
                        Text(String(format: "%.1f mm", val)).tag(val)
                    }
                }
                Picker("标定参考轮径", selection: Binding(get: { bike.wheelPreset }, set: { bike.wheelPreset = $0 })) {
                    ForEach(WheelCalibrationPreset.allCases) { p in Text(p.rawValue).tag(p) }
                }
            }

            Section("当前调车参数 (mm)") {
                Stepper("座垫高度: \(Int(bike.saddleHeightMM)) mm", value: $bike.saddleHeightMM, in: 500...880, step: 2)
                Stepper("座垫后移: \(Int(bike.saddleSetbackMM)) mm", value: $bike.saddleSetbackMM, in: 0...120, step: 2)
                Stepper("把立长度: \(Int(bike.stemLengthMM)) mm", value: $bike.stemLengthMM, in: 50...150, step: 5)
                Stepper("高低落差: \(Int(bike.handlebarDropMM)) mm", value: $bike.handlebarDropMM, in: -40...180, step: 5)
            }
        }
        .navigationTitle(bike.name)
    }
}

struct AddBikeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = "新公路车"
    @State private var category: BikeCategory = .road
    @State private var frameSize = "S / 49"
    @State private var crankLengthMM = 165.0
    @State private var wheelPreset: WheelCalibrationPreset = .road700c
    @State private var saddleHeightMM = 640.0
    @State private var saddleSetbackMM = 45.0
    @State private var stemLengthMM = 90.0
    @State private var handlebarDropMM = 40.0

    var body: some View {
        NavigationStack {
            Form {
                Section("车辆信息") {
                    TextField("名称", text: $name)
                    Picker("车型", selection: $category) {
                        ForEach(BikeCategory.allCases) { c in Text(c.rawValue).tag(c) }
                    }
                    TextField("车架尺码", text: $frameSize)
                    Picker("曲柄长度", selection: $crankLengthMM) {
                        ForEach([160.0, 165.0, 167.5, 170.0, 172.5, 175.0], id: \.self) { val in
                            Text(String(format: "%.1f mm", val)).tag(val)
                        }
                    }
                    Picker("轮径标定基准", selection: $wheelPreset) {
                        ForEach(WheelCalibrationPreset.allCases) { p in Text(p.rawValue).tag(p) }
                    }
                }
                Section("初始设定 (mm)") {
                    Stepper("座垫高度: \(Int(saddleHeightMM)) mm", value: $saddleHeightMM, in: 500...880, step: 2)
                    Stepper("座垫后移: \(Int(saddleSetbackMM)) mm", value: $saddleSetbackMM, in: 0...120, step: 2)
                    Stepper("把立长度: \(Int(stemLengthMM)) mm", value: $stemLengthMM, in: 50...150, step: 5)
                    Stepper("高低落差: \(Int(handlebarDropMM)) mm", value: $handlebarDropMM, in: -40...180, step: 5)
                }
            }
            .navigationTitle("新增车辆")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let newBike = Bike(
                            name: name.isEmpty ? "未命名车辆" : name,
                            category: category,
                            frameSize: frameSize,
                            crankLengthMM: crankLengthMM,
                            wheelPreset: wheelPreset,
                            saddleHeightMM: saddleHeightMM,
                            saddleSetbackMM: saddleSetbackMM,
                            stemLengthMM: stemLengthMM,
                            handlebarDropMM: handlebarDropMM
                        )
                        modelContext.insert(newBike)
                        dismiss()
                    }
                }
            }
        }
    }
}
