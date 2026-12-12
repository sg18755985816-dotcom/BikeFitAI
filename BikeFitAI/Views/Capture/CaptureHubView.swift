import SwiftUI
import PhotosUI
import SwiftData
import UniformTypeIdentifiers

struct ImportedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copyURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("imported_\(UUID().uuidString).mov")
            if FileManager.default.fileExists(atPath: copyURL.path) {
                try? FileManager.default.removeItem(at: copyURL)
            }
            try FileManager.default.copyItem(at: received.file, to: copyURL)
            return ImportedMovie(url: copyURL)
        }
    }
}

struct CaptureHubView: View {
    @Query private var profiles: [RiderProfile]
    @Query(sort: \Bike.createdAt, order: .reverse) private var bikes: [Bike]

    @State private var selectedBikeID: UUID?
    @State private var showingCamera = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var importedVideoURL: URL?
    @State private var isLoadingVideo = false
    @State private var importError: String?

    private var activeBike: Bike? {
        if let id = selectedBikeID, let match = bikes.first(where: { $0.id == id }) {
            return match
        }
        return bikes.first
    }

    var body: some View {
        NavigationStack {
            List {
                Section("当前评估车辆") {
                    if bikes.isEmpty {
                        Text("尚未添加车辆，将使用默认 700c / 170mm 曲柄参数")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("选择车辆", selection: Binding(
                            get: { activeBike?.id ?? bikes.first!.id },
                            set: { selectedBikeID = $0 }
                        )) {
                            ForEach(bikes) { bike in
                                Text("\(bike.name) (\(bike.frameSize))").tag(bike.id)
                            }
                        }
                    }
                }

                Section("采集方式") {
                    Button {
                        showingCamera = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("60fps 水平仪相机拍摄")
                                    .fontWeight(.semibold)
                                Text("内置 CoreMotion 实时水平仪、车辆构图框与对焦曝光锁定")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "video.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.blue)
                        }
                    }

                    PhotosPicker(selection: $selectedPhotoItem, matching: .videos) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("从相册导入侧视骑行视频")
                                    .fontWeight(.semibold)
                                Text("支持导入已有 1080p/4K 视频并裁剪 10 秒稳定踩踏片段")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.title2)
                                .foregroundStyle(.green)
                        }
                    }
                    .onChange(of: selectedPhotoItem) { _, newItem in
                        guard let newItem else { return }
                        loadPickedVideo(newItem)
                    }
                }

                if isLoadingVideo {
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("正在导入相册视频…")
                        }
                    }
                }

                if let err = importError {
                    Section {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("拍摄前必读") {
                    NavigationLink {
                        ShootingGuideView()
                    } label: {
                        Label("查看 6 项拍摄规范引导", systemImage: "checklist")
                    }
                }
            }
            .navigationTitle("视频采集与预处理")
            .fullScreenCover(isPresented: $showingCamera) {
                NavigationStack {
                    CameraRecorderView { url in
                        importedVideoURL = url
                    }
                }
            }
            .navigationDestination(item: $importedVideoURL) { url in
                VideoTrimView(videoURL: url, bike: activeBike, profile: profiles.first)
            }
        }
    }

    private func loadPickedVideo(_ item: PhotosPickerItem) {
        isLoadingVideo = true
        importError = nil
        Task {
            do {
                if let movie = try await item.loadTransferable(type: ImportedMovie.self) {
                    await MainActor.run {
                        self.isLoadingVideo = false
                        self.importedVideoURL = movie.url
                    }
                } else {
                    await MainActor.run {
                        self.isLoadingVideo = false
                        self.importError = "未能读取所选视频文件。"
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoadingVideo = false
                    self.importError = "导入失败：\(error.localizedDescription)"
                }
            }
        }
    }
}
